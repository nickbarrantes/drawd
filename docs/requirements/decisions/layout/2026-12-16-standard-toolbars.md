---
date: 2026-12-16
affects: [LAY-5]
---
The tools are in standard SwiftUI toolbars. On the iPhone Duo the system moves them to the side
and puts the ones that do not fit in an overflow menu.

PencilKit's own tool picker was rejected because it floats over the page and covers the controls.
A bar of our own was rejected because Apple asks apps not to override the default placement on
iPhone Duo (HIG, "Designing for iPhone Duo").
