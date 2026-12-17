# Layout

Where the parts of the editor go, and what stays the same when the iPhone Duo folds or the
device turns.

## Requirements

- **LAY-1** The page and the controls both show in every pose.
- **LAY-2** Neither the page nor the controls touch the fold of a half-open iPhone Duo.
- **LAY-3** A fold or a rotation does not rebuild the page or remove a stroke from it.
- **LAY-4** A fold or a rotation keeps the zoom relative to a page that fits, and keeps the same
  page point in the middle.
- **LAY-5** If the tools do not all fit, the pen, the eraser, and the ink stay visible longest.

## Non-goals

- A different set of controls for each pose.

## Open questions

- A unit test shows LAY-3 for a change of size and for a rotation. The move between the two
  displays of an iPhone Duo is not checked yet. Check it before story 1 ships.
