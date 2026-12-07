import AppKit
import ChemCraftCore
import Combine
import Foundation

enum AtomPlacementMode: String, CaseIterable {
    case replace = "Replace element"
    case bond = "Add bonded atom"
}

@MainActor
final class WorkspaceStore: ObservableObject {
    let documentIdentity = UUID()
    weak var documents: DocumentTabs?
    var drawingViewportState: (Int, MolecularViewportState)?
    var viewportState: MolecularViewportState?
    private var viewportURL: URL?
    private(set) var viewportEpoch = 0
    private var savedGeometryRevision = 0
    private var suspendedVibration: Bool?
    private var suspendedTrajectory = false
    var hasUnsavedDocumentChanges: Bool { (document != nil && geometryRevision != savedGeometryRevision && !(currentFrame?.atoms.isEmpty ?? true)) || drawing.hasUnsavedChanges }
    func startNewDocument() {
        if let documents { documents.newMolecule() }
        else { newMolecule(); presentFragmentLibrary() }
    }
    func suspendFileTasks() {
        finishAtomDrag(); suspendedVibration = isVibrating; suspendedTrajectory = isPlayingTrajectory
        isVibrating = false; stopTrajectoryPlayback(); drawing.cancel()
    }
    func resumeFileTasks() {
        if let suspendedVibration { isVibrating = suspendedVibration; self.suspendedVibration = nil }
        if suspendedTrajectory { suspendedTrajectory = false; toggleTrajectoryPlayback() }
        if activeTab == "Draw" { drawing.resumeAutomaticPreview() }
    }
    func cancelDocumentLoad() { loadGeneration += 1; isLoading = false }
    func disposeClosedDocument() {
        viewportEpoch += 1; cancelDocumentLoad(); drawing.disposeClosedDrawing()
        document = nil; sourceText = ""; calculationFacts = []; modesByFrame = [:]
        geometryUndoStacks = [:]; geometryRedoStacks = [:]; groupsByFrame = [:]
        pinnedMeasurements = [:]; editedFrames = []; selectedAtomIndices = []; viewportState = nil; drawingViewportState = nil
    }

    @Published var isBuilderVisible = false
    @Published var isFragmentLibraryPresented = false
    @Published var isPeriodicTablePresented = false
    @Published var atomPlacementMode: AtomPlacementMode = .bond {
        didSet { refreshAtomPlacementHint() }
    }
    func presentPeriodicTable() { isPeriodicTablePresented = true }
    func presentAtomPicker() {
        if activeTab == "Draw" { drawing.showElements = true } else { presentPeriodicTable() }
    }
    func openFromMenu() {
        if activeTab == "Draw" { drawing.openDrawing() } else { isImporterPresented = true }
    }
    func saveFromMenu() {
        if activeTab == "Draw" { drawing.saveDrawing() } else { saveBuildingProject() }
    }
    func armAtom(_ text: String) {
        guard let symbol = BuildingProject.validatedElement(text) else { return }
        if document == nil { newMolecule() }
        isDraggingEnabled = false; stopTrajectoryPlayback(); isVibrating = false
        selectedModeIndex = nil; pendingAttachment = nil; pendingElement = symbol
        activeTab = "Image"; refreshAtomPlacementHint()
    }
    func refreshAtomPlacementHint() {
        guard let symbol = pendingElement else { return }
        let action = "add a bonded atom; H and metal-to-metal clicks replace in place"
        buildingHint = "\(symbol): click an atom to \(action), or empty space to place. Right-click finishes."
    }
    func presentFragmentLibrary() {
        if document == nil { newMolecule() }
        isFragmentLibraryPresented = true
    }
    func armFragment(_ item: LibraryFragment) {
        if document == nil { newMolecule() }
        isDraggingEnabled = false; stopTrajectoryPlayback(); isVibrating = false
        pendingElement = nil; pendingAttachment = item.geometry
        pendingAttachmentLeaving = item.geometry.firstIndex(where: { $0.element == "X" }) ?? item.geometry.firstIndex(where: { $0.element == "H" }) ?? -1
        activeTab = "Image"
        buildingHint = "Place \(item.name): click empty space, or click an atom to attach. Right-click finishes."
    }
    @discardableResult func placeBuilderItem(inEmptySpace location: Vector3) -> Bool {
        let atoms: [Atom]
        if let fragment = pendingAttachment { atoms = fragment }
        else if let element = pendingElement { atoms = [Atom(id: 0, element: element, position: .zero)] }
        else { return false }
        do { applyBuildingProject(try buildingProject().placing(atoms, at: location)) }
        catch { errorMessage = error.localizedDescription }
        return true
    }
    @Published var pendingAttachment: [Atom]?
    var pendingAttachmentLeaving = 0
    @Published var pendingElement: String?
    @Published var buildingHint = ""
    func placeBuilderItem(at index: Int) -> Bool {
        guard pendingAttachment != nil || pendingElement != nil else { return false }
        do {
            let project = try buildingProject()
            guard project.atoms.indices.contains(index) else { throw ParseError.malformed("Select a valid atom.") }
            if let element = pendingElement {
                if project.atoms[index].element == "H" || (ElementTable.isMetal(project.atoms[index].element) && ElementTable.isMetal(element)) {
                    let next = try project.replacingElement(at: index, with: element)
                    if next.atoms != project.atoms { replaceCurrentAtoms(next.atoms, preservingConnectivity: true) }
                } else {
                    applyBuildingProject(try project.attachingAtom(element, hostAtom: index), remapMeasurements: true)
                }
            } else if let fragment = pendingAttachment {
                guard fragment.indices.contains(pendingAttachmentLeaving) else {
                    buildingHint = "This fragment has no H/X attachment site. Click empty space to place it."; return true
                }
                applyBuildingProject(try project.attachingAtAtom(fragment, hostAtom: index, fragmentLeaving: pendingAttachmentLeaving), remapMeasurements: true)
            }
            if pendingElement != nil { refreshAtomPlacementHint() }
            else { buildingHint = "Attached. Click another site to add again; right-click to finish." }
        } catch { errorMessage = error.localizedDescription }
        return true
    }
    @Published var showExplorer = true
    @Published var showHydrogens = true
    @Published var atomCaption: AtomCaption = .none
    @Published var vibrationSpeed: Float = 0.48 {
        didSet { vibrationPlayback.setSpeed(Double(vibrationSpeed), at: ProcessInfo.processInfo.systemUptime) }
    }
    @Published var charge = 0
    @Published var multiplicity = 1
    @Published var calculationFacts: [CalculationFact] = []
    @Published var modesByFrame: [Int: [VibrationalMode]] = [:]
    private var groupsByFrame: [Int: [[Int]]] = [:]
    private var storedBondAxis: (Int, Int)?
    private struct Snapshot {
        let frame: MoleculeFrame
        let groups: [[Int]]
        let selection: [Int]
        let charge: Int
        let multiplicity: Int
        let edited: Bool
        let measurements: [[Int]]
    }
    private var geometryRedoStacks: [Int: [Snapshot]] = [:]
    @Published var isDraggingEnabled = false {
        didSet {
            if isDraggingEnabled { pendingAttachment = nil; pendingElement = nil; buildingHint = ""; stopTrajectoryPlayback(); selectedModeIndex = nil; isVibrating = false }
            else { finishAtomDrag() }
        }
    }
    @Published var addBondsAfterDragging = true
    @Published var dragScope: DragScope = .atom
    @Published var dragAxis: DragAxis = .screen
    @Published var rotationPivot: RotationPivot = .center
    @Published var rotationMetalIndex: Int?
    @Published var rotationStep: Float = 10
    @Published var translationStep: Float = 0.1
    private var fragmentBoundary: (Int, Int)?
    private var attachmentAdjustmentSeed: Int?
    private var gestureBase: MoleculeFrame?
    private var gestureIndices: [Int] = []
    private var gestureFrame = 0
    @Published var isAnimationExportPresented = false
    @Published var isImageExportPresented = false
    @Published var isEnergyLandscapePresented = false
    @Published var sourceFocusLine: Int?
    @Published var xyzEnergyUnit: EnergyUnit? = nil { didSet { applyXYZEnergyUnit() } }
    // Legacy live-selection overlay remains available to native export/tests.
    @Published var showMeasurementOverlay = false
    @Published private var pinnedMeasurements: [Int: [[Int]]] = [:]
    var pinnedMeasurementSelections: [[Int]] { pinnedMeasurements[frameIndex] ?? [] }
    var isSelectionMeasurementVisible: Bool {
        pinnedMeasurementSelections.contains { measurementIdentity($0) == measurementIdentity(selectedAtomIndices) }
    }
    private var compatibleMeasurementFrames: [Int] {
        guard let document, let atoms = currentFrame?.atoms else { return [] }
        let elements = atoms.map(\.element)
        return document.frames.indices.filter { document.frames[$0].atoms.map(\.element) == elements }
    }
    func setSelectionMeasurementVisible(_ enabled: Bool) {
        guard (2...4).contains(selectedAtomIndices.count), Set(selectedAtomIndices).count == selectedAtomIndices.count else { return }
        let indices = selectedAtomIndices
        removeMeasurement(indices)
        if enabled {
            for frame in compatibleMeasurementFrames { pinnedMeasurements[frame, default: []].append(indices) }
        }
    }
    func removeMeasurement(_ indices: [Int]) {
        for frame in compatibleMeasurementFrames {
            pinnedMeasurements[frame] = (pinnedMeasurements[frame] ?? []).filter { measurementIdentity($0) != measurementIdentity(indices) }
        }
    }
    func clearMeasurements() { pinnedMeasurements = [:]; showMeasurementOverlay = false }
    let drawing = MoleculeDrawingStore()
    private var drawingObservation: AnyCancellable?
    init() {
        drawingObservation = drawing.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }
    }
    @Published var geometryRevision = 0
    @Published var activeTab = "Image"
    @Published var renderingStyle: MolecularStyle = .paton
    @Published var sourceText = ""
    @Published var document: ParsedDocument?
    @Published var frameIndex = 0 {
        didSet { if frameIndex != oldValue { vibrationPlayback.reset(at: ProcessInfo.processInfo.systemUptime) } }
    }
    @Published var selectedModeIndex: Int? {
        didSet { if selectedModeIndex != oldValue { vibrationPlayback.reset(at: ProcessInfo.processInfo.systemUptime) } }
    }
    @Published private(set) var vibrationPlayback = VibrationPlayback(time: ProcessInfo.processInfo.systemUptime)
    @Published var isVibrating = true {
        didSet { vibrationPlayback.setPlaying(isVibrating, at: ProcessInfo.processInfo.systemUptime) }
    }
    @Published var vibrationAmplitude: Float = 0.6
    @Published var isImporterPresented = false
    @Published var isExporterPresented = false
    @Published var isSpectrumPresented = false
    @Published var isCoordinateEditorPresented = false
    @Published var isPasteCoordinatesPresented = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showDisplacementVectors = false
    @Published var selectedAtomIndices: [Int] = []
    @Published var isPlayingTrajectory = false

    private var loadGeneration = 0
    private var editedFrames: Set<Int> = []
    private var geometryUndoStacks: [Int: [Snapshot]] = [:]
    private var trajectoryTask: Task<Void, Never>?

    func open(_ url: URL, externalXYZFiles: [String:URL] = [:]) {
        vibrationPlayback.reset(at: ProcessInfo.processInfo.systemUptime)
        if viewportURL?.standardizedFileURL != url.standardizedFileURL { viewportEpoch += 1; viewportState = nil }
        viewportURL = url
        finishAtomDrag()
        fragmentBoundary = nil
        attachmentAdjustmentSeed = nil
        stopTrajectoryPlayback()
        loadGeneration += 1
        let generation = loadGeneration
        isLoading = true
        errorMessage = nil
        let hasSecurityScope = url.startAccessingSecurityScopedResource()
        Task {
            defer {
                if hasSecurityScope { url.stopAccessingSecurityScopedResource() }
                if generation == loadGeneration { isLoading = false }
            }
            do {
                let parsed = try await Task.detached(priority: .userInitiated) {
                    let fileSize = (try url.resourceValues(forKeys: [.fileSizeKey])).fileSize ?? 0
                    guard fileSize <= 100_000_000 else { throw ParseError.malformed("Input exceeds 100 MB.") }
                    let data = try Data(contentsOf: url, options: [.mappedIfSafe])
                    guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else { throw ParseError.malformed("Unsupported text encoding") }
                    if ["mvproject", "cvproject"].contains(url.pathExtension.lowercased()) {
                        guard data.count <= 10_000_000 else { throw ParseError.malformed("Project exceeds 10 MB.") }
                        let project = try JSONDecoder().decode(BuildingProject.self, from: data)
                        return (ParsedDocument(title: url.lastPathComponent, sourceFormat: "ChemViewer project", frames: [MoleculeFrame(id: 0, atoms: project.atoms, comment: "Editable project; calculation output and modes are not stored")]), "", Optional(project), [Int: [VibrationalMode]](), [CalculationFact]())
                    }
                    var result = try ParserRegistry.parse(text: text, fileName: url.lastPathComponent, baseURL: url, externalXYZFiles: externalXYZFiles)
                    if let profile = result.nebProfile { result.nebProfile = ORCANEBParser.loadCompanionStructures(profile: profile, outputURL: url) }
                    guard result.frames.count <= 2000, result.frames.allSatisfy({ $0.atoms.count <= 10_000 }), result.frames.reduce(0, { $0 + $1.atoms.count }) <= 500_000 else { throw ParseError.malformed("Trajectory exceeds the supported frame/atom limits.") }
                    let analysis = try? BuildingProject.analysis(text)
                    return (result, text, Optional<BuildingProject>.none, analysis?.modes ?? [:], analysis?.facts ?? [])
                }.value
                guard generation == loadGeneration else { return }
                document = parsed.0
                modesByFrame = parsed.3; calculationFacts = parsed.4
                charge = parsed.0.charge ?? Int(parsed.4.last(where: { $0.label == "Charge" })?.value ?? "0") ?? 0
                multiplicity = parsed.0.multiplicity ?? Int(parsed.4.last(where: { $0.label == "Multiplicity" })?.value ?? "1") ?? 1
                groupsByFrame = [:]; storedBondAxis = nil; geometryRedoStacks = [:]
                if let project = parsed.2 { charge = project.charge; multiplicity = project.multiplicity; groupsByFrame[0] = project.groups; document?.frames[0].explicitBonds = project.explicitBonds }
                geometryRevision += 1
                sourceText = parsed.1
                editedFrames.removeAll()
                frameIndex = parsed.0.vibrationalFrameIndex ?? max(0, parsed.0.frames.count - 1)
                geometryUndoStacks.removeAll(); pinnedMeasurements = [:]; showMeasurementOverlay = false
                sourceFocusLine = nil
                applyXYZEnergyUnit()
                savedGeometryRevision = geometryRevision
                if parsed.0.frames.isEmpty { activeTab = "Source" }
                selectedAtomIndices = parsed.2?.selection ?? []
                vibrationPlayback.reset(at: ProcessInfo.processInfo.systemUptime)
                selectedModeIndex = parsed.0.vibrationalModes.first(where: {
                    abs($0.frequencyCM1) > 1 && !$0.displacements.isEmpty
                })?.index
                isVibrating = selectedModeIndex != nil
            } catch {
                if generation == loadGeneration { errorMessage = error.localizedDescription }
            }
        }
    }

    func presentImageExport() {
        if activeTab == "Image" || activeTab == "Image/Abs" { isImageExportPresented = true }
        else {
            activeTab = "Image"
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { self.isImageExportPresented = true }
        }
    }

    func presentAnimationExport() {
        if activeTab == "Image" || activeTab == "Image/Abs" { isAnimationExportPresented = true }
        else {
            activeTab = "Image"
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { self.isAnimationExportPresented = true }
        }
    }

    var selectedMode: VibrationalMode? {
        guard let selectedModeIndex, !editedFrames.contains(frameIndex) else { return nil }
        return availableModes.first { $0.index == selectedModeIndex }
    }

    var availableModes: [VibrationalMode] {
        guard let document else { return [] }
        if document.vibrationalFrameIndex == frameIndex { return document.vibrationalModes }
        return modesByFrame[frameIndex] ?? []
    }
    var currentGroups: [[Int]] { groupsByFrame[frameIndex] ?? [] }
    var canRedoGeometry: Bool { !(geometryRedoStacks[frameIndex]?.isEmpty ?? true) }
    private func snapshot(_ frame: MoleculeFrame? = nil) -> Snapshot? {
        guard let frame = frame ?? currentFrame else { return nil }
        return Snapshot(frame: frame, groups: currentGroups, selection: selectedAtomIndices, charge: charge, multiplicity: multiplicity, edited: editedFrames.contains(frameIndex), measurements: pinnedMeasurementSelections)
    }
    private func checkpoint(_ frame: MoleculeFrame? = nil) {
        guard let snapshot = snapshot(frame) else { return }
        geometryUndoStacks[frameIndex, default: []].append(snapshot)
        if geometryUndoStacks[frameIndex, default: []].count > 100 { geometryUndoStacks[frameIndex]?.removeFirst() }
        geometryRedoStacks[frameIndex] = []
    }
    var currentFrame: MoleculeFrame? {
        guard let document, document.frames.indices.contains(frameIndex) else { return nil }
        return document.frames[frameIndex]
    }

    var canUndoGeometry: Bool { !(geometryUndoStacks[frameIndex]?.isEmpty ?? true) }
    func isFrameEdited(_ index: Int) -> Bool { editedFrames.contains(index) || (gestureBase != nil && gestureFrame == index && currentFrame?.atoms != gestureBase?.atoms) }

    private func applyXYZEnergyUnit() {
        guard var document, document.sourceFormat == "XYZ" else { return }
        for record in document.energyRecords {
            guard let index = record.frameIndex, document.frames.indices.contains(index), !editedFrames.contains(index) else { continue }
            document.frames[index].energyHartree = record.hartree(assuming: xyzEnergyUnit)
        }
        self.document = document
    }

    func showSource(line: Int) { sourceFocusLine = line; activeTab = "Source" }

    func stepFrame(_ step: Int) {
        guard let document, !document.frames.isEmpty else { return }
        let target = min(max(frameIndex + step, 0), document.frames.count - 1)
        if target != frameIndex { selectFrame(target) }
    }

    func applyDistance(_ value: Float, movement: GeometryEditor.DistanceMovement) {
        guard let frame = currentFrame, selectedAtomIndices.count == 2 else { return }
        do {
            let result = try GeometryEditor.settingDistance(in: frame, first: selectedAtomIndices[0], second: selectedAtomIndices[1], to: value, movement: movement)
            replaceCurrentAtoms(result.atoms, preservingConnectivity: true)
        } catch { errorMessage = error.localizedDescription }
    }

    func applyAngle(_ value: Float, movement: GeometryEditor.AngleMovement = .thirdAtom) {
        guard let frame = currentFrame, selectedAtomIndices.count == 3 else { return }
        do {
            let result = try GeometryEditor.settingAngle(in: frame, first: selectedAtomIndices[0], vertex: selectedAtomIndices[1], third: selectedAtomIndices[2], toDegrees: value, movement: movement)
            replaceCurrentAtoms(result.atoms, preservingConnectivity: true)
        } catch { errorMessage = error.localizedDescription }
    }

    var canDisplaceMode: Bool {
        guard let frame = currentFrame, let mode = selectedMode else { return false }
        return !frame.atoms.isEmpty && mode.displacements.count == frame.atoms.count
    }
    func freezeVibrationAtMaximum(negative: Bool = false) {
        guard canDisplaceMode else { return }
        isVibrating = false
        vibrationPlayback.freezeAtMaximum(negative: negative, at: ProcessInfo.processInfo.systemUptime)
    }
    func displacedVibrationFrame() throws -> MoleculeFrame {
        guard !isVibrating, let frame = currentFrame, let mode = selectedMode else {
            throw ParseError.malformed("Freeze a selected vibrational mode before saving its displaced geometry.")
        }
        return try NormalModeGeometry.displaced(frame, mode: mode, amplitude: vibrationAmplitude,
            phase: vibrationPlayback.factor(at: ProcessInfo.processInfo.systemUptime))
    }
    func saveDisplacedVibrationXYZ() {
        do {
            let frame = try displacedVibrationFrame()
            let panel = NSSavePanel(); panel.nameFieldStringValue = "mode-\(selectedModeIndex ?? 0)-displaced.xyz"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            try XYZWriter.string(frame: frame).write(to: url, atomically: true, encoding: .utf8)
        } catch { errorMessage = error.localizedDescription }
    }

    var exportDocument: XYZExportDocument {
        guard let frame = currentFrame else { return XYZExportDocument(text: "0\n\n") }
        return XYZExportDocument(text: XYZWriter.string(frame: frame))
    }

    func selectFrame(_ index: Int) {
        finishAtomDrag()
        fragmentBoundary = nil
        attachmentAdjustmentSeed = nil
        guard let document, document.frames.indices.contains(index) else { return }
        stopTrajectoryPlayback()
        storedBondAxis = nil
        frameIndex = index
        selectedModeIndex = nil
        selectedAtomIndices.removeAll()
    }

    func selectMode(_ index: Int) {
        if index < 0 { selectedModeIndex = nil; return }
        isDraggingEnabled = false
        guard let document else { return }
        let frame = availableModes.contains(where: { $0.index == index }) ? frameIndex : (document.vibrationalFrameIndex ?? frameIndex)
        guard !editedFrames.contains(frame) else { errorMessage = "Undo the geometry edits or reopen the original file before animating its normal modes."; return }
        stopTrajectoryPlayback()
        frameIndex = frame
        selectedAtomIndices.removeAll()
        selectedModeIndex = index
    }

    func toggleTrajectoryPlayback() {
        if !isPlayingTrajectory { isDraggingEnabled = false }
        if isPlayingTrajectory {
            stopTrajectoryPlayback()
            return
        }
        guard let document, document.frames.count > 1 else { return }
        isPlayingTrajectory = true
        trajectoryTask = Task { [weak self] in
            while let self, self.isPlayingTrajectory, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled,
                      let document = self.document,
                      document.frames.count > 1 else { break }
                self.frameIndex = (self.frameIndex + 1) % document.frames.count
                self.selectedAtomIndices.removeAll()
            }
        }
    }

    func stopTrajectoryPlayback() {
        isPlayingTrajectory = false
        trajectoryTask?.cancel()
        trajectoryTask = nil
    }

    func replaceCurrentAtoms(_ atoms: [Atom], preservingConnectivity: Bool = false) {
        finishAtomDrag()
        guard var document,
              document.frames.indices.contains(frameIndex),
              atoms.count == document.frames[frameIndex].atoms.count else { return }
        guard atoms.allSatisfy({ BuildingProject.validatedElement($0.element) == $0.element }) else {
            errorMessage = "Enter a valid element symbol (for example Fe, Ru or Pt)."; return
        }
        guard atoms.allSatisfy({ $0.position.x.isFinite && $0.position.y.isFinite && $0.position.z.isFinite }) else {
            errorMessage = "Coordinates must be finite numbers."; return
        }
        guard atoms != document.frames[frameIndex].atoms else { return }
        stopTrajectoryPlayback()
        checkpoint(document.frames[frameIndex])
        editedFrames.insert(frameIndex)
        selectedModeIndex = nil; isVibrating = false
        if preservingConnectivity { document.frames[frameIndex].explicitBonds = document.frames[frameIndex].bonds }
        document.frames[frameIndex].atoms = atoms
        document.frames[frameIndex].energyHartree = nil
        document.frames[frameIndex].comment = "Edited geometry; energy not recalculated"
        self.document = document
        geometryRevision += 1
    }

    private func restore(_ snapshot: Snapshot) {
        guard var document, document.frames.indices.contains(frameIndex) else { return }
        document.frames[frameIndex] = snapshot.frame
        groupsByFrame[frameIndex] = snapshot.groups; selectedAtomIndices = snapshot.selection
        charge = snapshot.charge; multiplicity = snapshot.multiplicity
        pinnedMeasurements[frameIndex] = snapshot.measurements
        if snapshot.edited { editedFrames.insert(frameIndex) } else { editedFrames.remove(frameIndex) }
        storedBondAxis = nil; selectedModeIndex = nil
        self.document = document; geometryRevision += 1
    }
    func undoGeometry() {
        finishAtomDrag()
        guard let current = snapshot(), let previous = geometryUndoStacks[frameIndex]?.popLast() else { return }
        geometryRedoStacks[frameIndex, default: []].append(current)
        restore(previous); applyXYZEnergyUnit()
    }
    func redoGeometry() {
        finishAtomDrag()
        guard let current = snapshot(), let next = geometryRedoStacks[frameIndex]?.popLast() else { return }
        geometryUndoStacks[frameIndex, default: []].append(current)
        restore(next)
    }

}


enum DragScope: String, CaseIterable { case atom = "Atom", fragment = "Fragment", molecule = "Molecule" }
enum DragAxis: String, CaseIterable { case screen = "Screen plane", x = "X", y = "Y", z = "Z" }
enum RotationPivot: String, CaseIterable { case center = "Group center", anchor = "Attachment / first atom", metal = "Coordinating metal", origin = "World origin" }

struct GeometryDrag {
    let frame: MoleculeFrame
    let indices: [Int]
    let attachment: GeometryEditor.DragFragment.Attachment?

    func moving(in frame: MoleculeFrame, by delta: Vector3) throws -> MoleculeFrame {
        if let attachment {
            return try GeometryEditor.swinging(in: frame, atomIndices: indices, attachment: attachment, toward: delta)
        }
        return try GeometryEditor.translating(in: frame, atomIndices: indices, by: delta)
    }

    func adjusting(in frame: MoleculeFrame, by adjustment: GeometryDragAdjustment) throws -> MoleculeFrame {
        switch adjustment {
        case .depth(let delta): return try moving(in: frame, by: delta)
        case .rotate(let axis, let degrees):
            let center = indices.reduce(Vector3.zero) { $0 + frame.atoms[$1].position } * (1 / Float(indices.count))
            return try GeometryEditor.rotating(in: frame, atomIndices: indices, around: center, axis: axis, degrees: degrees)
        case .twist(let degrees):
            guard let attachment else { return frame }
            let pivot = frame.atoms[attachment.fixed].position
            let radial = frame.atoms[attachment.moving].position - pivot
            return try GeometryEditor.rotating(in: frame, atomIndices: indices, around: pivot, axis: radial, degrees: degrees)
        case .bondLength(let change):
            guard let attachment, change.isFinite else { return frame }
            let radial = frame.atoms[attachment.moving].position - frame.atoms[attachment.fixed].position
            guard radial.length > 1e-7, radial.length + change > 1e-4 else { return frame }
            return try GeometryEditor.translating(in: frame, atomIndices: indices, by: radial * (change / radial.length))
        }
    }
}

enum GeometryDragAdjustment {
    case depth(Vector3), rotate(Vector3, Float), twist(Float), bondLength(Float)
}

extension WorkspaceStore {
    func clearSelection() { finishAtomDrag(); selectedAtomIndices = []; fragmentBoundary = nil; attachmentAdjustmentSeed = nil; pendingAttachment = nil; pendingElement = nil; buildingHint = "" }

    func chooseDragScope(_ scope: DragScope) {
        finishAtomDrag()
        let previous = selectedAtomIndices
        attachmentAdjustmentSeed = previous.last
        isDraggingEnabled = true
        dragScope = scope
        fragmentBoundary = nil
        guard let frame = currentFrame else { return }
        do {
            switch scope {
            case .atom: if let last = previous.last { selectedAtomIndices = [last] }
            case .molecule: selectedAtomIndices = Array(frame.atoms.indices)
            case .fragment:
                if let seed = previous.last {
                    selectedAtomIndices = try GeometryEditor.fragmentAtoms(in: frame, seed: seed)
                    updateFragmentRotationCenter(seed: seed, frame: frame)
                } else {
                    selectedAtomIndices = []
                }
            }
        } catch { selectedAtomIndices = []; errorMessage = error.localizedDescription }
    }

    func chooseDirectDragScope(_ scope: DragScope) {
        let hasSelection = !selectedAtomIndices.isEmpty
        chooseDragScope(scope)
        if !hasSelection { selectedAtomIndices = [] }
    }

    private func updateFragmentRotationCenter(seed: Int, frame: MoleculeFrame) {
        if ElementTable.isMetal(frame.atoms[seed].element) {
            rotationMetalIndex = seed; rotationPivot = .metal
        } else if rotationPivot == .metal, selectedCoordinatingMetals.isEmpty {
            rotationMetalIndex = nil; rotationPivot = .center
        }
    }

    func chooseBondSide() {
        finishAtomDrag()
        guard let frame = currentFrame, selectedAtomIndices.count == 2 else { errorMessage = "Select the fixed atom, then its bonded moving atom."; return }
        let fixed = selectedAtomIndices[0], moving = selectedAtomIndices[1]
        do {
            let group = try GeometryEditor.fragment(in: frame, fixed: fixed, moving: moving)
            isDraggingEnabled = true; dragScope = .fragment
            attachmentAdjustmentSeed = moving
            fragmentBoundary = (fixed, moving); selectedAtomIndices = group
            buildingHint = "Bond side selected. Left-drag to swing it or Option-right-drag to twist it about the attachment bond."
        } catch { errorMessage = error.localizedDescription }
    }

    @discardableResult func selectManipulationSeed(_ seed: Int) -> Bool {
        guard let frame = currentFrame, frame.atoms.indices.contains(seed) else { return false }
        attachmentAdjustmentSeed = seed
        do {
            switch dragScope {
            case .atom: selectedAtomIndices = [seed]
            case .molecule: selectedAtomIndices = Array(frame.atoms.indices)
            case .fragment:
                guard let boundary = fragmentBoundary else {
                    selectedAtomIndices = try GeometryEditor.fragmentAtoms(in: frame, seed: seed)
                    updateFragmentRotationCenter(seed: seed, frame: frame)
                    return true
                }
                guard selectedAtomIndices.contains(seed) else { return false }
                selectedAtomIndices = try GeometryEditor.fragment(in: frame, fixed: boundary.0, moving: boundary.1)
            }
            return true
        } catch { errorMessage = error.localizedDescription; return false }
    }

    var manipulationIndices: [Int] {
        guard let frame = currentFrame else { return [] }
        switch dragScope {
        case .molecule: return Array(frame.atoms.indices)
        case .fragment: return selectedAtomIndices.filter(frame.atoms.indices.contains)
        case .atom: return selectedAtomIndices.last.map { [$0] } ?? []
        }
    }

    func beginAtomDrag(_ seed: Int) -> Bool {
        finishAtomDrag()
        guard isDraggingEnabled, selectManipulationSeed(seed), let frame = currentFrame else { return false }
        selectedModeIndex = nil; isVibrating = false; stopTrajectoryPlayback()
        gestureBase = frame; gestureFrame = frameIndex; gestureIndices = manipulationIndices
        return !gestureIndices.isEmpty
    }

    func directGeometryDrag(_ seed: Int) throws -> GeometryDrag? {
        guard isDraggingEnabled, let frame = currentFrame, frame.atoms.indices.contains(seed) else { return nil }
        switch dragScope {
        case .atom:
            return GeometryDrag(frame: frame, indices: [seed], attachment: nil)
        case .molecule:
            return GeometryDrag(frame: frame, indices: try GeometryEditor.connectedAtoms(in: frame, seed: seed), attachment: nil)
        case .fragment:
            if let (fixed, moving) = fragmentBoundary {
                let group = try GeometryEditor.fragment(in: frame, fixed: fixed, moving: moving)
                guard group.contains(seed) else { return nil }
                return GeometryDrag(frame: frame, indices: group, attachment: .init(fixed: fixed, moving: moving))
            }
            let group = try GeometryEditor.dragFragment(in: frame, seed: seed)
            return GeometryDrag(frame: frame, indices: group.atomIndices, attachment: group.attachment)
        }
    }

    func beginDirectGeometryDrag(_ seed: Int) -> GeometryDrag? {
        do {
            guard let drag = try directGeometryDrag(seed) else { return nil }
            stopTrajectoryPlayback()
            attachmentAdjustmentSeed = seed
            selectedAtomIndices = drag.indices
            return drag
        } catch {
            buildingHint = error.localizedDescription
            return nil
        }
    }

    func adjustSelectedAttachment(_ adjustment: GeometryDragAdjustment) {
        guard let seed = attachmentAdjustmentSeed, selectedAtomIndices.contains(seed), rotationStep.isFinite, rotationStep > 0,
              translationStep.isFinite, translationStep > 0 else { return }
        do {
            guard let drag = try directGeometryDrag(seed), drag.attachment != nil else { return }
            finishDirectGeometryDrag(drag, try drag.adjusting(in: drag.frame, by: adjustment))
        } catch { buildingHint = error.localizedDescription }
    }

    func finishDirectGeometryDrag(_ drag: GeometryDrag, _ result: MoleculeFrame) {
        guard isDraggingEnabled, currentFrame == drag.frame, result.atoms != drag.frame.atoms else { return }
        selectedModeIndex = nil; isVibrating = false
        gestureBase = drag.frame; gestureFrame = frameIndex; gestureIndices = drag.indices
        applyDraggedCoordinates(result)
        finishAtomDrag()
    }

    var manipulationRotationPivot: Vector3 {
        guard let frame = currentFrame, !manipulationIndices.isEmpty else { return .zero }
        if let boundary = fragmentBoundary { return frame.atoms[boundary.0].position }
        if rotationPivot == .origin { return .zero }
        if rotationPivot == .metal,
           let metal = rotationMetalIndex ?? selectedCoordinatingMetals.first,
           frame.atoms.indices.contains(metal) { return frame.atoms[metal].position }
        if rotationPivot == .anchor { return frame.atoms[manipulationIndices[0]].position }
        return manipulationIndices.reduce(Vector3.zero) { $0 + frame.atoms[$1].position } * (1 / Float(manipulationIndices.count))
    }

    var manipulationRotationBondAxis: Vector3? {
        guard let frame = currentFrame, let boundary = fragmentBoundary else { return nil }
        return frame.atoms[boundary.1].position - frame.atoms[boundary.0].position
    }

    func previewAtomRotation(_ axis: Vector3, _ degrees: Float) {
        guard let base = gestureBase, gestureFrame == frameIndex, var document,
              var rotated = try? GeometryEditor.rotating(in: base, atomIndices: gestureIndices,
                  around: manipulationRotationPivot, axis: axis, degrees: degrees) else { return }
        rotated.explicitBonds = base.bonds
        if addBondsAfterDragging, let connected = try? GeometryEditor.generatingBonds(in: rotated, newContactsSince: base, movingAtomIndices: gestureIndices) { rotated = connected }
        if rotated.atoms != base.atoms { rotated.energyHartree = nil; rotated.comment = "Rotated fragment; energy not recalculated" }
        document.frames[frameIndex] = rotated
        self.document = document; geometryRevision += 1
    }

    func previewAtomDrag(_ displacement: Vector3) {
        guard let base = gestureBase,
              let moved = try? GeometryEditor.translating(in: base, atomIndices: gestureIndices, by: displacement) else { return }
        applyDraggedCoordinates(moved)
    }

    private func applyDraggedCoordinates(_ moved: MoleculeFrame) {
        guard let base = gestureBase, gestureFrame == frameIndex, var document,
              moved.atoms.allSatisfy({ [$0.position.x, $0.position.y, $0.position.z].allSatisfy(\.isFinite) }) else { return }
        guard moved.atoms != base.atoms else { return }
        var result = moved
        result.explicitBonds = base.bonds
        if addBondsAfterDragging, let connected = try? GeometryEditor.generatingBonds(in: result, newContactsSince: base, movingAtomIndices: gestureIndices) { result = connected }
        result.energyHartree = nil; result.comment = "Edited geometry; energy not recalculated"
        document.frames[frameIndex] = result
        self.document = document; geometryRevision += 1
    }

    func finishAtomDrag() {
        guard let base = gestureBase else { return }
        gestureBase = nil
        if gestureFrame == frameIndex, currentFrame?.atoms != base.atoms {
            checkpoint(base)
            editedFrames.insert(frameIndex)
            geometryRevision += 1
        }
        gestureIndices = []
    }

    func coordinatingMetals(for indices: [Int], in frame: MoleculeFrame) -> [Int] {
        (try? GeometryEditor.rotationMetalCenters(in: frame, atomIndices: indices)) ?? []
    }
    var selectedCoordinatingMetals: [Int] {
        guard let frame = currentFrame else { return [] }
        return coordinatingMetals(for: selectedAtomIndices, in: frame)
    }

    func rotateManipulation(axis: Vector3, sign: Float) {
        finishAtomDrag()
        guard isDraggingEnabled, let frame = currentFrame, !manipulationIndices.isEmpty else { return }
        guard rotationStep.isFinite && rotationStep > 0 else { errorMessage = "Use a positive finite rotation step."; return }
        let indices = manipulationIndices
        let pivot: Vector3
        switch rotationPivot {
        case .origin: pivot = .zero
        case .center: pivot = indices.reduce(Vector3.zero) { $0 + frame.atoms[$1].position } * (1 / Float(indices.count))
        case .metal:
            let metals = coordinatingMetals(for: indices, in: frame)
            guard let metal = rotationMetalIndex.flatMap({ metals.contains($0) ? $0 : nil }) ?? metals.first else {
                errorMessage = "The selected motif has no coordinating metal. Choose group center, attachment or world origin."; return
            }
            pivot = frame.atoms[metal].position
        case .anchor:
            if let boundary = fragmentBoundary {
                let anchor = indices.contains(boundary.0) ? boundary.1 : boundary.0
                pivot = frame.atoms[anchor].position
            } else { pivot = frame.atoms[selectedAtomIndices.first ?? indices[0]].position }
        }
        do { replaceCurrentAtoms(try GeometryEditor.rotating(in: frame, atomIndices: indices, around: pivot, axis: axis, degrees: rotationStep * sign).atoms, preservingConnectivity: dragScope == .fragment) }
        catch { errorMessage = error.localizedDescription }
    }

    func translateManipulation(axis: Vector3, sign: Float) {
        finishAtomDrag()
        guard isDraggingEnabled, let frame = currentFrame, !manipulationIndices.isEmpty else { return }
        guard translationStep.isFinite && translationStep > 0 else { errorMessage = "Use a positive finite translation step."; return }
        do { replaceCurrentAtoms(try GeometryEditor.translating(in: frame, atomIndices: manipulationIndices, by: axis * (translationStep * sign)).atoms, preservingConnectivity: dragScope == .fragment) }
        catch { errorMessage = error.localizedDescription }
    }
}

extension WorkspaceStore {
    func newMolecule() {
        viewportEpoch += 1; viewportURL = nil; viewportState = nil
        finishAtomDrag(); stopTrajectoryPlayback(); loadGeneration += 1; isLoading = false
        document = ParsedDocument(title: "Untitled molecule", sourceFormat: "Builder", frames: [MoleculeFrame(id: 0, atoms: [], comment: "Initial geometry approximation")])
        pinnedMeasurements = [:]; showMeasurementOverlay = false
        sourceText = ""; frameIndex = 0; selectedModeIndex = nil; selectedAtomIndices = []
        groupsByFrame = [:]; geometryUndoStacks = [:]; geometryRedoStacks = [:]; editedFrames = []
        calculationFacts = []; modesByFrame = [:]; storedBondAxis = nil; fragmentBoundary = nil; charge = 0; multiplicity = 1
        attachmentAdjustmentSeed = nil
        activeTab = "Image"; isBuilderVisible = false; geometryRevision += 1
    }
    func importPastedCoordinates(_ parsed: ParsedDocument, source: String) {
        if let documents { documents.openPastedCoordinates(parsed, source: source); return }
        loadPastedCoordinates(parsed, source: source)
    }
    func loadPastedCoordinates(_ parsed: ParsedDocument, source: String) {
        newMolecule()
        document = parsed; sourceText = source; isVibrating = false
        frameIndex = 0; activeTab = "Image"
    }
    func buildingProject() throws -> BuildingProject {
        var project = try BuildingProject(atoms: currentFrame?.atoms ?? [], groups: currentGroups, selection: selectedAtomIndices, charge: charge, multiplicity: multiplicity)
        project.explicitBonds = currentFrame?.explicitBonds
        return project
    }
    func applyBuildingProject(_ project: BuildingProject, remapMeasurements: Bool = false) {
        finishAtomDrag(); stopTrajectoryPlayback()
        if document == nil { newMolecule() }
        guard var document, document.frames.indices.contains(frameIndex) else { return }
        checkpoint()
        let previousAtoms = document.frames[frameIndex].atoms
        if remapMeasurements || previousAtoms.count != project.atoms.count {
            pinnedMeasurements[frameIndex] = pinnedMeasurementSelections.compactMap { indices in
                var mapped: [Int] = []
                for index in indices {
                    guard previousAtoms.indices.contains(index) else { return nil }
                    let atom = previousAtoms[index]
                    let matches = project.atoms.indices.filter { project.atoms[$0].element == atom.element && project.atoms[$0].position == atom.position }
                    guard matches.count == 1 else { return nil }
                    mapped.append(matches[0])
                }
                return Set(mapped).count == indices.count ? mapped : nil
            }
        }
        if let oldBonds = document.frames[frameIndex].explicitBonds {
            let mapping = previousAtoms.indices.reduce(into: [Int: Int]()) { map, index in
                let matches = project.atoms.indices.filter { project.atoms[$0].element == previousAtoms[index].element && project.atoms[$0].position == previousAtoms[index].position }
                if matches.count == 1 { map[index] = matches[0] }
            }
            var bonds = oldBonds.compactMap { edge -> Bond? in
                guard let a = mapping[edge.first], let b = mapping[edge.second] else { return nil }
                return Bond(id: 0, first: a, second: b)
            }
            let retained = Set(mapping.values)
            bonds += BondBuilder.inferBonds(atoms: project.atoms).filter { !retained.contains($0.first) || !retained.contains($0.second) }
            document.frames[frameIndex].explicitBonds = bonds.enumerated().map { Bond(id: $0.offset, first: $0.element.first, second: $0.element.second) }
        }
        document.frames[frameIndex].atoms = project.atoms
        document.frames[frameIndex].comment = "Edited initial geometry; energy not recalculated"
        document.frames[frameIndex].energyHartree = nil
        groupsByFrame[frameIndex] = project.groups; selectedAtomIndices = project.selection
        charge = project.charge; multiplicity = project.multiplicity
        storedBondAxis = nil; selectedModeIndex = nil; isVibrating = false; editedFrames.insert(frameIndex)
        self.document = document; geometryRevision += 1
    }
    func addBuildingFragment(_ atoms: [Atom]) {
        do {
            let offset = (currentFrame?.atoms.map { $0.position.x }.max() ?? -3) + 3
            let added = atoms.map { Atom(id: $0.id, element: $0.element, position: $0.position + Vector3(offset, 0, 0)) }
            applyBuildingProject(try buildingProject().appending(added))
        } catch { errorMessage = error.localizedDescription }
    }
    func attachBuildingFragment(_ atoms: [Atom], leaving: Int) {
        guard selectedAtomIndices.count == 1, let host = selectedAtomIndices.first else { errorMessage = "Select one host hydrogen or X dummy atom."; return }
        do { applyBuildingProject(try buildingProject().attachingAtAtom(atoms, hostAtom: host, fragmentLeaving: leaving), remapMeasurements: true) }
        catch { errorMessage = error.localizedDescription }
    }
    func duplicateSelectedAtoms() {
        guard let frame = currentFrame, !selectedAtomIndices.isEmpty else { return }
        addBuildingFragment(selectedAtomIndices.filter(frame.atoms.indices.contains).map { frame.atoms[$0] })
    }
    func deleteSelectedAtoms() {
        guard !selectedAtomIndices.isEmpty else { return }
        do { applyBuildingProject(try buildingProject().deleting(selectedAtomIndices)); fragmentBoundary = nil } catch { errorMessage = error.localizedDescription }
    }
    func editElement(_ symbol: String, insert: Bool) {
        guard BuildingProject.elements.contains(symbol) else { errorMessage = "Enter a valid element symbol or X for a dummy site."; return }
        if insert { addBuildingFragment([Atom(id: 0, element: symbol, position: .zero)]); return }
        guard let frame = currentFrame else { return }
        var atoms = frame.atoms
        for index in selectedAtomIndices where atoms.indices.contains(index) { atoms[index].element = symbol }
        replaceCurrentAtoms(atoms)
    }
    func selectBuilderIndices(_ text: String) {
        do { selectedAtomIndices = try BuildingProject.selection(text, atomCount: currentFrame?.atoms.count ?? 0) }
        catch { errorMessage = error.localizedDescription }
    }
    func selectImportedGroup() {
        guard let first = selectedAtomIndices.first, let group = currentGroups.last(where: { $0.contains(first) }) else { return }
        selectedAtomIndices = group
    }
    func selectConnectedGroup() {
        guard let frame = currentFrame, let seed = selectedAtomIndices.first else { return }
        do { selectedAtomIndices = try GeometryEditor.connectedAtoms(in: frame, seed: seed) } catch { errorMessage = error.localizedDescription }
    }
    func setBuildingBondAxis() {
        guard let frame = currentFrame, selectedAtomIndices.count == 2 else { errorMessage = "Select two bonded atoms first."; return }
        let a = selectedAtomIndices[0], b = selectedAtomIndices[1]
        guard frame.bonds.contains(where: { Set([$0.first, $0.second]) == Set([a, b]) }) else { errorMessage = "Choose a bonded pair for the rotation axis."; return }
        storedBondAxis = (a, b)
    }
    func transformBuildingSelection(axis: String, distance: Float, degrees: Float) {
        guard let frame = currentFrame, !selectedAtomIndices.isEmpty else { return }
        do {
            var direction = axis == "X" ? Vector3(1, 0, 0) : axis == "Y" ? Vector3(0, 1, 0) : Vector3(0, 0, 1)
            var pivot = selectedAtomIndices.reduce(Vector3.zero) { $0 + frame.atoms[$1].position } * (1 / Float(selectedAtomIndices.count))
            if rotationPivot == .origin { pivot = .zero }
            if rotationPivot == .anchor { pivot = frame.atoms[selectedAtomIndices[0]].position }
            if rotationPivot == .metal {
                let metals = selectedCoordinatingMetals
                guard let metal = rotationMetalIndex.flatMap({ metals.contains($0) ? $0 : nil }) ?? metals.first else { errorMessage = "Select a motif bonded to a metal, or choose another pivot."; return }
                pivot = frame.atoms[metal].position
            }
            if axis == "Bond" {
                guard let pair = storedBondAxis, frame.atoms.indices.contains(pair.0), frame.atoms.indices.contains(pair.1) else { errorMessage = "Set the bond axis first, then select atoms to move or rotate."; return }
                pivot = frame.atoms[pair.0].position
                direction = frame.atoms[pair.1].position - pivot
            }
            guard direction.length > 1e-6 else { return }
            let result = try buildingProject().transformed(selection: selectedAtomIndices, translation: direction * (distance / direction.length), axis: direction, degrees: degrees, pivot: pivot)
            // Coordinate transforms retain a stored bond axis for repeated steps.
            let savedAxis = storedBondAxis; replaceCurrentAtoms(result.atoms, preservingConnectivity: true); storedBondAxis = savedAxis
        } catch { errorMessage = error.localizedDescription }
    }
    func saveBuildingProject() {
        do {
            let project = try buildingProject()
            let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(project)
            let panel = NSSavePanel(); panel.nameFieldStringValue = "molecule.cvproject"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            try data.write(to: url, options: .atomic)
            savedGeometryRevision = geometryRevision
        } catch { errorMessage = error.localizedDescription }
    }
    func requestXYZExport() {
        do { _ = try buildingProject().xyzText(); isExporterPresented = true }
        catch { errorMessage = error.localizedDescription }
    }
    func exportORCAGeometry() {
        do {
            let text = try buildingProject().orcaGeometryText()
            let panel = NSSavePanel(); panel.nameFieldStringValue = "geometry.inp"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            try text.write(to: url, atomically: true, encoding: .utf8)
        } catch { errorMessage = error.localizedDescription }
    }
}

@MainActor
extension WorkspaceStore {
    func generateBonds() {
        finishAtomDrag()
        guard var document, let frame = currentFrame else { return }
        do {
            let result = try GeometryEditor.generatingBonds(in: frame)
            guard result.explicitBonds != frame.explicitBonds else { return }
            checkpoint(); stopTrajectoryPlayback(); selectedModeIndex = nil; isVibrating = false
            document.frames[frameIndex] = result; self.document = document
            fragmentBoundary = nil; editedFrames.insert(frameIndex); geometryRevision += 1
        } catch { errorMessage = error.localizedDescription }
    }

    func toggleSelectedBond() {
        guard selectedAtomIndices.count == 2 else { errorMessage = "Select two atoms to create or remove their bond (Control-B)."; return }
        toggleBond(selectedAtomIndices[0], selectedAtomIndices[1])
    }
    func toggleBond(_ first: Int, _ second: Int) {
        finishAtomDrag()
        guard var document, var frame = currentFrame, first != second,
              frame.atoms.indices.contains(first), frame.atoms.indices.contains(second) else { return }
        checkpoint()
        guard let edited = try? GeometryEditor.togglingBond(in: frame, first: first, second: second) else { return }
        frame = edited
        document.frames[frameIndex] = frame; self.document = document
        fragmentBoundary = nil; editedFrames.insert(frameIndex); geometryRevision += 1
    }
}
