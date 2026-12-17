# drawd — agent/developer guide

drawd is a digital flip book for iPhone and iPad: draw on a page, flip, draw again, play. The
iPhone Duo and the Apple Pencil are first-class. When a feature adds power but also adds
steps, leave it out.

What the app does: `./reqs.sh`. What is left to build: `BACKLOG.md`. Where to start:
`HANDOFF.md`. The design: `docs/superpowers/specs/2026-12-16-flip-book-mvp-design.md`.

When creating documentation or interacting with the maintainer, use simple english.

## Build environment

- Prefix every `xcodebuild` with `DEVELOPER_DIR=/Applications/Xcode.app`, and run it in the
  foreground. Xcode 27.3. The deployment target is iOS 27.2.
- Simulator: **iPhone Duo, iOS 27.3**. Second check: a regular iPhone or an 11-inch iPad.
- Pass `-parallel-testing-enabled NO`. Parallel runs clone the simulator and fill the disk.
- One simulator build at a time on this Mac. Other projects use it too.
- **Swift 6 language mode.** The app and `drawdTests` default to the main actor.
  `drawdUITests` does not. Treat a concurrency warning as an error.
- The project file is `drawd.xcodeproj/project.xcproj`, in Xcode's readable format. Edit it
  with `xcodeproj` and `xcprojformatter` in `/Applications/Xcode.app/Contents/Developer/usr/bin`.
  Source folders are synchronized: a new file needs no project edit.

```sh
DEVELOPER_DIR=/Applications/Xcode.app xcodebuild test \
  -project drawd.xcodeproj -scheme drawd -parallel-testing-enabled NO \
  -derivedDataPath build/dd \
  -destination 'platform=iOS Simulator,name=iPhone Duo,OS=27.3'
```

Two test plans: `Unit` (the default) runs `drawdTests`. `Full` adds `drawdUITests`. Add
`-only-testing:drawdTests/<Suite>` while you iterate. Run `Unit` once when the work is done,
and `Full` once before a merge.

No command folds the Duo simulator, so a UI test cannot. Use the simulator tool's
`set_posture`, or Device Hub by hand.

## Requirements

`docs/requirements/` is a ledger of the as-built behavior of drawd. It is binding.

```sh
./reqs.sh                       # route the branch diff to the area files to read
./reqs.sh <path>...             # route the given paths
./reqs.sh DRW-1                 # a statement, and the decisions that affect it
./reqs.sh --check               # lint the ledger and the index
./reqs.sh --check-diff          # areas whose code changed but whose ledger did not
```

- Before you write code, run `./reqs.sh` on the paths you will change. Before you change a
  requirement, run `./reqs.sh <ID>`.
- When the story was ambiguous and you chose, write a decision file, without being asked.
- A decision file is write-once. A requirement carries no reason and no history.
- A new source file needs an owner in `INDEX.md`, in the same commit. The script sees only
  files that git tracks, so `git add` first.
- `./reqs.sh --check` is the first build phase of `drawdTests`. A broken ledger fails the test
  build.

`docs/requirements/CONVENTIONS.md` has the full rules.

## Architecture mandate

Strict MVVM with a service layer:

- **Views are declarative and dumb.** They render state and forward what the user did.
- **View models orchestrate. They do not implement.** They hold screen state and call
  services.
- **Services own one concern each**, behind a narrow protocol, and can be replaced in tests.
- **Policy is pure functions** in `drawd/Policy/`, marked `nonisolated`, with unit tests.
  Never scatter a policy condition at call sites.
- **The one exception is live ink.** `PKCanvasView` draws Pencil samples itself. A view model
  hears about a stroke only when it is finished. The exception covers the canvas view and its
  coordinator only.

## Conventions

- Spec, then plan, then code: `docs/superpowers/specs/` and `docs/superpowers/plans/`.
- **Check Apple facts against Apple**: the documentation, the SDK headers, or a WWDC session.
  Name the source. Label a device observation as one, and a guess as a hypothesis.
- **A drawing is sacred.** Nothing the app decides can lose, move, or swap a stroke.
- Code never checks for a device model or a fixed width. It reads size classes, safe areas,
  and reserved regions.
- Commits: lowercase `feat:` / `fix:` / `docs:` / `test:` / `refactor:` / `chore:`.
- **Manual checks:** ask for at most five, each well under a minute, chosen for the change.
  If one cannot be run, say what is unverified.

## Definition of done

1. Unit tests for new policy. One full `Unit` run passes.
2. Screens are checked on the Duo closed, open, and half open.
3. `./reqs.sh --check-diff` names no area, and `./reqs.sh --check` exits 0.
4. The shipped story is gone from `BACKLOG.md`.
