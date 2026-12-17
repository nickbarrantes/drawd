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

These areas join the table and the block below with their first source file, because `--check`
fails on a glob that matches no file: `BOK` book-model, `PGE`
pages-and-playback, `SHF` shelf-and-storage, `SHR` sharing.

## Owned paths

`reqs.sh` parses the block below. Keep the `slug (ID)` shape and the indentation exact. In a
glob, `**` crosses directory boundaries, a lone `*` does not, and `{a,b}.swift` expands.

If two areas match a changed file, read both. Overlap is intentional. Gaps are not.

```
launch-and-composition (APP)
  drawd/drawdApp.swift
  drawd/Services/{AppServices,PreferenceStore}.swift
  drawd/Info.plist
  drawd/Assets.xcassets/**
drawing (DRW)
  drawd/Models/{Cel,PageShape,DrawingTool}.swift
  drawd/Policy/{CanvasSettling,InputPolicy,PencilToolSwitch,StrokeRecoloring}.swift
  drawd/ViewModels/{EditorViewModel,ToolsViewModel}.swift
  drawd/Views/Editor/{FlipCanvas,CanvasCoordinator,InkCanvasView,PageCanvasView,PencilSensor}.swift
  drawd/Views/Editor/{EditorView,EditorToolbar,InkPopover,PencilKitTools}.swift
layout (LAY)
  drawd/Policy/{EditorLayout,CanvasViewport}.swift
  drawd/Views/Editor/{EditorView,EditorArrangement,EditorToolbar,FlipCanvas,PageCanvasView}.swift
```
