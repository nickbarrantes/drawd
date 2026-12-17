---
date: 2026-12-16
affects: [DRW-11]
---
A recolored stroke gets a new ID, and the selection moves to the new ID.

Seen in the iOS 27.3 simulator: `PKCanvasView` kept the old color on screen when a stroke with a
known ID came back with a new ink, although its `drawing` had the new color. Apple does not
document this. A unit test that reads the drawing does not find it, so check a recolor on screen.

Clearing the canvas before each recolor was rejected because an empty canvas could be read and
saved as the drawing.
