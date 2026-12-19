---
date: 2026-12-18
affects: [SHR-8]
---
A shared file stays in the temporary folder until the app starts again.

The design deleted it when the share sheet closed. Seen in the iOS 27.3 simulator: "Save Video"
closes the sheet first, then asks to add to Photos. The file was gone before the answer, and
nothing was saved. There was no error.
