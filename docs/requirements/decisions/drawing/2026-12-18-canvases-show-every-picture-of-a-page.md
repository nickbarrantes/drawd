---
date: 2026-12-18
affects: [DRW-11]
---
The editor shows other layers, onion skins, and playback with more `PKCanvasView`s, not with
rendered images. Images are only for thumbnails and export.

Seen in the iOS 27.3 simulator: a canvas showed the right ink when a stroke with a known ID came
back moved, partly erased, or in a new color. It changed between 20 pages of 200 strokes at 12
pages a second with no empty paper between them. Each change took 0.5 ms on the main thread.
The old color that DRW-11 works around shows only while the stroke is selected.

Rendered images were rejected because they need a cache with a size limit, rendering ahead of
playback, and a new render after each zoom. A canvas needs none of these, and stays sharp.
