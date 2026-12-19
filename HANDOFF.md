# drawd: session handoff (2026-12-18)

## Status

**The MVP is built** and merged to `main`: pages, the strip, onion skin, playback, holds, layers, the
shelf, saving, and sharing as a GIF or a video.

- Rules for this repo: `CLAUDE.md`. What the app does: `docs/requirements/`. What is left:
  `BACKLOG.md`.
- Design: `docs/superpowers/specs/2026-12-16-flip-book-mvp-design.md`. The decisions in the ledger
  replace it where they differ.

## Checked

- The `Full` test plan passes on the iPhone Duo simulator (iOS 27.3). The UI tests also pass on a
  regular iPhone and an 11-inch iPad.
- Seen on the Duo simulator: closed, half open, and open, in both rotations, light and dark. Nothing
  is on the fold.
- A book with 720 pages and 60 strokes on each page saves and opens in about 0.3 seconds, and plays
  at full speed.
- The five "Drawing" checks in `docs/device-checklist.md` passed on the owner's real Duo
  (2026-12-17).

## Not checked

- The five "Flip book" checks in `docs/device-checklist.md`. They need the real Duo. The time that
  tells a resting palm from a swipe (`InputPolicy.palmTime`) is a guess.
- The Pencil double tap and squeeze. They need an iPad with a Pencil that has them.
- The memory for a very long video on a real device. In the simulator, 720 pages use about 770 MB
  while the video is made. The number does not grow with the pages.

## Learned on screen, not from unit tests

- A swipe recognizer takes a sideways line from a finger that draws, even when the swipe does
  nothing. So it is off while fingers draw.
- A scroll view that changes its axis keeps the bounce of its first axis. So a fold makes a new
  strip.
- PencilKit merges two versions of one drawing. So a canvas always gets a new `PKDrawing`.
- A `PKCanvasView` takes touches even when user interaction is off.
- PencilKit puts the accessibility element of a stroke in the wrong place when the page is zoomed.
- A context menu and a drag on one list row do not work together. The drag ends on "Delete".
- "Save Video" closes the share sheet first, and copies the file later.
- A lasso selection opens the system keyboard. `InkCanvasView.inputView` stops that.
- PencilKit keeps a list, `com.apple.PencilKit.replicas`, in the app's defaults. It can get large,
  and PencilKit makes it small again.
- iOS writes a setting to disk some seconds late. A new install right after a change can lose it.

## From the user

- The app is for the user, or a hobbyist. A simple tool that gets out of the way.
- The MVP must feel like a flip book more than anything.
- Strokes stay live PencilKit strokes. Fill is out of the first draft.
- No approval of plans for the MVP. Commits, merges to `main`, and pushes are allowed.
- "Coming along nicely" after the first try of the MVP on the device (2026-12-18). Three points came
  back, and all are done: add a page after an empty one, show what is on each layer, and no sideways
  movement of the strip.

**Known here:** this Mac has no git name or email. Use the identity of the earlier commits for
each commit, or ask the user to set it.
