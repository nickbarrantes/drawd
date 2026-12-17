---
date: 2026-12-16
affects: [APP-1]
---
The app has one window. Several windows were rejected because two of them could edit the same
book, and the last save would win. Xcode's generated scene manifest turns several windows on,
so the app has its own Info.plist entry instead.
