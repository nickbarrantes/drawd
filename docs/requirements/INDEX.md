# Requirements index

`docs/requirements/` is a ledger of the as-built behavior of drawd. It has two halves:
**requirements** (what the app does) and **decisions** (why it does that).

The ledger is current truth. `docs/superpowers/` holds point-in-time specs and plans, and is
not maintained.

For the rules you must follow when you edit a ledger file, read
[CONVENTIONS.md](CONVENTIONS.md).

## Areas

| Area | ID | Scope |
|---|---|---|
| [launch-and-composition](launch-and-composition.md) | `APP` | App start, the Info.plist, how the app hands out its services, and preferences. |
| [drawing](drawing.md) | `DRW` | The page as a canvas, strokes, tools, ink, and finger and Pencil input. |
| [layout](layout.md) | `LAY` | Where the parts of the editor go on each device, the fold of the iPhone Duo, and what a fold or a rotation keeps. |
| [book-model](book-model.md) | `BOK` | Books, pages, holds, layers, limits, and undo. |
| [pages-and-playback](pages-and-playback.md) | `PGE` | The strip, flipping, onion skin, playback, and pictures of pages. |
| [shelf-and-storage](shelf-and-storage.md) | `SHF` | The shelf, saving, and the files of a book. |
| [sharing](sharing.md) | `SHR` | GIF and video. |

## Owned paths

`reqs.sh` parses the block below. Keep the `slug (ID)` shape and the indentation exact. In a
glob, `**` crosses directory boundaries, a lone `*` does not, and `{a,b}.swift` expands.

If two areas match a changed file, read both. Overlap is intentional. Gaps are not.

```
launch-and-composition (APP)
  drawd/drawdApp.swift
  drawd/Views/RootView.swift
  drawd/Services/{AppServices,PreferenceStore,BackgroundTime}.swift
  drawd/Info.plist
  drawd/Assets.xcassets/**
book-model (BOK)
  drawd/Models/{Book,Cel}.swift
  drawd/Policy/{BookEditing,UndoHistory}.swift
  drawd/ViewModels/EditorViewModel.swift
  drawd/Views/Editor/{LayersPopover,PagePicture}.swift
drawing (DRW)
  drawd/Models/{Cel,PageShape,DrawingTool}.swift
  drawd/Policy/{CanvasSettling,InputPolicy,PencilToolSwitch,StrokeRecoloring,PageStack}.swift
  drawd/ViewModels/{EditorViewModel,ToolsViewModel}.swift
  drawd/Views/Editor/{FlipCanvas,CanvasCoordinator,InkCanvasView,PageCanvasView,PencilSensor}.swift
  drawd/Views/Editor/{EditorView,EditorToolbar,InkPopover,PencilKitTools}.swift
pages-and-playback (PGE)
  drawd/Policy/{PageFlipping,PageStack,PlaybackClock,InputPolicy,StripPosition}.swift
  drawd/Services/{PageRenderer,PlaybackTicker}.swift
  drawd/ViewModels/PlaybackViewModel.swift
  drawd/Views/Editor/{PageStrip,PageControls,PagePicture}.swift
shelf-and-storage (SHF)
  drawd/Policy/SaveTiming.swift
  drawd/Services/BookStore.swift
  drawd/ViewModels/{ShelfViewModel,EditorViewModel}.swift
  drawd/Views/Shelf/**
sharing (SHR)
  drawd/Policy/ExportTiming.swift
  drawd/Services/BookExporter.swift
  drawd/ViewModels/ShareViewModel.swift
  drawd/Views/Editor/ShareSheet.swift
layout (LAY)
  drawd/Policy/{EditorLayout,CanvasViewport}.swift
  drawd/Views/Editor/{EditorView,EditorArrangement,EditorToolbar,FlipCanvas,PageCanvasView,PageControls}.swift
```
