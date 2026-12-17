import PencilKit
import SwiftUI
import Testing
@testable import drawd

struct InputPolicyTests {
    @Test(arguments: [true, false], [true, false])
    func theSwitchWins(pencilSeen: Bool, systemPencilOnly: Bool) {
        for choice in [true, false] {
            #expect(InputPolicy.fingersDraw(userChoice: choice, pencilSeen: pencilSeen,
                                            systemPencilOnly: systemPencilOnly) == choice)
        }
    }

    @Test func fingersDrawUntilThereIsAPencil() {
        #expect(InputPolicy.fingersDraw(userChoice: nil, pencilSeen: false, systemPencilOnly: false))
        #expect(!InputPolicy.fingersDraw(userChoice: nil, pencilSeen: true, systemPencilOnly: false))
        #expect(!InputPolicy.fingersDraw(userChoice: nil, pencilSeen: false, systemPencilOnly: true))
        #expect(!InputPolicy.fingersDraw(userChoice: nil, pencilSeen: true, systemPencilOnly: true))
    }
}

struct ToolsViewModelTests {
    @Test func theAppRemembersTheToolThePencilAndTheSwitch() {
        let store = MemoryPreferenceStore()
        let tools = ToolsViewModel(store: store)
        tools.select(.marker)
        tools.select(InkWidth.thick)
        tools.select(InkColor.palette[3])
        tools.sawPencil()
        #expect(!tools.fingersDraw)
        #expect(!ToolsViewModel(store: store).fingersDraw)

        tools.fingersDraw = true
        let next = ToolsViewModel(store: store)
        #expect(next.settings == tools.settings)
        #expect(next.settings.tool == .marker)
        #expect(next.fingersDraw)
    }

    @Test func preferencesSurviveInUserDefaults() throws {
        let name = "drawdTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var saved = Preferences()
        saved.pencilSeen = true
        saved.fingerChoice = false
        saved.tools.select(.eraser)
        DefaultsPreferenceStore(defaults: defaults).preferences = saved
        #expect(DefaultsPreferenceStore(defaults: defaults).preferences == saved)
    }

    @Test func thePencilSwitchesToTheEraserAndBack() {
        let tools = ToolsViewModel(store: MemoryPreferenceStore())
        tools.select(.pencil)
        tools.perform(.eraser)
        #expect(tools.settings.tool == .eraser)
        tools.perform(.eraser)
        #expect(tools.settings.tool == .pencil)
        tools.perform(.previousTool)
        #expect(tools.settings.tool == .eraser)
        tools.perform(.nothing)
        #expect(tools.settings.tool == .eraser)
    }

    @Test func theSystemSettingForThePencilIsFollowed() {
        #expect(PencilToolSwitch(.switchEraser) == .eraser)
        #expect(PencilToolSwitch(.switchPrevious) == .previousTool)
        for action in [PencilPreferredAction.ignore, .showColorPalette, .showInkAttributes,
                       .showContextualPalette, .runSystemShortcut] {
            #expect(PencilToolSwitch(action) == .nothing)
        }
    }

    @Test(arguments: InkWidth.allCases)
    func everyWidthIsOneThatPencilKitAccepts(width: InkWidth) throws {
        var settings = ToolSettings(width: width)
        for (tool, type) in [(DrawingTool.pen, PKInkingTool.InkType.pen), (.pencil, .pencil), (.marker, .marker)] {
            settings.tool = tool
            let ink = try #require(settings.pencilKitTool as? PKInkingTool)
            #expect(type.validWidthRange.contains(ink.width), "\(tool) \(ink.width) in \(type.validWidthRange)")
        }
        settings.tool = .eraser
        let eraser = try #require(settings.pencilKitTool as? PKEraserTool)
        #expect(eraser.eraserType.validWidthRange.contains(eraser.width))
    }
}

struct StrokeRecoloringTests {
    @Test func onlyTheColorOfTheSelectedStrokesChanges() {
        var cut = PKStroke.line()
        cut.mask = UIBezierPath(rect: CGRect(x: 100, y: 100, width: 40, height: 40))
        cut.transform = CGAffineTransform(translationX: 5, y: 6)
        let drawing = PKDrawing(strokes: [.line(), cut, .line()])
        let ids = drawing.strokes.map(\.id)

        let (result, recolored) = StrokeRecoloring.recolor(drawing, strokes: [ids[1]], to: .red)
        #expect(result.strokes[0].id == ids[0])
        #expect(result.strokes[2].id == ids[2])
        #expect(result.strokes[1].id != ids[1], "the canvas would keep the old color")
        #expect(recolored == [result.strokes[1].id])
        #expect(result.strokes[0].ink.color == drawing.strokes[0].ink.color)
        #expect(result.strokes[2].ink.color == drawing.strokes[2].ink.color)

        let old = drawing.strokes[1]
        let new = result.strokes[1]
        #expect(InkColor(Color(new.ink.color).resolve(in: EnvironmentValues())).red > 0.9)
        #expect(new.ink.inkType == old.ink.inkType)
        #expect(new.transform == old.transform)
        #expect(new.mask?.bounds == old.mask?.bounds)
        #expect(new.randomSeed == old.randomSeed)
        #expect(new.path.count == old.path.count)
    }

    @Test func anUnknownStrokeChangesNothing() {
        let drawing = PKDrawing(strokes: [.line()])
        #expect(StrokeRecoloring.recolor(drawing, strokes: [UUID()], to: .red).drawing == drawing)
    }

    @Test func pickingAColorRecolorsTheSelection() {
        let model = EditorViewModel(services: AppServices(preferences: MemoryPreferenceStore()))
        _ = model.inkChanged(PKDrawing(strokes: [.line(), .line()]), at: model.address)
        let before = model.cel
        model.pick(InkColor.palette[2])
        #expect(model.cel.revision == before.revision, "nothing is selected")

        model.selectionChanged([before.drawing.strokes[0].id])
        model.pick(InkColor.palette[6])
        #expect(model.cel.revision != before.revision)
        #expect(model.cel.drawing.strokes[0].ink.color != before.drawing.strokes[0].ink.color)
        #expect(model.cel.drawing.strokes[1].ink.color == before.drawing.strokes[1].ink.color)
        #expect(model.selectedStrokes == [model.cel.drawing.strokes[0].id])
    }
}
