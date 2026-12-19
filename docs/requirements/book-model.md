# Book model

What a book is: its pages, its layers, its limits, and undo.

## Requirements

- **BOK-1** A book always has at least 1 page. It has at most 720.
- **BOK-2** A book always has at least 1 drawing layer. It has at most 5 layers of both kinds.
- **BOK-3** A drawing layer has a different drawing on every page. A background layer has one
  drawing that shows on every page.
- **BOK-4** The hold of a page is 1 to 12 beats.
- **BOK-5** A book plays at 6, 12, or 24 beats for each second. 12 is the default.
- **BOK-6** The shape of a book is wide, square, or tall. It does not change.
- **BOK-7** Undo and redo cover strokes, pages, layers, holds, and speed.
- **BOK-8** Undo keeps 100 steps. It ends when the book closes.
- **BOK-9** Undo and redo show the page and the layer of the change.
- **BOK-10** Several colors in a row on the same selection are one undo step.
- **BOK-11** After a page is deleted, the next page shows. If it was the last page, the one
  before it shows.
- **BOK-12** A copy of a page has the same drawings and the same hold. It goes after the first
  one.
- **BOK-13** A new drawing layer goes above the open layer. A new background layer goes to the
  bottom.
- **BOK-14** Delete asks first when a layer has a drawing.
- **BOK-15** A page or layer change waits until the last stroke is in the book.
- **BOK-16** In the list of layers, a long press and a drag move a layer, and a swipe shows "Rename"
  and "Delete". A long press opens no menu.
- **BOK-17** In the list of layers, each layer shows its own drawing on the open page. The picture of a
  hidden layer is faint.

## Non-goals

- Layer groups, opacity, and blend modes.
- A change of shape after a book is made.

## Open questions

None.
