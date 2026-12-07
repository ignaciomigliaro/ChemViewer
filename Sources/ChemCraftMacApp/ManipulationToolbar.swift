import AppKit
import ChemCraftCore
import SwiftUI

struct DragScopeButtons: View {
    @EnvironmentObject private var workspace: WorkspaceStore

    var body: some View {
        HStack(spacing: 3) {
            ForEach(DragScope.allCases, id: \.self) { scope in
                Button { workspace.chooseDirectDragScope(scope) } label: {
                    Label(scope.rawValue, systemImage: icon(for: scope)).padding(.horizontal, 4).frame(height: 21)
                        .background(workspace.isDraggingEnabled && workspace.dragScope == scope ? Color.accentColor.opacity(0.22) : Color.clear)
                }
                .buttonStyle(ClassicButtonStyle())
                .accessibilityIdentifier("drag-scope-" + scope.rawValue.lowercased())
                .accessibilityLabel("Drag \(scope.rawValue.lowercased())")
                .help(help(for: scope))
            }
        }
    }

    private func icon(for scope: DragScope) -> String {
        switch scope {
        case .atom: return "circle.fill"
        case .fragment: return "point.3.connected.trianglepath.dotted"
        case .molecule: return "atom"
        }
    }

    private func help(for scope: DragScope) -> String {
        switch scope {
        case .atom: return "Drag Atom · Move the grabbed atom"
        case .fragment: return "Drag Fragment · Swing a branch around its attachment bond"
        case .molecule: return "Drag Molecule · Move the connected component"
        }
    }
}

struct ManipulationToolbar: View {
    @EnvironmentObject private var workspace: WorkspaceStore
    private let axes: [(String, Vector3)] = [("X", Vector3(1, 0, 0)), ("Y", Vector3(0, 1, 0)), ("Z", Vector3(0, 0, 1))]
    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Text(workspace.dragScope.rawValue).font(.caption.weight(.semibold)).frame(minWidth: 65, alignment: .leading)
                    Toggle("Add new bonds", isOn: $workspace.addBondsAfterDragging).toggleStyle(.checkbox)
                        .help("Add newly close contacts after releasing a coordinate drag")
                    Picker("Drag axis", selection: $workspace.dragAxis) { ForEach(DragAxis.allCases, id: \.self) { Text($0.rawValue).tag($0) } }.frame(width: 165)
                    Picker("Pivot", selection: $workspace.rotationPivot) { ForEach(RotationPivot.allCases, id: \.self) { Text($0.rawValue).tag($0) } }.frame(width: 230)
                    if workspace.rotationPivot == .metal { CoordinatingMetalPicker() }
                    Spacer()
                    Text("\(workspace.selectedAtomIndices.count) atoms selected").font(.caption).foregroundStyle(.secondary)
            }
            if workspace.isDraggingEnabled {
                HStack(spacing: 7) {
                    Text(workspace.dragScope == .fragment ? "Rotate motif" : "Rotate").font(.caption)
                    TextField("Degrees", value: $workspace.rotationStep, format: .number).frame(width: 43).textFieldStyle(.roundedBorder)
                    Text("°").font(.caption)
                    ForEach(axes, id: \.0) { name, axis in
                        MotifRotationButton(title: "\(name)−", id: "motif-rotate-" + name + "-minus") { workspace.rotateManipulation(axis: axis, sign: -1) }.frame(width: 35, height: 24)
                        MotifRotationButton(title: "\(name)+", id: "motif-rotate-" + name + "-plus") { workspace.rotateManipulation(axis: axis, sign: 1) }.frame(width: 35, height: 24)
                    }
                    Spacer(minLength: 8)
                    Text("Move").font(.caption)
                    TextField("Angstrom", value: $workspace.translationStep, format: .number).frame(width: 43).textFieldStyle(.roundedBorder)
                    Text("Å").font(.caption)
                    ForEach(axes, id: \.0) { name, axis in
                        Button("\(name)−") { workspace.translateManipulation(axis: axis, sign: -1) }
                        Button("\(name)+") { workspace.translateManipulation(axis: axis, sign: 1) }
                    }
                }.controlSize(.small)
                HStack(spacing: 6) {
                    if workspace.dragScope == .fragment {
                        Button("Twist −") { workspace.adjustSelectedAttachment(.twist(-workspace.rotationStep)) }.help("Rotate about the attachment bond; 4 while holding an atom")
                        Button("Twist +") { workspace.adjustSelectedAttachment(.twist(workspace.rotationStep)) }.help("Rotate about the attachment bond; 6 while holding an atom")
                        Button("Bond −") { workspace.adjustSelectedAttachment(.bondLength(-workspace.translationStep)) }.help("Shorten the attachment bond; 7 while holding an atom")
                        Button("Bond +") { workspace.adjustSelectedAttachment(.bondLength(workspace.translationStep)) }.help("Lengthen the attachment bond; 9 while holding an atom")
                    }
                    Text(dragHelp).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    Spacer(minLength: 0)
                }.controlSize(.small)
            }
        }.padding(.horizontal, 8).padding(.vertical, 4).background(Color(nsColor: .windowBackgroundColor))
    }
    private var dragHelp: String {
        switch workspace.dragScope {
        case .atom: return "Hold atom and press 2/8 for depth. Control-right-drag uses the chosen axis."
        case .fragment: return "Hold an atom and use 2/8 for depth, 4/6 to twist or 7/9 for bond length."
        case .molecule: return "Hold an atom and use 2/8 for depth or 1/3, 4/6, 7/9 to rotate the molecule."
        }
    }
}

struct CoordinatingMetalPicker: View {
    @EnvironmentObject var workspace: WorkspaceStore
    var body: some View {
        let metals = workspace.selectedCoordinatingMetals
        Picker("Metal", selection: Binding(get: {
            workspace.rotationMetalIndex.flatMap { metals.contains($0) ? $0 : nil } ?? metals.first ?? -1
        }, set: { workspace.rotationMetalIndex = $0 })) {
            if metals.isEmpty { Text("No metal").tag(-1) }
            ForEach(metals, id: \.self) { index in
                Text("\(workspace.currentFrame?.atoms[index].element ?? "Metal") \(index + 1)").tag(index)
            }
        }.frame(width: 120).disabled(metals.isEmpty)
    }
}

private struct MotifRotationButton: NSViewRepresentable {
    let title: String
    let id: String
    let action: () -> Void
    @Environment(\.isEnabled) private var enabled
    func makeCoordinator() -> Coordinator { Coordinator(action) }
    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(title: title, target: context.coordinator, action: #selector(Coordinator.click))
        button.bezelStyle = .rounded; button.controlSize = .small
        button.identifier = NSUserInterfaceItemIdentifier(id)
        return button
    }
    func updateNSView(_ button: NSButton, context: Context) {
        context.coordinator.action = action; button.title = title; button.isEnabled = enabled
        button.setAccessibilityLabel("Rotate motif " + title)
    }
    final class Coordinator: NSObject {
        var action: () -> Void
        init(_ action: @escaping () -> Void) { self.action = action }
        @objc func click() { action() }
    }
}
