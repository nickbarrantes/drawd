# Shelf and storage

The shelf of books, when a book saves, and what is on disk.

## Requirements

- **SHF-1** The shelf shows every book as its first page, newest edit first.
- **SHF-2** The first launch opens a new book. Later launches open the shelf.
- **SHF-3** A tap on + opens a new wide book. A long press on + gives the three shapes.
- **SHF-4** The name of a new book is its date and time.
- **SHF-5** A long press on a book gives rename, duplicate, and delete. Delete asks first.
- **SHF-6** A book saves 1 second after the last change, and at most 10 seconds after the first
  one.
- **SHF-7** A book saves when it closes and when the app leaves the screen.
- **SHF-8** A book with no drawing is deleted when it closes.
- **SHF-9** If a save stops at any point, the old book or the new book is whole on disk.
- **SHF-10** If a save fails, the editor says so. The next change tries again.
- **SHF-11** If the save fails when a book closes, the book stays open and the app asks what to
  do.
- **SHF-12** A drawing that does not open shows as empty, with a warning. Its file stays as
  long as the book.
- **SHF-13** A book from a newer version of the app does not open, and does not change.
- **SHF-14** Saves of a book run one after the other, and the book does not close while one runs.

## Non-goals

- iCloud sync.
- Books in the Files app.

## Open questions

None.
