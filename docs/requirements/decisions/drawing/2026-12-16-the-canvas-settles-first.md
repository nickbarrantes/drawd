---
date: 2026-12-16
affects: [DRW-1]
---
Before the canvas shows another drawing, it waits for the last stroke, for at most 0.25 seconds
after the tool lifts.

Apple's header says that the report of a stroke can come after the tool lifts, and that a
cancelled stroke has no report. The report does not name a stroke. A canvas that had already
changed page would read the new page and save it over the old one.

Remembering only which drawing was loaded was rejected because the canvas no longer holds the
old ink by then. Waiting with no limit was rejected because a cancelled stroke would block the
app. A flag that ignores the next report was rejected because a wrong flag drops a real stroke.
