import AppKit
import ChemCraftCore

@MainActor enum GeometryDragSmokeTest {
    static func run(workspace: WorkspaceStore) async {
        do {
            func require(_ condition: Bool, _ message: String) throws {
                if !condition { throw ParseError.malformed(message) }
            }
            func settle() async throws { try await Task.sleep(nanoseconds: 200_000_000) }
            guard let flag = CommandLine.arguments.firstIndex(of: "--internal-coordinate-fixture"),
                  CommandLine.arguments.indices.contains(flag + 1) else { throw ParseError.noGeometry }
            let url = URL(fileURLWithPath: CommandLine.arguments[flag + 1])
            let bytes = try Data(contentsOf: url)
            let source = try JSONSerialization.jsonObject(with: bytes) as! [String: Any]
            let expected = (source["oracles"] as! [String: [[Double]]])["angle60"]!
            workspace.open(url)
            for _ in 0..<50 where workspace.isLoading { try await settle() }
            workspace.addBondsAfterDragging = false
            workspace.chooseDragScope(.fragment)
            workspace.rotationStep = 90; workspace.translationStep = 0.25
            try await settle()
            guard let view = AnimationExporter.viewport(), let window = view.window,
                  let original = workspace.currentFrame else { throw ParseError.noGeometry }
            NotificationCenter.default.post(name: .init("ChemViewerViewportAction"), object: "front")
            try await settle()
            let camera = view.viewingRotation
            func event(_ type: NSEvent.EventType, _ point: CGPoint) -> NSEvent {
                NSEvent.mouseEvent(with: type, location: view.convert(point, to: nil), modifierFlags: [],
                    timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
            }
            func key(_ character: String, code: UInt16, keypad: Bool = false) {
                window.sendEvent(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: keypad ? .numericPad : [],
                    timestamp: 0, windowNumber: window.windowNumber, context: nil, characters: character,
                    charactersIgnoringModifiers: character, isARepeat: false, keyCode: code)!)
            }
            let p = view.projectedAtomPoint(2)!
            let pointsPerAngstrom = view.projectedAtomPoint(0)!.x - view.projectedAtomPoint(1)!.x
            let swing = CGPoint(x: p.x + pointsPerAngstrom, y: p.y + (sqrt(3.0) - 2) * pointsPerAngstrom)
            view.mouseDown(with: event(.leftMouseDown, p))
            view.mouseDragged(with: event(.leftMouseDragged, swing))
            try require(workspace.currentFrame == original, "Preview committed before release")
            let preview = view.projectedAtomPoint(2)!
            try require(hypot(preview.x - swing.x, preview.y - swing.y) < 0.05,
                        "Attachment preview \(preview) missed sphere target \(swing), selection \(workspace.selectedAtomIndices)")
            view.mouseUp(with: event(.leftMouseUp, swing))
            try await settle()
            let moved = workspace.currentFrame!
            for (i, atom) in moved.atoms.enumerated() {
                let reference = Vector3(Float(expected[i][0]), Float(expected[i][1]), Float(expected[i][2]))
                try require((atom.position - reference).length < 2e-5, "Swing Cartesian mismatch at atom \(i + 1)")
            }
            try require(moved.bonds == original.bonds && view.viewingRotation == camera, "Swing changed bonds or camera")
            try require(Set(workspace.selectedAtomIndices) == [2, 3, 4], "Swing highlighted the wrong group")
            workspace.undoGeometry(); try await settle()
            try require(workspace.currentFrame == original && !workspace.canUndoGeometry, "Swing did not undo in one step")

            view.mouseDown(with: event(.leftMouseDown, p))
            key("6", code: 88, keypad: true)
            key("9", code: 25)
            view.mouseUp(with: event(.leftMouseUp, p))
            let adjusted = workspace.currentFrame!
            try require((adjusted.atoms[2].position - Vector3(0, 2.25, 0)).length < 2e-5, "Length step failed")
            try require((adjusted.atoms[3].position - Vector3(0, 3.25, -1)).length < 2e-5, "Torsion step Cartesian mismatch")
            try require((adjusted.atoms[4].position - Vector3(1, 3.25, 0)).length < 2e-5, "Torsion/bond steps distorted the rigid group")
            workspace.undoGeometry(); try await settle()
            try require(workspace.currentFrame == original && !workspace.canUndoGeometry, "Held keys were not one Undo")

            view.mouseDown(with: event(.leftMouseDown, p))
            key("8", code: 28)
            view.mouseUp(with: event(.leftMouseUp, p))
            let expectedDepth = Vector3(0, 2, 0.25) * (2 / sqrt(4.0625))
            try require((workspace.currentFrame!.atoms[2].position - expectedDepth).length < 2e-5, "Depth step failed to preserve attachment length")
            workspace.undoGeometry(); try await settle()

            for (scope, moving) in [(DragScope.atom, Set([2])), (.molecule, Set(0...6))] {
                workspace.chooseDragScope(scope); try await settle()
                let start = view.projectedAtomPoint(2)!
                let destination = CGPoint(x: start.x + pointsPerAngstrom * 0.25, y: start.y)
                view.mouseDown(with: event(.leftMouseDown, start))
                view.mouseDragged(with: event(.leftMouseDragged, destination))
                view.mouseUp(with: event(.leftMouseUp, destination))
                for (i, atom) in workspace.currentFrame!.atoms.enumerated() {
                    let expected = original.atoms[i].position + (moving.contains(i) ? Vector3(0.25, 0, 0) : .zero)
                    try require((atom.position - expected).length < 2e-5, "\(scope.rawValue) scope moved the wrong atom")
                }
                workspace.undoGeometry(); try await settle()
            }
            workspace.isDraggingEnabled = false; try await settle()
            let start = view.projectedAtomPoint(2)!, destination = CGPoint(x: start.x + 30, y: start.y)
            view.mouseDown(with: event(.leftMouseDown, start))
            view.mouseDragged(with: event(.leftMouseDragged, destination))
            view.mouseUp(with: event(.leftMouseUp, destination))
            try require(workspace.currentFrame == original && !workspace.canUndoGeometry && view.viewingRotation == camera, "Disabled drag changed geometry or camera")
            print("GEOMETRY_DRAG_PASS: sphere preview, Cartesian oracles, fixed branch, connected-component scope, held keypad and number-row commands, camera, and one-step Undo.")
            exit(0)
        } catch { fputs("GEOMETRY_DRAG_FAIL: \(error)\n", stderr); exit(1) }
    }
}
