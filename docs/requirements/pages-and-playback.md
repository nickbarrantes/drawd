# Pages and playback

The strip of pages, flipping, the onion skin, and playback.

## Requirements

- **PGE-1** The strip shows every page in order. The page in the middle of the strip is the
  open page.
- **PGE-2** A drag along the strip opens each page that passes the middle.
- **PGE-3** A tap on a page in the strip opens it.
- **PGE-4** Next opens the page after the open one.
- **PGE-5** If the last page is open, Next adds an empty page, even after an empty page.
- **PGE-7** Next is dimmed only when the last page of a full book is open.
- **PGE-8** When only the Pencil draws, a swipe with one finger goes to the next page or the
  page before.
- **PGE-9** A swipe does nothing while the Pencil is on the page, and for half a second after.
- **PGE-10** A long press on a page gives duplicate, insert, hold, and delete.
- **PGE-11** A long press and a drag moves a page to a new place.
- **PGE-12** The strip shows the hold of a page when it is more than 1 beat.
- **PGE-13** The onion skin shows the page before in red and the page after in blue, both
  faint.
- **PGE-14** The onion skin is on in a new install. The app remembers a change.
- **PGE-15** The onion skin does not show during playback, or while a background layer is open.
- **PGE-16** The onion skin does not join the last page to the first.
- **PGE-17** Playback starts at the open page and loops.
- **PGE-18** When playback stops, the page where it began shows.
- **PGE-19** A touch on the page stops playback.
- **PGE-20** If the screen is late, playback skips pages and keeps its speed.
- **PGE-21** Play works while the strip still moves after a drag.
- **PGE-22** The strip moves only along its pages, also after a fold or a rotation.
- **PGE-23** Next shows a plus when it adds a page, and an arrow when it goes to one.

## Non-goals

- A button for the page before.
- Settings for the onion skin.

## Open questions

None.

## Retired

- **PGE-6** Next did nothing on an empty last page.
