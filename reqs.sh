#!/bin/sh
# reqs.sh — the requirements ledger router.
#
#   ./reqs.sh                     route the branch diff to area files
#   ./reqs.sh <path>...           route the given paths
#   ./reqs.sh PLB-14 SCN-7        print those requirements and the decisions affecting them
#   ./reqs.sh --check             lint the ledger and the index, exit 1 on error
#   ./reqs.sh --check-diff        name areas whose code changed but whose ledger did not
#   ./reqs.sh --violations        list every open (warning) callout
#   ./reqs.sh --unowned           list source files that no area claims
#   ./reqs.sh --help              all of the above
#
# Ledger: docs/requirements/. Conventions: docs/requirements/CONVENTIONS.md.

set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
DIR="$ROOT/docs/requirements"
INDEX="$DIR/INDEX.md"
DECISIONS="$DIR/decisions"
# The trees that hold app behavior. The test target is deliberately absent: a
# change to a test is not a change to what the app does, so it must not ask for
# a ledger edit.
SRC_TREES="drawd"
BASE=${REQS_BASE:-main}
AREA_MAX_LINES=1000
QUIET=0

cd "$ROOT"

usage() { sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; }

say() { [ "$QUIET" -eq 1 ] || printf '%s\n' "$*"; }

# ---------------------------------------------------------------- index

# slug <TAB> ID <TAB> glob, one per owned path.
index_globs() {
    awk '
        /^## Owned paths/ { seen = 1; next }
        seen && /^```/    { fence++; next }
        seen && fence == 1 {
            if ($0 ~ /^[a-z][a-z0-9-]+ \([A-Z][A-Z][A-Z]\)$/) {
                slug = $1
                id = substr($2, 2, 3)
                next
            }
            if ($0 ~ /^  [^ ]/ && slug != "") {
                print slug "\t" id "\t" substr($0, 3)
            }
        }
    ' "$INDEX"
}

index_areas() { index_globs | cut -f1,2 | sort -u; }

# Translate one glob to an anchored ERE.
#   **  crosses directory boundaries        *  does not
#   ?   one character, not a slash          {a,b}  expands to (a|b)
glob_to_ere() {
    printf '%s' "$1" | awk '
    {
        g = $0; out = ""
        n = length(g)
        for (i = 1; i <= n; i++) {
            c = substr(g, i, 1)
            if (c == "*") {
                if (substr(g, i + 1, 1) == "*") { out = out ".*"; i++ }
                else                            { out = out "[^/]*" }
            }
            else if (c == "?")  { out = out "[^/]" }
            else if (c == "{")  { out = out "(" }
            else if (c == "}")  { out = out ")" }
            else if (c == ",")  { out = out "|" }
            else if (index(".+^$()[]|\\", c) > 0) { out = out "\\" c }
            else { out = out c }
        }
        print "^" out "$"
    }'
}

# One ERE file per area, built once per run.
PATDIR=""
build_patterns() {
    [ -n "$PATDIR" ] && return 0
    PATDIR=$(mktemp -d "${TMPDIR:-/tmp}/reqs.XXXXXX")
    trap 'rm -rf "$PATDIR"' EXIT INT TERM
    index_globs | while IFS='	' read -r slug id glob; do
        glob_to_ere "$glob" >> "$PATDIR/$slug.re"
        printf '%s\n' "$id" > "$PATDIR/$slug.id"
    done
}

# Areas owning one path: "slug<TAB>ID" lines, in index order.
areas_for() {
    build_patterns
    for _re in "$PATDIR"/*.re; do
        _slug=$(basename "$_re" .re)
        if printf '%s\n' "$1" | grep -Eqf "$_re"; then
            printf '%s\t%s\n' "$_slug" "$(cat "$PATDIR/$_slug.id")"
        fi
    done
}

# Every owned path, as "path<TAB>slug<TAB>ID". One grep per area.
owned_map() {
    build_patterns
    source_files > "$PATDIR/all"
    for _re in "$PATDIR"/*.re; do
        _slug=$(basename "$_re" .re)
        _id=$(cat "$PATDIR/$_slug.id")
        grep -Ef "$_re" "$PATDIR/all" 2>/dev/null \
            | sed "s|\$|\t$_slug\t$_id|" || true
    done
}

source_files() { git ls-files $SRC_TREES; }

# ---------------------------------------------------------------- routing

route() {
    _owned=$(for _p in "$@"; do areas_for "$_p"; done | sort -u)
    if [ -z "$_owned" ]; then
        printf 'No area owns the given paths.\n'
        return 0
    fi
    printf 'Areas: %s\n\n' \
        "$(printf '%s\n' "$_owned" | cut -f2 | tr '\n' ' ' | sed 's/ $//')"
    printf '%s\n' "$_owned" | while IFS='	' read -r slug id; do
        [ -n "$slug" ] || continue
        cat "$DIR/$slug.md"
        printf '\n'
        _n=$(ls "$DECISIONS/$slug" 2>/dev/null | wc -l | tr -d ' ')
        if [ "$_n" -gt 0 ]; then
            printf 'Decisions in %s (%s):\n' "$slug" "$_n"
            ls "$DECISIONS/$slug" | sed "s|^|  $slug/|;s|\.md$||"
            printf '\n'
        fi
    done
}

changed_files() {
    _base=$1
    {
        if git rev-parse --verify --quiet "$_base" >/dev/null 2>&1 \
           && [ "$(git rev-parse --abbrev-ref HEAD)" != "$_base" ]; then
            git diff --name-only "$(git merge-base HEAD "$_base")"
        else
            git diff --name-only HEAD
            git diff --name-only --cached
        fi
        git ls-files --others --exclude-standard
    } | sort -u | grep -v '^$' || true
}

changed_source() {
    changed_files "$BASE" \
      | grep -E '^drawd/' || true
}

# ---------------------------------------------------------------- ID lookup

lookup_id() {
    _id=$1
    _hit=0
    for _f in "$DIR"/*.md; do
        case "$(basename "$_f")" in INDEX.md|CONVENTIONS.md) continue ;; esac
        if grep -q -- "- \*\*$_id\*\*" "$_f"; then
            _hit=1
            printf '%s (%s)\n' "$_id" "$(basename "$_f" .md)"
            awk -v id="$_id" '
                $0 ~ "^- \\*\\*" id "\\*\\*" { p = 1; print "  " $0; next }
                p && /^  [^ ]/  { print "  " $0; next }
                p && /^  > /    { print "  " $0; next }
                p               { exit }
            ' "$_f"
        fi
    done
    if [ "$_hit" -eq 0 ]; then
        printf '%s: no such requirement\n' "$_id"
        return 1
    fi
    _found=0
    for _d in "$DECISIONS"/*/*.md; do
        [ -e "$_d" ] || continue
        if awk '/^---$/{n++; next} n==1' "$_d" \
           | grep -Eq "^affects:.*[][, ]$_id[],]" ; then
            [ "$_found" -eq 0 ] && printf '\n  Decisions affecting %s:\n' "$_id"
            _found=1
            printf '    %s\n' "$(printf '%s' "$_d" | sed "s|$DECISIONS/||;s|\.md$||")"
            sed -n '/^---$/,/^---$/!p' "$_d" | grep -v '^$' | head -6 | sed 's/^/      /'
        fi
    done
    [ "$_found" -eq 1 ] || printf '\n  No decision names %s.\n' "$_id"
    printf '\n'
}

# ---------------------------------------------------------------- checks

unowned() {
    build_patterns
    source_files > "$PATDIR/all"
    cat "$PATDIR"/*.re > "$PATDIR/all.re"
    grep -vEf "$PATDIR/all.re" "$PATDIR/all" 2>/dev/null || true
}

violations() {
    _n=0
    for _f in "$DIR"/*.md; do
        case "$(basename "$_f")" in INDEX.md|CONVENTIONS.md) continue ;; esac
        awk -v area="$(basename "$_f" .md)" '
            /^- \*\*[A-Z][A-Z][A-Z]-[0-9]+[a-z]?\*\*/ {
                match($0, /[A-Z][A-Z][A-Z]-[0-9]+[a-z]?/)
                id = substr($0, RSTART, RLENGTH)
            }
            /^  > .*Not yet true/ {
                sub(/^  > /, ""); gsub(/\*\*/, "")
                print area "\t" id "\t" $0
            }
        ' "$_f"
        _n=$((_n + 1))
    done
}

check() {
    _bad=0

    # --- index: every glob must match at least one file
    build_patterns
    git ls-files > "$PATDIR/tracked"
    index_globs | while IFS='	' read -r slug id glob; do
        glob_to_ere "$glob" > "$PATDIR/one.re"
        grep -Eqf "$PATDIR/one.re" "$PATDIR/tracked" \
            || printf 'index: glob matches no file: %s (%s)\n' "$glob" "$slug"
    done > /tmp/reqs-glob.$$ || true
    if [ -s /tmp/reqs-glob.$$ ]; then sed 's/^/  /' /tmp/reqs-glob.$$; _bad=1; fi
    rm -f /tmp/reqs-glob.$$

    # --- index: every area needs a file, and every file needs an area
    index_areas | while IFS='	' read -r slug id; do
        [ -f "$DIR/$slug.md" ] || printf 'index: area %s has no file %s.md\n' "$slug" "$slug"
    done > /tmp/reqs-area.$$ || true
    for _f in "$DIR"/*.md; do
        _b=$(basename "$_f" .md)
        case "$_b" in INDEX|CONVENTIONS) continue ;; esac
        index_areas | cut -f1 | grep -qx "$_b" \
            || printf 'ledger: %s.md is in no area of INDEX.md\n' "$_b" >> /tmp/reqs-area.$$
    done
    if [ -s /tmp/reqs-area.$$ ]; then sed 's/^/  /' /tmp/reqs-area.$$; _bad=1; fi
    rm -f /tmp/reqs-area.$$

    # --- area files: no Decisions section, under the line cap, IDs unique
    : > /tmp/reqs-file.$$
    for _f in "$DIR"/*.md; do
        _b=$(basename "$_f" .md)
        case "$_b" in INDEX|CONVENTIONS) continue ;; esac
        grep -q '^## Decisions' "$_f" \
            && printf 'ledger: %s.md has a ## Decisions section\n' "$_b" >> /tmp/reqs-file.$$
        _lines=$(wc -l < "$_f" | tr -d ' ')
        [ "$_lines" -le "$AREA_MAX_LINES" ] \
            || printf 'ledger: %s.md is %s lines, over the %s cap. Split the area.\n' \
                 "$_b" "$_lines" "$AREA_MAX_LINES" >> /tmp/reqs-file.$$
        grep -oE '^- \*\*[A-Z]{3}-[0-9]+[a-z]?\*\*' "$_f" | sort | uniq -d \
            | sed "s/^/ledger: $_b.md has a duplicate ID /" >> /tmp/reqs-file.$$
    done
    if [ -s /tmp/reqs-file.$$ ]; then sed 's/^/  /' /tmp/reqs-file.$$; _bad=1; fi
    rm -f /tmp/reqs-file.$$

    # --- known requirement IDs, for the affects check
    _area_files=""
    for _f in "$DIR"/*.md; do
        case "$(basename "$_f")" in INDEX.md|CONVENTIONS.md) continue ;; esac
        _area_files="$_area_files $_f"
    done
    # shellcheck disable=SC2086
    grep -hoE '^- \*\*[A-Z]{3}-[0-9]+[a-z]?\*\*' $_area_files \
        | sed 's/^- \*\*//;s/\*\*$//' | sort -u > /tmp/reqs-ids.$$

    # --- decision files
    : > /tmp/reqs-dec.$$
    for _d in "$DECISIONS"/*/*.md; do
        [ -e "$_d" ] || continue
        _rel=$(printf '%s' "$_d" | sed "s|$DECISIONS/||")
        _folder=$(dirname "$_rel")
        _file=$(basename "$_rel")

        index_areas | cut -f1 | grep -qx "$_folder" \
            || printf 'decision: %s is in no area slug\n' "$_rel" >> /tmp/reqs-dec.$$

        printf '%s' "$_file" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}-[a-z0-9-]+\.md$' \
            || printf 'decision: %s is not YYYY-MM-DD-slug.md\n' "$_rel" >> /tmp/reqs-dec.$$

        head -1 "$_d" | grep -qx -- '---' \
            || { printf 'decision: %s has no frontmatter\n' "$_rel" >> /tmp/reqs-dec.$$; continue; }

        _fm=$(awk '/^---$/{n++; next} n==1' "$_d")
        _body=$(awk '/^---$/{n++; next} n>=2' "$_d" | grep -v '^$' || true)
        [ -n "$_body" ] \
            || printf 'decision: %s has frontmatter but no body\n' "$_rel" >> /tmp/reqs-dec.$$

        _date=$(printf '%s\n' "$_fm" | sed -n 's/^date: *//p')
        _fdate=$(printf '%s' "$_file" | cut -c1-10)
        if ! printf '%s' "$_date" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'; then
            printf 'decision: %s has a missing or malformed date\n' "$_rel" >> /tmp/reqs-dec.$$
        elif [ "$_date" != "$_fdate" ]; then
            printf 'decision: %s date %s disagrees with the filename\n' \
                "$_rel" "$_date" >> /tmp/reqs-dec.$$
        fi

        _aff=$(printf '%s\n' "$_fm" | sed -n 's/^affects: *//p')
        if [ -z "$_aff" ]; then
            printf 'decision: %s has no affects\n' "$_rel" >> /tmp/reqs-dec.$$
        elif ! printf '%s' "$_aff" | grep -Eq '^\[.*\]$'; then
            printf 'decision: %s affects is not an inline list\n' "$_rel" >> /tmp/reqs-dec.$$
        else
            _inner=$(printf '%s' "$_aff" | sed 's/^\[//;s/\]$//' | tr -d ' ')
            if [ -z "$_inner" ]; then
                printf '%s\n' "$_fm" | grep -q '^area-level: *true' \
                    || printf 'decision: %s has an empty affects without area-level: true\n' \
                         "$_rel" >> /tmp/reqs-dec.$$
            else
                printf '%s\n' "$_inner" | tr ',' '\n' | while read -r _id; do
                    [ -n "$_id" ] || continue
                    grep -qx "$_id" /tmp/reqs-ids.$$ \
                        || printf 'decision: %s affects unknown requirement %s\n' \
                             "$_rel" "$_id" >> /tmp/reqs-dec.$$
                done
            fi
        fi

        printf '%s\n' "$_fm" | sed -n 's/^supersedes: *//p' \
            | sed 's/^\[//;s/\]$//' | tr ',' '\n' | tr -d ' ' | while read -r _s; do
            [ -n "$_s" ] || continue
            [ -f "$DECISIONS/$_s.md" ] \
                || printf 'decision: %s supersedes a path that resolves to no file: %s\n' \
                     "$_rel" "$_s" >> /tmp/reqs-dec.$$
        done
    done
    if [ -s /tmp/reqs-dec.$$ ]; then sed 's/^/  /' /tmp/reqs-dec.$$; _bad=1; fi
    rm -f /tmp/reqs-dec.$$ /tmp/reqs-ids.$$

    # --- index: every source file needs an owner. A gap sends the next
    # reader to no area file at all, which is worse than the wrong one.
    _u=$(unowned)
    if [ -n "$_u" ]; then
        printf '  index: source files that no area owns:\n'
        printf '%s\n' "$_u" | sed 's/^/    /'
        _bad=1
    fi

    if [ "$_bad" -eq 1 ]; then
        printf 'reqs: FAILED\n'
        return 1
    fi
    say "reqs: ok"
    return 0
}

check_diff() {
    _src=$(changed_source)
    if [ -z "$_src" ]; then
        say 'No source file changed.'
        return 0
    fi
    _ledger=$(changed_files "$BASE" | grep '^docs/requirements/' || true)
    _stale=""
    for _p in $_src; do
        areas_for "$_p"
    done | sort -u | while IFS='	' read -r slug id; do
        [ -n "$slug" ] || continue
        if ! printf '%s\n' "$_ledger" | grep -q -e "docs/requirements/$slug\.md" \
                                             -e "docs/requirements/decisions/$slug/"; then
            printf '%s (%s)\n' "$slug" "$id"
        fi
    done > /tmp/reqs-cd.$$ || true
    if [ -s /tmp/reqs-cd.$$ ]; then
        printf 'Code changed but the ledger did not, in:\n'
        sed 's/^/  /' /tmp/reqs-cd.$$
        printf '\nEdit the statement, or add a decision file, in the same commit.\n'
        printf 'A pure refactor legitimately updates nothing.\n'
        rm -f /tmp/reqs-cd.$$
        return 1
    fi
    rm -f /tmp/reqs-cd.$$
    say 'Every area with changed code also has a ledger change.'
}

# ---------------------------------------------------------------- dispatch

for _a in "$@"; do
    [ "$_a" = "--quiet" ] && QUIET=1
done
set -- $(printf '%s\n' "$@" | grep -v '^--quiet$' || true)

if [ $# -eq 0 ]; then
    _src=$(changed_source)
    if [ -z "$_src" ]; then
        printf 'No source file changed against %s.\n' "$BASE"
        exit 0
    fi
    # shellcheck disable=SC2086
    route $_src
    exit 0
fi

case "$1" in
    --help|-h)     usage ;;
    --check)       check ;;
    --check-diff)  check_diff ;;
    --violations)  violations ;;
    --unowned)     _u=$(unowned)
                   if [ -n "$_u" ]; then printf '%s\n' "$_u"; exit 1; fi
                   say 'Every source file has an owning area.' ;;
    -*)            printf 'Unknown option: %s\n\n' "$1" >&2; usage >&2; exit 2 ;;
    *)
        case "$1" in
            [A-Z][A-Z][A-Z]-[0-9]*)
                _rc=0
                for _id in "$@"; do lookup_id "$_id" || _rc=1; done
                exit $_rc ;;
            *) route "$@" ;;
        esac ;;
esac
