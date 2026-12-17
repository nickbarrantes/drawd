# drawd MVP: a flip book

Date: 2026-12-16. Status: **approved by the owner on 2026-12-16**.

## 1. What it is

drawd is a digital flip book for a hobbyist. You open it, draw on a page, flip to the next
page, draw again, and press play.

**The rule for every choice:** when a feature adds power but also adds steps, drawd leaves
it out.

### Agreed with the owner

- The user is the owner, or a hobbyist. The result is a short loop to share.
- It feels like a flip book first. Nothing about a drawing is final: strokes stay live.
- Fill (tap a shape to color it) is **not** in the MVP. It can come later (section 11).
- Layers, onion skins, Apple Pencil, iPhone Duo, strict MVVM, and thrum's requirements
  ledger are all in.

### Done means

A person who has never seen the app can draw a 10-page loop, play it, and send it to a
friend as a GIF, with no instructions. On an iPhone Duo they can fold or unfold the device
at any point and lose nothing.

## 2. Words

| Word | Meaning |
|---|---|
| **book** | One animation. It has a shape, a speed, layers, and pages. |
| **page** | One moment of the animation. The user never sees the word "frame". |
| **hold** | How many beats a page stays on screen. 1 is normal. |
| **drawing layer** | A layer with a different drawing on every page. |
| **background layer** | A layer with one drawing that shows on every page. |
| **cel** | One drawing: one drawing layer on one page, or one background layer. |

## 3. What the user can do

### Shelf

- The shelf shows every book as a thumbnail of its first page, newest edit first.
- **+** makes a book and opens it on an empty page 1. There is no setup form.
- A long press on **+** picks the shape: wide 4:3 (1024 × 768, the default), square
  (1024 × 1024), or tall 3:4 (768 × 1024). The shape is fixed after that.
- A long press on a book gives rename, duplicate, and delete. Delete asks first.
- The first launch skips the shelf and opens a new book. Later launches open the shelf.
- A new book is named with its date. A book with no drawing at all is discarded when it
  closes.

### Drawing

- Tools: pen, pencil, marker, eraser, and lasso. There are three widths and a small color
  palette with a full color picker at its end.
- The eraser rubs out what it touches. It does not remove whole strokes.
- The lasso moves strokes. When strokes are selected, a tap on a color recolors them.
- Two fingers zoom and pan. A double tap with two fingers fits the page to the screen.
- **Fingers and Pencil.** Fingers draw until the app sees a Pencil. From then on the Pencil
  draws, and a one-finger swipe on the page flips pages. The system setting "Only Draw with
  Apple Pencil" does the same from the start. The app remembers that it saw a Pencil. A "Draw
  with finger" switch in the book menu overrides both, and stays as the user set it.
- No tool needs pressure. The USB-C Pencil, the only one that works on iPhone Duo, has none.
- On an iPad with a Pencil that has double-tap or squeeze, drawd follows the user's system
  setting for switch to eraser and switch to last tool. It ignores the other actions.

### Pages

- A strip shows all pages as thumbnails. A tap goes to a page. A drag along the strip
  scrubs, like running a thumb down a real flip book.
- **Next** goes forward one page. On the last page, Next adds an empty page. It adds nothing
  if the last page is itself empty, so repeated taps do not make a tail of blanks. A page is
  empty when no drawing layer has a stroke on it. Next is disabled at the page limit.
- A swipe forward is the same as Next. There is no Previous button: swipe back, or use the
  strip.
- A long press on a page gives duplicate, insert a page after, hold, and delete. A long
  press and drag reorders.
- Hold is 1 to 12 beats, set with a stepper.
- A book always has at least 1 page. It can have at most 720 (1 minute at 12 beats per
  second with no holds).

### Layers

- A new book has one drawing layer. Most books need nothing else.
- The layers list can add a drawing layer or a background layer, up to 5 in total. It can
  rename, reorder, hide, and delete them. Delete asks first when the layer has any drawing.
- The kind of a layer is fixed when it is made.
- A book always has at least 1 drawing layer.
- A new drawing layer goes above the active one. A new background layer goes to the bottom.
  A new layer gets a name by itself and becomes active.

### Onion skin

- One button, on or off. It is on in a new install, and the app remembers the choice.
- It shows the page before in red and the page after in blue, both faint.
- It shows all visible drawing layers together, as one picture, below the lowest visible
  drawing layer. Background layers are not tinted, because they do not change.
- The first page has no page before it, and the last has no page after it. It does not wrap.
- It hides during playback, and while a background layer is active.

### Playback

- Play loops from the current page. Stop returns to the page where play began.
- A touch on the page stops playback. A tap on the strip stops it and goes to that page.
- Speed is 6, 12, or 24 beats per second. 12 is the default. It is one setting
  per book, in the book menu.
- If the device cannot render fast enough, playback skips pages and keeps the speed.

### Undo

- Undo covers every change to a book: strokes, pages, layers, holds, and speed. It goes back
  100 steps. It jumps to the page and layer where the change happened.
- Undo history ends when the book closes.

### Share

- Share offers **GIF** and **Video**, then opens the system share sheet.
- GIF: longest side 800 pixels, loops forever. Video: H.264 MP4, longest side 1920 pixels,
  no sound. A short loop repeats, always whole, until the video is at least 3 seconds long.
  Without this, 10 pages would make a video of 0.8 seconds.
- Export shows progress and can be cancelled. Both use a white paper background.

### Saving

- Saving is automatic. There is no save button. A book saves 1 second after the last change.
  During steady drawing it saves at least every 10 seconds. It saves at once when it closes or
  the app leaves the foreground.

## 4. Non-goals for the MVP

Fill. Sound. Photo, video, or camera import. iCloud sync and accounts. More than one window.
Layer groups, masks, opacity, and blend modes. Keyframes and tweening. Onion skin settings.
Custom brushes. Custom canvas sizes. Import of other animation formats. Dark paper.

## 5. Screens and iPhone Duo

There are two screens: the shelf and the editor. Layers, color, and share are popovers where
there is room, and sheets where there is not. Color is always a popover, because a sheet covers the
ink button on a closed Duo.

### Editor layout

- The page (canvas) takes all the space it can get.
- Everything except the strip is in standard SwiftUI toolbars. On the Duo the system moves
  them to the side, except on the inner display in portrait. Apple says not to override that,
  so we do not build a custom bar.
- The toolbars hold: back, undo, redo, pen, pencil, marker, eraser, lasso, ink (color and
  width in one popover), onion skin, layers, share, and the book menu (speed, finger drawing).
- They do not all fit on the outer display, and the system moves the rest to an overflow menu.
  Back, undo, pen, eraser, and ink stay visible longest (`ToolbarItemVisibilityPriority`).
- The page strip, with Play and Next, is the "controls" view below or beside the page. It is
  always one row (or one column beside the page), in every pose.
- The page and the controls are placed by `EditorArrangement`, a small SwiftUI `Layout` with
  exactly two views. A pure function, `EditorLayout`, computes both frames from the size and
  the fold. When the Duo is half open, the page is above (or leading) and the controls are
  below (or trailing). Neither touches the fold.
- We do not use Apple's `ArrangementView`. Its split style shows only the primary view when a
  closed Duo is in landscape, so the strip would disappear. A custom layout also keeps the
  same two views alive. sound-only does this, and saw its views survive every layout change
  in the simulator (sound-only, `docs/iphone-duo.md` and the decision
  `device-poses/2026-11-20-pose-transitions`).

### What folding must not change

- The current page, layer, tool, selected color, and playback state stay the same.
- The zoom stays the same relative to "fit", and the same point of the page stays in the
  middle of the canvas.
- The canvas view is **one instance for the life of the editor**. A layout change moves and
  resizes it. No `if` on size class can wrap it, because that would rebuild it and lose a
  stroke in progress.
- If a fold interrupts a stroke, either the whole stroke is kept or none of it is. A
  cancelled stroke also clears the "tool is down" state, so page flips do not stay blocked.

### Layout rules

- Use size classes and safe area insets. Never check for a device model or a fixed width.
- Treat each safe area edge on its own. On the Duo they are often not equal.
- Nothing the user taps sits on the fold. `EditorLayout` reads `ReservedRegion` with kind
  `.division`, and so does any other custom view that can reach the fold.

### Device matrix

| Device | Why |
|---|---|
| iPhone Duo: outer, inner, half open, both orientations | The main target |
| iPhone Duo: Split View on the inner display | Narrow, with unequal insets |
| A regular iPhone | Smallest common width |
| iPad, 11-inch | Pressure, squeeze, and a large canvas |

In the simulator, hoteld measured the Duo at 466 × 678 pt (outer) and 669 × 951 pt (inner).
These numbers are for choosing test sizes only. Code must not contain them.

## 6. Architecture

Strict MVVM with a service layer, as in thrum:

- **Views** are declarative. They show state and pass on what the user did.
- **View models** hold screen state and call services. They do not do the work themselves.
- **Services** do one job each, behind a narrow protocol, and can be replaced in tests.
- **Policy is pure functions** with unit tests. No view or view model has its own copy.

### The one exception: live ink

Pencil samples do not pass through a view model. `PKCanvasView` draws them itself, inside
one `UIViewRepresentable`. The view model hears about a stroke only when it is finished.
Sending each sample through an `@Observable` object could redraw SwiftUI at up to 120 Hz and
drop frames.

The exception covers only the canvas view and its coordinator. They hold no policy and do no
saving. This becomes a decision file in the ledger with the first drawing feature.

### Parts

| Kind | Name | Job |
|---|---|---|
| Model | `Book`, `Page`, `Layer`, `Cel` | Plain `Sendable` values. `Cel` holds a `PKDrawing` and a `revision` UUID. |
| Policy | `BookEditing` | Every change to a book: `(Book, edit) -> Book`. Holds all the limits. |
| Policy | `PageFlipping` | What Next and Previous do, including when Next adds a page. |
| Policy | `PlaybackClock` | Which page shows at a given time, with holds and looping. |
| Policy | `OnionSkin` | Which pages and layers show, and their tint. |
| Policy | `InputPolicy` | Whether fingers draw or flip. |
| Policy | `CanvasViewport` | Zoom and center after a size change. |
| Policy | `EditorLayout` | The frames of the page and the controls, clear of the fold. |
| Policy | `CanvasSettling` | When a late stroke has arrived, or will not (section 7). |
| Policy | `GIFTiming` | Delays for each page (section 9). |
| Policy | `StrokeRecoloring` | A drawing with the selected strokes in a new color. |
| Policy | `UndoHistory` | A capped stack of book values, each with its page and layer. |
| Service | `BookStore` (actor) | Load, save, list, duplicate, and delete books on disk. |
| Service | `PageRenderer` (actor) | Turn cels and pages into images. Has a cache with a size limit. |
| Service | `PlaybackTicker` | A display link that reports elapsed time. |
| Service | `GIFExporter`, `VideoExporter` | Write a file and report progress. |
| Service | `PreferenceStore` | Onion skin, finger drawing, and the last tool. |
| View model | `ShelfViewModel` | The list of books. |
| View model | `EditorViewModel` | The open book, current page and layer, undo, and autosave timing. |
| View model | `ToolsViewModel` | Tool, width, and color. |
| View model | `PlaybackViewModel` | Play, stop, and the page on show. |
| View model | `ShareViewModel` | Export choice, progress, and the finished file. |

`AppServices` builds the services once and hands them out. There are no singletons.

The app target puts everything on the main actor by default. Models and policy are marked
`nonisolated`, so the `BookStore` and `PageRenderer` actors can use them.

### The data

```
Book   id, title, shape, beatsPerSecond, layers: [Layer], pages: [Page], createdAt, editedAt
Layer  id, name, isVisible, kind: .drawing | .background(Cel)     // bottom layer first
Page   id, hold, cels: [LayerID: Cel]                             // no entry = empty
Cel    revision: UUID, drawing: PKDrawing
```

Each change to a drawing gives its cel a new `revision`. The canvas, the cache, and the store
all use the revision to know whether something changed.

A `Book` is a value, so one undo step is the book before the change. Swift shares unchanged
drawings between copies, so 100 steps cost little more than the strokes that differ.

## 7. Canvas details that will bite

1. **Late strokes.** Apple's header says `canvasViewDrawingDidChange` can arrive *after*
   `canvasViewDidEndUsingTool`, because Pencil data arrives late. It also says the call may
   never come if the stroke is cancelled. The call does not say which stroke it is about. If
   the canvas already shows the next page, reading it would copy that page over the old one.
   So the canvas has one **settle** step. Page flips, undo, layer switches, play, share, close,
   and saving on exit all wait for it. Settle waits until no tool is down and the change has
   arrived, or for 0.25 seconds after the tool lifts. It then gives the canvas's drawing to the
   cel that was loaded. Only after that can the canvas load another cel.
2. **Setting a drawing may also report a change.** The header does not say. The coordinator
   ignores a change only when the drawing equals the one it loaded. It does not use an "ignore
   the next change" flag, because a wrong flag would drop a real stroke.
3. **PencilKit has its own undo.** It would undo a stroke on a page that is no longer showing.
   `undoManager` is read-only, so a small `PKCanvasView` subclass overrides it to return nil.
   Only `UndoHistory` undoes.
4. **Fingers do not draw by default here.** With no `PKToolPicker` on screen, the default
   policy lets only a Pencil draw (SDK header). `InputPolicy` always sets `.anyInput` or
   `.pencilOnly`.
5. **Dark mode changes ink colors.** PencilKit turns dark ink light in dark mode. Paper is
   always white, so the canvas and every render are fixed to light mode.
6. **Two-finger pan.** The canvas's own pan gesture needs a minimum of two touches. Otherwise
   it takes the one-finger page flip.

The stack on screen, bottom to top: paper, images of the layers below, onion skin, the live
canvas for the active layer, images of the layers above. All of them share one zoom and
offset. The onion skin sits lower in the stack when a lower drawing layer is visible, as
section 3 says. Images render again at the new scale when a zoom ends.

A hidden layer cannot be drawn on. If the active layer is hidden, the canvas says so.

## 8. Storage

Each book is a folder in Application Support, not in iCloud Drive or the Files app:

```
Books/<book id>/
  book.json                 format version, and everything in Book except the strokes
  drawings/<revision>.drawing   PKDrawing data, one file per cel, never changed once written
  thumbnail.png             first page, safe to delete
```

Save order: write every drawing file the book refers to that is not on disk, then replace
`book.json` in one atomic step, then delete drawing files that nothing refers to. If the app
dies at any point, the old or the new book is complete on disk. Never a mix.

"Not on disk" matters, not "new". After draw, save, and undo, the book refers again to an old
revision whose file is already deleted. That file must be written again.

When the app leaves the foreground, the save runs in a background task, so iOS lets it finish.

- A drawing file that does not open shows as an empty cel with a warning. `book.json` keeps a
  list of these files, and the app never deletes them while the book exists. New ink on that
  cel goes to a new file.
- A `book.json` from a newer version of the app opens nothing and says that an update is
  needed.
- If a save fails (a full disk, for example), the editor shows it and tries again at the next
  change. The book stays in memory.

We do not use `DocumentGroup`, because it opens a file browser before the user can draw. We
do not use SwiftData, because a book is one value that loads and saves as a whole.

## 9. Rendering and export

- Playback and export use one path: `PageRenderer` draws a whole page at a given pixel size.
  What you see is what you send.
- Playback renders ahead of the current page. The cache has a limit in bytes, not pages. One
  1024 × 768 page at 2x is about 12.6 MB, so a 720-page book cannot sit in memory.
- **GIF timing.** A GIF stores each delay in hundredths of a second. 12 beats per second is
  8.33 hundredths, which does not fit. `GIFTiming` rounds the running total, not each delay,
  so the errors do not add up. The exporter sets `kCGImagePropertyGIFUnclampedDelayTime`,
  because Apple documents the ordinary delay key as never less than 100 ms.
- An exported file goes in a temporary folder and is deleted after the share sheet closes.

## 10. Project setup (the first piece of work)

- Raise `SWIFT_VERSION` from 5.0 to 6 in all targets. Set `SWIFT_DEFAULT_ACTOR_ISOLATION` to
  `MainActor` in `drawdTests` too. Only the app target has it now.
- Add `.gitignore`, and stop tracking `xcuserdata`.
- Turn off multiple windows. The generated scene manifest has no known setting for this, so
  expect to add a partial Info.plist. Check the built Info.plist to confirm it.
- Copy thrum's system: `reqs.sh`, `CONVENTIONS.md`, `INDEX.md`, a drawd `CLAUDE.md`, and
  `BACKLOG.md`. Change `SRC_TREES` to `drawd`, the changed-source pattern to `^drawd/`, and
  the base branch to `main`, the only branch here. Replace thrum's word list in
  `CONVENTIONS.md` with section 2.
- `./reqs.sh --check` is the first build phase of `drawdTests`. The project has
  `ENABLE_USER_SCRIPT_SANDBOXING` on, which blocks a script that reads the repo, so it goes
  off for that one target.
- Create a shared scheme, a `Unit` test plan, and a `Full` test plan.

### Ledger areas

An area is added with its first source file, because `--check` fails on a path that matches
nothing.

| Area | ID | Scope |
|---|---|---|
| launch-and-composition | `APP` | App start, services, preferences |
| book-model | `BOK` | Books, pages, layers, limits, undo |
| drawing | `DRW` | Canvas, tools, input, onion skin |
| pages-and-playback | `PGE` | Strip, flipping, playback, rendering |
| shelf-and-storage | `SHF` | The shelf, saving, the file format |
| sharing | `SHR` | GIF and video |
| layout | `LAY` | Duo, folding, size classes |

## 11. Later, without breaking books

- **Fill:** a cel gets an optional second file, a color image that sits under its strokes.
  Old books simply do not have one.
- **iCloud:** drawing files never change once written, which suits sync.
- **Sound, more export types, custom brushes:** each is a separate design.

## 12. Order of work

Each step ends with something that runs.

1. Project setup and the ledger.
2. One page: canvas, tools, zoom, finger and Pencil input. **First, prove that the canvas
   stays alive and keeps its stroke through a fold**, because the editor layout depends on it.
3. The book model, the page strip, flipping, and undo.
4. Saving and the shelf.
5. Onion skin and playback. **This is the first real flip book.**
6. Layers.
7. Share.
8. A Duo pass on every screen and pose, then iPad.

Folding is checked in every step from 2 on. Step 8 is for polish, not for first contact.

## 13. Testing

- Every policy type has unit tests. These carry most of the weight.
- `BookStore` tests use a temporary folder. They include a save stopped between each pair of
  steps, a damaged drawing file, a newer format version, and draw, save, undo, save, reopen.
- `PageRenderer` tests check that a known stroke gives ink where it should, that layer order
  is right, and that dark mode changes nothing.
- Canvas coordinator tests: a flip asked for before a late stroke arrives, a stroke that is
  cancelled and never reports, and a drawing set by code. No page may gain, lose, or swap ink.
- UI tests: draw, flip, play, close, open again.
- A UI test cannot fold the Duo. Xcode has no command for it. The agent folds the simulator
  with its simulator tool and checks the result. A fold during a stroke needs a real Duo.
- Line feel, palm rejection, and Pencil lag need a real device. Each such check is under a
  minute, with at most five for one change.

## 14. Not yet proven

Each has a check early in the step that depends on it.

Proven on 2026-12-16 in the simulator: the canvas survives a fold between the two displays.

| Claim | If it is wrong |
|---|---|
| Stacked images and a live canvas stay aligned during a zoom | Zoom a shared parent view instead |
| `PKDrawing` renders off the main thread without trouble | Render on the main actor in small batches |
| 720 pages of strokes fit in memory | Load drawings near the current page only |
| The USB-C Pencil reports tilt on the Duo | Nothing depends on it |

## 15. Sources

- iOS 27.3 SDK headers: `PKCanvasView.h`, `PKDrawing.h`, `PKStroke.h`, `PKInkingTool.h`,
  `CGImageProperties.h`, and the SwiftUICore interface (`ReservedRegion`, iOS 27.1).
- Apple HIG, [Designing for iPhone Duo](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo).
  A copy is in thrum, at `docs/superpowers/specs/apple-iphone-duo/`.
- Apple, [Apple Pencil compatibility](https://support.apple.com/en-us/108937): USB-C only on
  iPhone Duo, from iOS 27.2.
- Press, not Apple: [MacRumors](https://www.macrumors.com/2026/10/23/iphone-duo-apple-pencil/)
  for both displays, and for no pressure, squeeze, or double-tap.
