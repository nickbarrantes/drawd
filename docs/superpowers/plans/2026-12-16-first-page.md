# First page: implementation plan

Covers steps 1 and 2 of the order of work in
`docs/superpowers/specs/2026-12-16-flip-book-mvp-design.md` ("the spec").

**Goal:** the repo has thrum's rules and ledger, and the app shows one page that a person can
draw on with a finger or a Pencil, on every device and through a fold.

**Not here:** more pages, undo, saving, the shelf, layers, onion skin, playback, share. Steps
3 to 8 get their own plans, because Task 3 here can change the editor layout they build on.

**How to run it:** one task at a time, in order. Write the test first for every policy type.
Tick the boxes as you go.

## Rules for every task

- Branch `feature/first-page`, made from `docs/session-handoff` (the spec is not on `main`).
- Put `DEVELOPER_DIR=/Applications/Xcode.app` before every `xcodebuild`, and run it in the
  foreground. Pass `-parallel-testing-enabled NO`. One simulator build at a time on this Mac.
- Simulator: **iPhone Duo, iOS 27.3**. Second check: a regular iPhone or an 11-inch iPad.
- Swift 6. A concurrency warning is an error.
- Policy and models are `nonisolated` and pure. Views hold no policy.
- Each new source file gets an owner in `INDEX.md` in the same commit. `./reqs.sh --check`
  must print `reqs: ok`.
- Commits: lowercase `feat:`, `fix:`, `docs:`, `test:`, `chore:`.

```sh
DEVELOPER_DIR=/Applications/Xcode.app xcodebuild test \
  -project drawd.xcodeproj -scheme drawd -parallel-testing-enabled NO \
  -destination 'platform=iOS Simulator,name=iPhone Duo,OS=27.3'
# one suite: add -only-testing:drawdTests/<Suite>
```

## What to look at hardest in review

1. A late stroke can never change a page other than the one it was drawn on (Task 4).
2. A cancelled stroke never leaves the canvas stuck (Task 4).
3. The canvas view is made once for each editor (Task 3).
4. Fingers draw on a device that has never seen a Pencil (Task 6).

---

## Task 1: Project settings

**Files:** `drawd.xcodeproj/project.xcproj`, new `drawd/Info.plist`, `.gitignore`,
`Unit.xctestplan`, `Full.xctestplan`, `drawd.xcodeproj/xcshareddata/xcschemes/drawd.xcscheme`.

`sound-only` uses the same project format. Copy the shape of its settings, scheme, and test
plans from there. The target ids for drawd are in `project.xcproj`.

- [x] `SWIFT_VERSION` = `6.0` in the three targets.
- [x] `SWIFT_DEFAULT_ACTOR_ISOLATION` = `MainActor` in `drawdTests`. Leave `drawdUITests`
      without it, because its classes override nonisolated XCTest methods.
- [x] `ENABLE_USER_SCRIPT_SANDBOXING` = `NO` in `drawdTests` only.
- [x] One window: remove `INFOPLIST_KEY_UIApplicationSceneManifest_Generation`. Set
      `INFOPLIST_FILE` = `drawd/Info.plist` and keep `GENERATE_INFOPLIST_FILE` on. The file has
      `UIApplicationSceneManifest` → `UIApplicationSupportsMultipleScenes` = false. The
      `drawd` folder is synchronized with the target, so make sure the plist is not also copied
      as a resource.
- [x] `.gitignore`: `.DS_Store`, `xcuserdata/`, `build/`, `.claude/worktrees/`. Then
      `git rm -r --cached drawd.xcodeproj/xcuserdata`.
- [x] A shared scheme `drawd` with the plans `Unit` (default, `drawdTests`) and `Full`
      (`drawdTests` and `drawdUITests`).
- [x] Remove the template tests. Keep one UI test that launches the app.

**Check:** the test command passes. In the built app,
`plutil -p <app>/Info.plist | grep -A2 SceneManifest` shows multiple scenes as false.

**Commit:** `chore: swift 6, one window, a shared scheme, and two test plans`

## Task 2: The requirements ledger

**Files:** `reqs.sh`, `docs/requirements/{CONVENTIONS,INDEX,launch-and-composition}.md`,
`CLAUDE.md`, `BACKLOG.md`, `project.xcproj`.

- [x] Copy `reqs.sh` from `../sound-only`, which already uses `main` as its base. Change
      `SRC_TREES` to `drawd` and the changed-source pattern to `^drawd/`.
- [x] Copy `CONVENTIONS.md` from `../thrum`. Replace its word list with section 2 of the spec,
      and its examples with drawd ones.
- [x] `INDEX.md` starts with one area, `launch-and-composition (APP)`, that owns
      `drawd/drawdApp.swift`, `drawd/Info.plist`, and `drawd/Assets.xcassets/**`. The other
      areas arrive with their first file.
- [x] `APP-1`: the app has one window. Add a decision file with the reason: two windows could
      edit the same book.
- [x] `CLAUDE.md`, short, in simple English: what drawd is, the build commands above, how to
      use `./reqs.sh`, the architecture rules, the live ink exception, and thrum's rules on
      Apple facts and on asking for device checks. Point to the spec.
- [x] `BACKLOG.md`: steps 3 to 8 of the spec as stories, plus fill, iCloud, and sound as later.
- [x] Add a script phase, "Lint the requirements ledger", as the first build phase of
      `drawdTests`. The syntax is in `sound-only`'s `project.xcproj`.

**Check:** `./reqs.sh --check` prints `reqs: ok`. Add an unowned Swift file, see the test build
fail, and remove it.

**Commit:** `chore: add the requirements ledger and the project guide`

## Task 3: The editor layout, and proof that the canvas survives a fold

Do this before any drawing feature. The result decides the shape of the editor.

**Files:** `drawd/Models/PageShape.swift`, `drawd/Policy/EditorLayout.swift`,
`drawd/Views/Editor/{EditorView,EditorArrangement,FlipCanvas}.swift`,
`drawdTests/EditorLayoutTests.swift`. Delete `ContentView.swift`. New area `layout (LAY)`.

```swift
nonisolated enum PageShape: String, Codable, Sendable { case wide, square, tall
    var size: CGSize }   // 1024×768, 1024×1024, 768×1024

nonisolated struct EditorLayout: Equatable, Sendable {
    var page: CGRect
    var controls: CGRect
    static let stripThickness: CGFloat = 96
    /// `fold` is the active division region in the same coordinates, or nil.
    static func make(in bounds: CGRect, fold: CGRect?) -> EditorLayout
}
```

Rules for `make`, each with a test:

- [x] No fold, taller than wide: controls are a row of `stripThickness` at the bottom.
- [x] No fold, wider than tall: controls are a column of `stripThickness` at the trailing edge.
- [x] A fold that runs side to side: the page is all the space above it. The controls are the
      strip directly below it.
- [x] A fold that runs top to bottom: the page is all the space before it. The controls are the
      strip directly after it.
- [x] For every case: neither frame touches the fold, both are inside the bounds, and neither
      is empty. Include the outer display's safe area, a narrow Split View, and an iPad.

Then the views:

- [x] `EditorArrangement` is a `Layout` with two subviews. `EditorView` reads
      `reservedRegions(kind: .division)` in a `GeometryReader`, which returns active regions
      only, and passes the fold on. There is no `if` around either subview.
- [x] `FlipCanvas` is a `UIViewRepresentable` around a plain `PKCanvasView` for now, with
      `.anyInput`. `makeUIView` writes one line to the log.
- [x] The controls are a placeholder row.

**Check, with the simulator tool, not by hand:** build, launch, draw two strokes. Then go
closed → open → half open → open → closed with `set_posture`, and rotate in each pose. Take a
screenshot each time.

- [x] `makeUIView` was logged **once**.
- [x] Both strokes are there after every step.
- [x] Nothing touches the fold, and the controls show in every pose, closed landscape included.

**If the canvas is made twice:** stop. Move the canvas into a UIKit container that the editor
owns, as section 14 of the spec says, and run the same check. Tell the owner before going on.

**Ledger:** `LAY-1` the page and the controls show in every pose. `LAY-2` nothing sits on the
fold. `LAY-3` a fold or a rotation never rebuilds the canvas. A decision file says why
`ArrangementView` lost.

**Commit:** `feat: lay out the editor around the fold and keep one canvas`

## Task 4: The canvas and the settle step

**Files:** `drawd/Models/Cel.swift`, `drawd/Policy/CanvasSettling.swift`,
`drawd/Views/Editor/{InkCanvasView,FlipCanvas,CanvasCoordinator}.swift`,
`drawd/ViewModels/EditorViewModel.swift`, and tests. New area `drawing (DRW)`.

```swift
nonisolated struct Cel: Sendable { var revision: UUID; var drawing: PKDrawing }

nonisolated struct CanvasSettling: Equatable, Sendable {
    static let timeout: TimeInterval = 0.25
    mutating func toolBegan()
    mutating func toolEnded(at now: TimeInterval)   // also for a cancelled gesture
    mutating func drawingChanged()
    func isSettled(at now: TimeInterval) -> Bool
    var deadline: TimeInterval? { get }             // nil when idle or a tool is down
}
```

Tests for `CanvasSettling`:

- [x] A new value is settled. It is not settled while a tool is down, however long that is.
- [x] After the tool ends it is not settled. It settles on a change, or at the deadline.
- [x] A cancelled stroke with no change settles at the deadline.
- [x] A change from stroke 1 that arrives during stroke 2 does not settle stroke 2.

Then the canvas:

- [x] `InkCanvasView` is a `PKCanvasView` that returns nil for `undoManager`. It is clear, not
      opaque, and fixed to light mode.
- [x] `CanvasCoordinator` knows which cel it loaded. It has `load(_ cel:)` and
      `settle() async`. Nothing can load a cel without settling first.
- [x] On a change, it reads the drawing. If the drawing equals the one it loaded, it does
      nothing. Otherwise it gives the drawing, with the id of the **loaded** cel, to the view
      model.
- [x] It also watches `drawingGestureRecognizer` for cancelled and failed, and calls
      `toolEnded`.
- [x] `EditorViewModel` holds one cel. It gives the cel a new revision for each stroke.

Coordinator tests, with a fake clock and direct delegate calls:

- [x] A load asked for while a late stroke is pending. The stroke goes to the first cel, and
      the second cel is untouched.
- [x] A cancelled stroke, then a load. The load happens and no ink changes.
- [x] A drawing set by code reports no stroke.

**Check:** draw in the simulator in dark mode. The paper is white and black ink is black.

**Ledger:** `DRW-1` a stroke belongs to the drawing it was made on. `DRW-2` paper is white in
dark mode. A decision file records the live ink exception to MVVM.

**Commit:** `feat: draw on a page, and never lose or misplace a late stroke`

## Task 5: Zoom, pan, and keeping your place

**Files:** `drawd/Policy/CanvasViewport.swift`, `FlipCanvas`, `CanvasCoordinator`, tests.

```swift
nonisolated struct CanvasViewport: Equatable, Sendable {
    var zoom: CGFloat = 1          // 1 = the page fits; 1...8
    var center: CGPoint            // in page coordinates
    static func fitScale(page: CGSize, in view: CGSize) -> CGFloat
    func placement(page: CGSize, in view: CGSize)
        -> (scale: CGFloat, offset: CGPoint, inset: UIEdgeInsets)
}
```

- [x] Tests: fit for the three shapes in a tall, a wide, and a square view. A page smaller than
      the view is centered. The same `zoom` and `center` come back after a size change and after
      changing back. A zero-size view does not divide by zero.
- [x] The page has edges: ink outside it is not visible.
- [x] Two fingers pan and zoom (the pan gesture needs two touches). A double tap with two
      fingers returns to fit.
- [x] When the bounds change, the coordinator places the canvas again from the viewport.

**Check:** zoom into a corner, then fold and unfold with the simulator tool. The same spot is
in the middle.

**Ledger:** `LAY-4` a fold or rotation keeps the zoom and the center.

**Commit:** `feat: zoom and pan the page, and keep the place through a fold`

## Task 6: Fingers and Pencil

**Files:** `drawd/Policy/InputPolicy.swift`, `drawd/Services/PreferenceStore.swift`,
`drawd/Services/AppServices.swift`, `EditorViewModel`, the coordinator, tests.

```swift
nonisolated enum InputPolicy {
    /// `userChoice` is nil until the user touches the switch.
    static func fingersDraw(userChoice: Bool?, pencilSeen: Bool, systemPencilOnly: Bool) -> Bool
}
```

- [x] Tests for all 12 combinations. The user's choice wins. Otherwise fingers draw only when
      no Pencil was seen and the system setting is off.
- [x] `PreferenceStore` is a protocol over `UserDefaults`, with a memory version for tests.
- [x] The canvas watches for a touch of type `.pencil` without taking it from the canvas. The
      first one is remembered. The stroke that reveals the Pencil is kept.
- [x] The system setting is `UIPencilInteraction.prefersPencilOnlyDrawing`. Read it again when
      the app becomes active.
- [x] The book menu has "Draw with finger".

A one-finger swipe flips pages from step 3 on. Until then it does nothing in Pencil mode.

**Ledger:** `DRW-3` to `DRW-5`: fingers draw until a Pencil is seen, the switch wins, and the
app remembers both.

**Commit:** `feat: fingers draw until the app sees a pencil`

## Task 7: Tools, ink, and recolor

**Files:** `drawd/Models/DrawingTool.swift`, `drawd/Policy/StrokeRecoloring.swift`,
`drawd/ViewModels/ToolsViewModel.swift`, `drawd/Views/Editor/{EditorToolbar,InkPopover}.swift`,
tests.

- [x] Tools: pen, pencil, marker, eraser (`PKEraserTool`, bitmap, with a width), and lasso.
- [x] `ToolsViewModel` holds the tool, one of three widths, and the color. It remembers them,
      and knows the previous tool.
- [x] Standard SwiftUI toolbars, with no custom bar. Back, undo, redo, onion skin, layers, and
      share are not built yet, so they are not shown.
- [x] Pen, eraser, and ink have a high `ToolbarItemVisibilityPriority`.
- [x] The ink popover has three widths, eight colors, and a `ColorPicker`.
- [x] `StrokeRecoloring.recolor(_ drawing:, strokes: Set<UUID>, to:)` keeps the order, path,
      mask, transform, seed, render group, and render state of each stroke. Tests cover a
      partly erased stroke and an id that is not there.
- [x] A tap on a color while strokes are selected recolors them and keeps them selected.

**Check:** screenshots on the Duo closed (both orientations), open (both), and half open, and
on a regular iPhone. Pen, eraser, and ink are visible in all of them. The rest are in the
overflow menu and work from there.

**Ledger:** `DRW-6` the eraser removes what it touches. `DRW-7` a color tap recolors selected
strokes.

**Commit:** `feat: drawing tools, widths, colors, and recolor`

## Task 8: Pencil double-tap and squeeze

**Files:** `drawd/Policy/PencilAction.swift`, `EditorView`, tests.

- [x] A pure function maps `PencilPreferredAction` and the current tool to the next tool.
      `.switchEraser` goes to the eraser and back. `.switchPrevious` goes to the last tool.
      Every other action does nothing.
- [x] `onPencilDoubleTap` and `onPencilSqueeze` call the view model with the user's preferred
      action. Squeeze acts once, when it ends.

**Check:** unit tests only. The USB-C Pencil has neither gesture, so this needs an iPad and a
Pencil that has them. Say so if it is not tested on hardware.

**Commit:** `feat: follow the system setting for pencil double-tap and squeeze`

## Task 9: Finish

- [x] One full `Full` run. Report failures as they are.
- [x] `./reqs.sh --check` and `./reqs.sh --check-diff` are clean.
- [x] Review the whole branch diff against "What to look at hardest".
- [x] `docs/device-checklist.md`, and update `HANDOFF.md` and `BACKLOG.md`.
- [x] Ask the owner for these checks on the real iPhone Duo. All five passed on 2026-12-17:
  1. Draw a fast zigzag with the Pencil. Does the line keep up?
  2. Rest your palm on the screen while you draw. Is there stray ink?
  3. Fold the phone in the middle of a stroke. Is everything else still there?
  4. With the phone half open, can you reach the tools?
  5. Draw with a finger before you use the Pencil. Does it work?
- [x] Plan step 3: `docs/superpowers/plans/2026-12-17-the-book.md`.
