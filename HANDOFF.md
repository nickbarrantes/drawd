# drawd — session handoff (2026-12-17)

## Status

Building the MVP on `feature/first-page`, which starts from `docs/session-handoff`. Nothing is
merged to `main`. The user approved the design and the plan, and allows commits and pushes.

- Design: `docs/superpowers/specs/2026-12-16-flip-book-mvp-design.md`
- Plans: `docs/superpowers/plans/`
- Rules for this repo: `CLAUDE.md`. What is left: `BACKLOG.md`.

**Story 1, the first page, is built.** Seen on the iPhone Duo simulator (iOS 27.3), closed, open,
and half open:

- Strokes, zoom, and place survive a fold and a rotation. The log line `canvas made` appears once.
- Nothing touches the fold, and every tool shows in every pose.
- Pen, eraser, lasso, recolor, the ink popover, and dark mode work.
- The `Full` test plan passes on the Duo. Its UI test also passes on an 11-inch iPad.

- The five checks in `docs/device-checklist.md` pass on the owner's real iPhone Duo with a
  Pencil (2026-12-17).

**Not checked:** a regular iPhone, and the Pencil double tap and squeeze. Those two need an iPad
with a Pencil that has them.

**Learned on screen, not from unit tests:**

- A lasso selection opens the system keyboard. `InkCanvasView.inputView` stops that.
- PencilKit keeps the old color of a stroke whose ID it knows. See the decision in
  `docs/requirements/decisions/drawing/`.
- A fold drops the lasso outline. It does not change the strokes.
- iOS writes a setting to disk some seconds late. A new install right after a change can lose it.

**Next:** story 2, `docs/superpowers/plans/2026-12-17-the-book.md`. The plan waits for the user's
approval. Do not write its code before that.

**Answers from the user so far:**

- The app is for the user, or a hobbyist. A simple tool that gets out of the way.
- The MVP must feel like a flip book more than anything.
- Strokes stay live PencilKit strokes. The user turned down baking them into images,
  because it felt too final. Fill is out of the first draft for the same reason.

**Known here:** this Mac has no git name or email. Use the identity of the earlier commits for
each commit, or ask the user to set it. The `superpowers` skills are not installed.

Everything below is from the first session. The spec replaces it where they differ.

## What the user asked for

- An iOS app for frame-by-frame animation: layers, drawing on layers,
  onion skins, "etc." Scope the MVP together with the user.
- Apple Pencil support is a first-class input.
- Be "very aware" of iPhone Duo support.
- "Extremely MVVM" architecture, modeled on the thrum repo.
- Use the thrum requirements system (the ledger and `reqs.sh`).

## Repo state (`/Users/nick/source/drawd`)

- Blank Xcode 27 SwiftUI template: `drawd/drawdApp.swift`,
  `drawd/ContentView.swift`, empty `drawd/Models/`, `drawd/ViewModels/`,
  `drawd/Views/`. Test targets `drawdTests`, `drawdUITests`.
- Project file is `drawd.xcodeproj/project.xcproj` (new Xcode 27 format).
- Bundle id `com.latentactor.drawd`. Deployment target iOS 27.2.
  `TARGETED_DEVICE_FAMILY` = `1,2` (iPhone and iPad).
- `SWIFT_DEFAULT_ACTOR_ISOLATION` = `MainActor`, but `SWIFT_VERSION` = `5.0`.
  thrum builds in Swift 6 mode. Probably raise it to 6.
- Only branch is `main`. No `develop`.

## The thrum system to port (`../thrum` on the old machine)

Copy these from thrum if the new host does not have it:

- `reqs.sh` — the ledger router. Hard-codes thrum specifics that must change:
  `SRC_TREES="thrum thrumEvaluations Tools"`, `BASE=${REQS_BASE:-develop}`,
  and the `changed_source` grep `^(thrum|thrumEvaluations|Tools)/`.
- `docs/requirements/CONVENTIONS.md` — rules for statements and decisions
  (STE writing, permanent IDs like `ABC-12`, write-once decision files in
  `decisions/<area>/YYYY-MM-DD-slug.md` with `date`/`affects`/`supersedes`
  frontmatter, `⚠ Not yet true` callouts tied to a backlog story).
- `docs/requirements/INDEX.md` — area table plus the `## Owned paths`
  block that `reqs.sh` parses. Every source file needs an owning area.
- `CLAUDE.md` — the architecture mandate: dumb declarative views, view models
  orchestrate but do not implement, one-concern injectable services, policy
  as pure unit-tested functions, documented exceptions (thrum's is StoreKit).
- `./reqs.sh --check` runs as the first build phase of the test target.

## Findings already shared with the user

1. **The ledger records as-built behavior, not plans.** In a new repo it
   starts near-empty. The MVP scope goes in a spec
   (`docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`); ledger statements
   land with each feature.
2. **Strict MVVM conflicts with the stroke hot path.** Routing every Pencil
   sample through an `@Observable` view model invalidates SwiftUI at 120 Hz
   and drops frames. Live inking needs a written MVVM exception, like
   thrum's StoreKit one.
3. **iPhone Duo** (announced 2026-09-09, press sources, no Apple dev docs
   found then; Pencil support has since shipped in iOS 27.2, USB-C model only):
   5.4" outer and 7.6" inner displays, both 120 Hz. Pencil
   announced for both screens "later in 2026", not at launch. Fold/unfold
   moves the app between compact and regular width; the canvas must keep
   zoom, scroll position, and current frame across the resize. Safe areas
   are asymmetric (camera on one side), and Split View gives different
   insets per edge. Re-check Apple's docs and HIG now; Pencil may have
   shipped since.

## Open topics not yet raised with the user

- Drawing engine: PencilKit (`PKCanvasView`, cheap, but per-layer onion
  skinning means stacked canvases or rasterized `PKDrawing`s) versus a
  custom Metal stroke renderer (full control, much more work). This is the
  main "approaches" fork.
- Whether iPad is in MVP scope (template already targets it).
- Document model and persistence, undo, playback, export formats.

## Next steps (brainstorming skill order)

1. Get the answer to the open question above; keep asking one question at a
   time, playing back each understood part.
2. Lay out 2–3 approaches in a message of their own, recommend one, let the
   user pick.
3. Write the full design doc in `docs/superpowers/specs/`, run the builder
   check subagent, bring back the user-only questions once, get approval.
4. Invoke `superpowers:writing-plans`. No code before the design is approved.

User preferences seen: simple English in docs (thrum `CLAUDE.md`), Apple
facts cited from Apple sources, commits as lowercase `feat:`/`fix:`/`docs:`.
