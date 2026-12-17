---
date: 2026-12-16
affects: [DRW-1]
---
Pencil samples go straight to PencilKit. A view model hears about a stroke when it is finished.
This is the one exception to strict MVVM.

Sending every sample through an observable view model was rejected because it can redraw SwiftUI
at up to 120 times a second and drop frames. The exception covers the canvas view and its
coordinator only. They hold no policy and save nothing.
