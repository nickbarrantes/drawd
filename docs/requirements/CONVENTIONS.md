# Conventions

The rules you must follow when you edit a ledger file. Read this before 
editing any file in `docs/requirements`. For the area table, read
[INDEX.md](INDEX.md).

## The two halves

A **requirement** states what the app does. A requirement is present-tense
and current truth. When behavior changes, **edit the statement in place** - 
never append notes describing changes in or previous behavior.

A **decision** is the *why* and there is one decision
per file. Refinement that happens during implementation lives here. The 
decision file is **written once and never edited**: to extend, correct,
or reverse what one says, add another file.

Requirements live in an area file. Decisions live in
`decisions/<area-slug>/YYYY-MM-DD-slug.md`. An area file holds no decisions.
`./reqs.sh --check` fails on a `## Decisions` section in an area file.

## Writing a requirement

Present tense. One behavior for each statement. An "and" in a statement usually
means it is two requirements. State the rule, not the implementation. Write what
a reviewer can disagree with.

Give no rationale. A requirement is deliberate by definition, so "deliberately"
and "this departs from X because" add nothing. The reason goes in a decision
file.

Write in Simplified Technical English:

- Maximum 25 words for each sentence.
- Active voice. One subject.
- Approved modals are `can`, `will`, and `must`. Do not write `should`, `would`,
  `might`, or `could`.
- No semicolon. Write two sentences.
- Put a condition before the command it governs, divided by a comma.
- One word for one meaning. This ledger uses **user**, **book**, **page**,
  **hold**, **beat**, **layer**, **drawing**, **stroke**, **fold**, **delete**,
  and **error**. Never write "frame" for a page. Do not rotate synonyms.

Do not write history. Do not write a story number in a statement. Do not compare
to earlier behavior.

## Sections of an area file

An area file has these sections, in this order:

1. A title and a summary paragraph.
2. `## Requirements`
3. `## Non-goals` — a deliberate omission that is not written down gets "fixed"
   by the next person.
4. `## Open questions` — one or two sentences each, waiting on a ruling.
5. `## Retired` — when something was removed.

## What belongs in the ledger

Behavior of the app. What a user can observe, and what the app does on their
behalf.

Not all of it. The ledger is not a catalog. Write a requirement only for
behavior that meets one of these tests:

- It is not obvious from the code.
- It is a deliberate choice that the next reader would otherwise "fix".
- It is already the subject of a bug report or an open story.

Behavior that the code states plainly, and that nobody would think to change,
gets no statement. A statement that fails all three tests is noise that hides
the load-bearing ones.

When you backfill a requirement from existing code rather than from a story,
add a decision file that names the evidence: the test, the commit, the device
log, or the bug report you read. The statement itself carries no citation.

The build environment, the schemes, the test plans and the simulator are not
behavior. They live in `CLAUDE.md`. Writing them here puts one rule in two
places, and the copies drift.

An area that holds none of the app's behavior does not belong here. Remove it.

## IDs

An ID such as `DRW-14` is permanent. Never renumber one. Never reuse the number
of a retired requirement. Cite IDs in commit messages, in pull request bodies,
and in review comments, rather than describing the behavior again.

A suffixed ID such as `DRW-4a` qualifies the requirement beside it: a caveat, an
exception, or the second half of a behavior. Anything standalone takes the next
free number. Because IDs are permanent, a suffix added later can appear before
the number it qualifies. `--check` allows this.

Cite a decision by its path without the extension, such as
`launch-and-composition/2026-12-16-one-window`.

A statement that fails the test in "What belongs in the ledger" can be pruned.
Delete it, and list its ID under `## Retired` in one line that says it was
pruned. The statement stays in git history, and the number is never reused.

## Writing a decision

A decision file is write-once. Never edit a merged decision file. To correct or
reverse one, add another file with a `supersedes` field. A branch can still
rewrite its own unmerged decision files.

Do not narrate your afternoon. A decision that changed twice inside one unmerged
branch has no history from the point of view of `main`. Write it as though
the final choice had been the first one.

The frontmatter fields are:

| Field | Required | Meaning |
|---|---|---|
| `date` | yes | `YYYY-MM-DD`, and it must equal the date in the filename |
| `affects` | yes | inline list of requirement IDs, each of which must exist |
| `story` | no | the `BACKLOG.md` story number, when there is one |
| `supersedes` | no | decision paths this one reverses |
| `area-level` | only with `affects: []` | the decision bears on no single requirement |

The body states the choice that stands and why the alternatives lost. Aim for
one sentence for each rejected alternative.

Leave out the route you took to the choice. Leave out mechanics a reader can
get from the code: type names, method names, and the shape of the call. A
decision that reads like a code comment belongs in the code.

When one rejected alternative is the one most likely to be proposed again, say
so, and say what defeats it. That sentence is the one a future reader needs
most.

```markdown
---
date: 2026-12-16
affects: [APP-1]
---
The app has one window. Several windows were rejected because two of them could
edit the same book, and the last save would win.
```

## When the code disagrees with the requirement

As-built does not mean the code is correct by definition. When the agreed
behavior and the shipped behavior differ, the statement keeps the **agreed**
behavior and carries a callout:

```markdown
- **DRW-3** Fingers draw until the app sees a Pencil.
  > ⚠ **Not yet true** — the app forgets the Pencil when it closes. Tracked by
  > story 12.
```

A callout must name something traceable: a `BACKLOG.md` story number, or a named
branch that is already underway. "Someone must fix this" is not traceable. If
that is all you have, leave the item in `## Open questions` until somebody
decides.

Drop the callout when the fix lands. The statement does not change. That is the
point.

Without this rule the ledger quietly turns a bug into intended behavior, and the
next reader "fixes" the requirement to match the defect.

## How a requirement is created or changed

1. Before you write code, run `./reqs.sh <paths you will change>`. It names the
   area files to read.
2. Before you change a requirement, run `./reqs.sh <ID>`. It prints the
   statement and every decision that names it in `affects`. Those are the
   alternatives that were already rejected.
3. If the behavior changed, edit the statement in place. Never append a history
   note.
4. If the story was ambiguous and you chose, add a decision file. **This is the
   point of the system.** Do it without being asked.
5. If new behavior has no matching requirement, add one with the next free ID.
6. Before you finish, run `./reqs.sh --check-diff`. Update any area it names, in
   the same commit.

Either half satisfies `--check-diff`: an edited statement, or a new decision
file. A pure refactor legitimately updates nothing. A behavior change does not.

The requirements diff is reviewed together with the code diff.

## Splitting an area

`--check` fails on an area file over 1000 lines. Do not compress statements to
fit the cap. Split the area and update INDEX.md. The cap exists to catch an area
that has quietly become two.
