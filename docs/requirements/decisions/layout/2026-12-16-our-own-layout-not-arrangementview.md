---
date: 2026-12-16
affects: [LAY-1, LAY-2, LAY-3]
---
drawd places the page and the controls with its own pure function, fed by the fold region.

Apple's `ArrangementView` is the rejected alternative most likely to be proposed again,
because Apple recommends it for two related views. Its split style shows only the primary view
when a closed iPhone Duo is in landscape, so the controls would disappear and LAY-1 would fail.
It also hides its frames, so a unit test cannot check them.

A separate view for each pose was rejected because SwiftUI then destroys the canvas, and a
stroke in progress with it.
