---
date: 2026-12-18
affects: [PGE-22]
---
When the strip changes between a row and a column, the app makes a new strip.

Seen in the iOS 27.3 simulator: a scroll view that changes its axis keeps the bounce of the axis it
was made with. After the iPhone Duo opened, the column of pages moved sideways under a finger, and
did not bounce at its own ends. The strip has no state worth keeping. It goes to the open page again.
