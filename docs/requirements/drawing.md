# Drawing

The page as a canvas: strokes, tools, ink, and what a finger and a Pencil do on it.

## Requirements

- **DRW-1** A stroke belongs to the drawing it was made on, even when PencilKit reports it late.
- **DRW-2** Paper is white and ink keeps its color in dark mode.
- **DRW-3** Ink does not show past the edge of the page.
- **DRW-4** Two fingers move and zoom the page.
- **DRW-5** A double tap with two fingers fits the whole page in the view.
- **DRW-6** Fingers draw until the app sees a Pencil. After that, only the Pencil draws.
- **DRW-7** If the system setting "Only Draw with Apple Pencil" is on, fingers do not draw.
- **DRW-8** The "Draw with Finger" switch overrides DRW-6 and DRW-7.
- **DRW-9** The app keeps the stroke that shows it the first Pencil.
- **DRW-10** The eraser removes the ink it touches, not whole strokes.
- **DRW-11** If strokes are selected, a color tap changes their color and keeps them selected.
- **DRW-12** A Pencil double tap or squeeze follows the system setting for the eraser and for the
  last tool. It ignores every other setting.
- **DRW-13** A selection does not show a keyboard and does not move the page.
- **DRW-14** A new version of a drawing does not remove a stroke that was made after it.
- **DRW-15** The other layers show above and below the ink, at the same zoom and place.
- **DRW-16** A hidden layer takes no ink, and the editor says that it is hidden.
- **DRW-17** VoiceOver finds the page as one thing, with its number of strokes. A touch on it draws.
- **DRW-18** When fingers draw, a finger draws in every direction. No swipe flips the page.

## Non-goals

- Fill.
- Dark paper.

## Open questions

None.
