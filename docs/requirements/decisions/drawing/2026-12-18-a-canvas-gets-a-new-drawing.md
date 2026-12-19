---
date: 2026-12-18
affects: [DRW-1, BOK-7]
---
A canvas never gets a `PKDrawing` that a canvas made. It gets a new one with the same strokes.

Seen in the iOS 27.3 simulator: a canvas made a drawing with one stroke. Then it got back the
empty drawing from before that stroke. It showed 0 strokes. After the next touch it reported 2. So
PencilKit joins two versions of one drawing, and the old stroke came back on the wrong page. The
same thing would bring back a stroke after an undo. Apple does not document this.

No unit test can show it, because it needs a real touch. `FlipBookTests` does.
