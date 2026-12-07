import ChemCraftCore
import ImageIO
import MetalKit
import SwiftUI
import UniformTypeIdentifiers

enum MolecularStyle: String, CaseIterable {
    case paton = "xyzrender · Paton"
    case publication = "Publication"
    case soft = "Soft spheres"
    case spaceFilling = "Large spheres"
    case sticks = "Sticks"

    var shaderStyle: Float { self == .paton ? 2 : (self == .publication ? 1 : 0) }
}

struct MolecularViewportState: Equatable {
    var center: SIMD3<Float>
    var fitScale: Float
    var yaw: Float
    var pitch: Float
    var roll: Float
    var zoom: Float
    var pan: SIMD2<Float>
    var labelOffsets: [String: CGPoint]
    var orbit = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 0, 1))
}

struct MoleculeMetalView: NSViewRepresentable {
    let frame: MoleculeFrame
    let mode: VibrationalMode?
    let isAnimating: Bool
    let amplitude: Float
    let showDisplacementVectors: Bool
    var style: MolecularStyle = .paton
    var showHydrogens = true
    var atomCaption: AtomCaption = .none
    var vibrationPlayback: VibrationPlayback? = nil
    var vibrationSpeed: Float = 0.48
    @Binding var selectedAtomIndices: [Int]
    var showMeasurementOverlay = false
    var measurementSelections: [[Int]] = []
    var draggingEnabled = false
    var dragAxis: DragAxis = .screen
    var dragScope: DragScope = .atom
    var dragTranslationStep: Float = 0.1
    var dragRotationStep: Float = 10
    var onEmptyBuilderClick: (Vector3) -> Bool = { _ in false }
    var onBondDoubleClick: (Int, Int) -> Void = { _, _ in }
    var onBuilderClick: (Int) -> Bool = { _ in false }
    var onClearSelection: () -> Void = {}
    var onManipulationSelection: (Int) -> Void = { _ in }
    var onBeginAtomDrag: (Int) -> Bool = { _ in false }
    var onDragAtomIndices: () -> [Int] = { [] }
    var onPreviewAtomDrag: (Vector3) -> Void = { _ in }
    var onFinishAtomDrag: () -> Void = {}
    var onBeginDirectGeometryDrag: (Int) -> GeometryDrag? = { _ in nil }
    var onFinishDirectGeometryDrag: (GeometryDrag, MoleculeFrame) -> Void = { _, _ in }
    var onRotationPivot: () -> Vector3 = { .zero }
    var onRotationBondAxis: () -> Vector3? = { nil }
    var onPreviewAtomRotation: (Vector3, Float) -> Void = { _, _ in }
    var onRenderingFailure: (String) -> Void = { _ in }
    var documentID: UUID? = nil
    var viewportEpoch = 0
    var viewportState: MolecularViewportState? = nil
    var onSaveViewportState: (MolecularViewportState) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeNSView(context: Context) -> MolecularMTKView {
        let view = MolecularMTKView()
        view.onAtomClick = { [weak view] index, extendSelection in
            view?.preservePlacementCamera = true
            if context.coordinator.parent.onBuilderClick(index) { return }
            view?.preservePlacementCamera = false
            if context.coordinator.parent.draggingEnabled { context.coordinator.parent.onManipulationSelection(index) }
            else { context.coordinator.selectAtom(index, extendSelection: extendSelection) }
        }
        view.onBondDoubleClick = { context.coordinator.parent.onBondDoubleClick($0, $1) }
        view.onEmptyClick = { [weak view] location in
            view?.preservePlacementCamera = true
            if !context.coordinator.parent.onEmptyBuilderClick(location) { view?.preservePlacementCamera = false }
        }
        view.onClearSelection = { context.coordinator.parent.selectedAtomIndices = []; context.coordinator.parent.onClearSelection() }
        view.onBeginAtomDrag = { context.coordinator.parent.onBeginAtomDrag($0) }
        view.onDragAtomIndices = { context.coordinator.parent.onDragAtomIndices() }
        view.onPreviewAtomDrag = { context.coordinator.parent.onPreviewAtomDrag($0) }
        view.onFinishAtomDrag = { context.coordinator.parent.onFinishAtomDrag() }
        view.onBeginDirectGeometryDrag = { context.coordinator.parent.onBeginDirectGeometryDrag($0) }
        view.onFinishDirectGeometryDrag = { context.coordinator.parent.onFinishDirectGeometryDrag($0, $1) }
        view.onRotationPivot = { context.coordinator.parent.onRotationPivot() }
        view.onRotationBondAxis = { context.coordinator.parent.onRotationBondAxis() }
        view.onPreviewAtomRotation = { context.coordinator.parent.onPreviewAtomRotation($0, $1) }
        view.onRenderingFailure = { error in context.coordinator.parent.onRenderingFailure(error) }
        if let failure = view.renderingFailure { DispatchQueue.main.async { context.coordinator.parent.onRenderingFailure(failure) } }
        return view
    }

    func updateNSView(_ view: MolecularMTKView, context: Context) {
        let switched = context.coordinator.parent.documentID != documentID || context.coordinator.parent.viewportEpoch != viewportEpoch
        if switched { context.coordinator.parent.onSaveViewportState(view.captureViewportState()) }
        context.coordinator.parent = self
        view.showMeasurementOverlay = showMeasurementOverlay
        view.measurementSelections = measurementSelections
        view.draggingEnabled = draggingEnabled
        view.dragAxis = dragAxis
        view.dragScope = dragScope
        view.dragTranslationStep = dragTranslationStep
        view.dragRotationStep = dragRotationStep
        view.scene = RenderScene(
            atoms: frame.atoms,
            bonds: frame.explicitBonds ?? context.coordinator.bonds(for: frame.atoms),
            displacements: mode?.displacements ?? [],
            amplitude: amplitude,
            animate: isAnimating && mode != nil,
            showDisplacementVectors: showDisplacementVectors && mode != nil,
            selectedAtomIndices: selectedAtomIndices,
            style: style,
            showHydrogens: showHydrogens, atomCaption: atomCaption, vibrationSpeed: vibrationSpeed,
            geometryID: frame.id, vibrationPlayback: vibrationPlayback
        )
        if switched || !context.coordinator.restoredViewport {
            view.resetDocumentViewport()
            if let viewportState { view.restoreViewportState(viewportState) }
            context.coordinator.restoredViewport = true
        }
    }
    static func dismantleNSView(_ view: MolecularMTKView, coordinator: Coordinator) {
        coordinator.parent.onSaveViewportState(view.captureViewportState())
        view.releaseDetachedResources()
        coordinator.releaseCachedScene()
    }

    final class Coordinator {
        var parent: MoleculeMetalView
        var restoredViewport = false
        private var bondedAtoms: [Atom] = []
        private var cachedBonds: [Bond] = []
        func releaseCachedScene() {
            bondedAtoms = []; cachedBonds = []
            parent = MoleculeMetalView(frame: MoleculeFrame(id: 0, atoms: []), mode: nil, isAnimating: false, amplitude: 0, showDisplacementVectors: false, selectedAtomIndices: .constant([]))
        }
        func bonds(for atoms: [Atom]) -> [Bond] {
            if atoms != bondedAtoms { bondedAtoms = atoms; cachedBonds = BondBuilder.inferBonds(atoms: atoms) }
            return cachedBonds
        }

        init(parent: MoleculeMetalView) {
            self.parent = parent
        }

        func selectAtom(_ index: Int, extendSelection: Bool) {
            if let position = parent.selectedAtomIndices.firstIndex(of: index) {
                parent.selectedAtomIndices.remove(at: position)
            } else {
                parent.selectedAtomIndices.append(index)
            }
        }
    }
}

struct RenderScene {
    var atoms: [Atom]
    var bonds: [Bond]
    var displacements: [Vector3]
    var amplitude: Float
    var animate: Bool
    var showDisplacementVectors: Bool
    var selectedAtomIndices: [Int]
    var style: MolecularStyle = .paton
    var showHydrogens = true
    var atomCaption: AtomCaption = .none
    var vibrationSpeed: Float = 0.48
    var geometryID: Int = 0
    var vibrationPlayback: VibrationPlayback? = nil

    // Export renderers clear selection highlighting but preserve its H visibility.
    var preservedHydrogenIndices: [Int] = []

    /// Selection keeps reaction hydrogens visible with the global H display off.
    func isAtomVisible(_ index: Int) -> Bool {
        atoms.indices.contains(index) && (showHydrogens || atoms[index].element != "H" || selectedAtomIndices.contains(index) || preservedHydrogenIndices.contains(index))
    }
}

private struct MetalVertex {
    var position: SIMD3<Float>
    var color: SIMD4<Float>
    var normal: SIMD3<Float>
}

private struct MetalInstance {
    var origin: SIMD4<Float>
    var x: SIMD4<Float>
    var y: SIMD4<Float>
    var z: SIMD4<Float>
    var color: SIMD4<Float>
}

private struct MetalUniforms {
    var modelViewProjection: simd_float4x4
    var normalMatrix: simd_float4x4
    var style: SIMD4<Float>
}

final class MolecularMTKView: MTKView, MTKViewDelegate {
    var scene = RenderScene(
        atoms: [], bonds: [], displacements: [], amplitude: 0.6,
        animate: false, showDisplacementVectors: false, selectedAtomIndices: []
    ) {
        didSet {
            if scene.atoms.count != oldValue.atoms.count { measurementOffsets.removeAll() }
            if directDrag != nil && (!draggingEnabled || scene.geometryID != oldValue.geometryID || scene.atoms != oldValue.atoms) {
                directDrag = nil
            }
            if !atomDragActive && directDrag == nil { dragPreviewPositions = nil }
            if atomDragActive && (scene.selectedAtomIndices.isEmpty || !draggingEnabled || scene.geometryID != oldValue.geometryID) {
                atomDragActive = false; dragPreviewPositions = nil
            }
            if scene.atoms != oldValue.atoms || scene.displacements != oldValue.displacements {
                animationElapsed = 0; animationStart = CACurrentMediaTime()
            } else if oldValue.animate && !scene.animate {
                animationElapsed = CACurrentMediaTime() - animationStart
            } else if !oldValue.animate && scene.animate {
                animationStart = CACurrentMediaTime() - animationElapsed
            }
            let preservingInsertion = preservePlacementCamera && scene.geometryID == oldValue.geometryID
            if preservingInsertion && scene.atoms != oldValue.atoms {
                rebaseOrbitCenter()
            } else if !preservingInsertion && (oldValue.atoms.isEmpty || scene.geometryID != oldValue.geometryID || scene.atoms.count != oldValue.atoms.count || scene.style != oldValue.style) {
                recalculateBounds()
            }
            if scene.atoms != oldValue.atoms || scene.geometryID != oldValue.geometryID { preservePlacementCamera = false }
            enableSetNeedsDisplay = !scene.animate && !atomDragActive
            isPaused = !scene.animate && !atomDragActive
            setNeedsDisplay(bounds)
        }
    }

    private(set) var shaderBundlePath: String?
    private(set) var renderingFailure: String?
    private(set) var completedFrameCount = 0
    var onRenderingFailure: ((String) -> Void)?
    var renderingReady: Bool { commandQueue != nil && atomPipeline != nil && bondPipeline != nil && sphereMesh != nil && cylinderMesh != nil }
    private var commandQueue: MTLCommandQueue!
    private var atomPipeline: MTLRenderPipelineState!
    private var bondPipeline: MTLRenderPipelineState!
    let measurementOverlay = MeasurementOverlayView()
    var showMeasurementOverlay = false
    var measurementSelections: [[Int]] = []
    private var measurementOffsets: [String: CGPoint] = [:]
    private func measurementKey(_ indices: [Int]) -> String { "\(scene.geometryID):" + measurementIdentity(indices) }
    private var sphereMesh: MTLBuffer?
    private var cylinderMesh: MTLBuffer?
    private var sphereVertexCount = 0
    private var cylinderVertexCount = 0
    private(set) var meshBuildCount = 0
    private var depthState: MTLDepthStencilState?
    var animationRotation: simd_quatf?
    private var cameraObserver: NSObjectProtocol?
    private var activationObservers: [NSObjectProtocol] = []
    private var activationRedrawPending = false
    private var center = SIMD3<Float>(repeating: 0)
    private var animationStart = CACurrentMediaTime()
    private var animationElapsed: Double = 0
    private var fitScale: Float = 0.12
    private var depthLimit: Float = 100
    var preservePlacementCamera = false
    private var orbit = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 0, 1))
    private var roll: Float = 0
    private var yaw: Float = 0.45
    private var pitch: Float = -0.30
    private var zoom: Float = 1
    private var pan = SIMD2<Float>(repeating: 0)
    var draggingEnabled = false
    var dragAxis: DragAxis = .screen
    var dragScope: DragScope = .atom
    var dragTranslationStep: Float = 0.1
    var dragRotationStep: Float = 10
    var onBeginDirectGeometryDrag: ((Int) -> GeometryDrag?)?
    var onFinishDirectGeometryDrag: ((GeometryDrag, MoleculeFrame) -> Void)?
    private struct DirectDragSession {
        let drag: GeometryDrag
        var pointerBase: MoleculeFrame
        var frame: MoleculeFrame
        var anchor: CGPoint
    }
    private var directDrag: DirectDragSession?
    private var heldLeftAtom: Int?
    private var attemptedDirectDrag = false
    var onClearSelection: (() -> Void)?
    var onBeginAtomDrag: ((Int) -> Bool)?
    var onDragAtomIndices: (() -> [Int])?
    private var dragBasePositions: [SIMD3<Float>] = []
    private var dragPreviewPositions: [SIMD3<Float>]?
    private var activeDragIndices: [Int] = []
    private var pendingDragDelta = Vector3.zero
    var onPreviewAtomDrag: ((Vector3) -> Void)?
    var onFinishAtomDrag: (() -> Void)?
    var onRotationPivot: (() -> Vector3)?
    var onRotationBondAxis: (() -> Vector3?)?
    var onPreviewAtomRotation: ((Vector3, Float) -> Void)?
    private var rotatingAtoms = false
    private var rotationRequested = false
    private var translationRequested = false
    private var rotationAxis = Vector3.zero
    private var rotationDegrees: Float = 0
    private var rotationCenter = Vector3.zero
    private var pressedAtom: Int?
    private var atomDragActive = false
    private var dragAttempted = false
    private var dragUnitsPerPoint: Float = 1
    private var dragInverseRotation = matrix_identity_float4x4
    private var previousMouse = CGPoint.zero
    private var mouseDownPoint = CGPoint.zero
    private var didDrag = false
    var onBondDoubleClick: ((Int, Int) -> Void)?
    var onAtomClick: ((Int, Bool) -> Void)?
    var onEmptyClick: ((Vector3) -> Void)?

    init() {
        let metalDevice = MTLCreateSystemDefaultDevice()
        super.init(frame: .zero, device: metalDevice)
        guard let device = metalDevice else { renderingFailure = "Metal is unavailable on this Mac."; return }
        colorPixelFormat = .bgra8Unorm_srgb
        clearColor = MTLClearColor(red: 1, green: 1, blue: 1, alpha: 1)
        depthStencilPixelFormat = .depth32Float
        sampleCount = device.supportsTextureSampleCount(4) ? 4 : 1
        let depth = MTLDepthStencilDescriptor()
        depth.depthCompareFunction = .less
        depth.isDepthWriteEnabled = true
        depthState = device.makeDepthStencilState(descriptor: depth)
        preferredFramesPerSecond = 120
        enableSetNeedsDisplay = true
        isPaused = true
        commandQueue = device.makeCommandQueue()
        buildPipelines(device: device)
        buildMeshes(device: device)
        delegate = self
        measurementOverlay.frame = bounds
        measurementOverlay.autoresizingMask = [.width, .height]
        addSubview(measurementOverlay)
        measurementOverlay.onMoveLabel = { [weak self] annotation in
            guard let self else { return }
            self.measurementOffsets[self.measurementKey(annotation.atomIndices)] = annotation.labelOffset
            self.setNeedsDisplay(self.bounds)
        }
        cameraObserver = NotificationCenter.default.addObserver(forName: .init("ChemViewerViewportAction"), object: nil, queue: .main) { [weak self] note in
            guard let self, self.window != nil, let action = note.object as? String else { return }
            switch action {
            case "reset": self.recalculateBounds(); self.yaw = 0.45; self.pitch = -0.30; self.roll = 0; self.orbit = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 0, 1)); self.zoom = 1; self.pan = .zero
            case "front": self.recalculateBounds(); self.yaw = 0; self.pitch = 0; self.roll = 0; self.orbit = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 0, 1)); self.zoom = 1; self.pan = .zero
            case "left", "yPlus": self.rotateCamera(axis: SIMD3(0, 1, 0), radians: .pi / 12)
            case "right", "yMinus": self.rotateCamera(axis: SIMD3(0, 1, 0), radians: -.pi / 12)
            case "up", "xPlus": self.rotateCamera(axis: SIMD3(1, 0, 0), radians: .pi / 12)
            case "down", "xMinus": self.rotateCamera(axis: SIMD3(1, 0, 0), radians: -.pi / 12)
            case "rollLeft", "zPlus": self.rotateCamera(axis: SIMD3(0, 0, 1), radians: .pi / 12)
            case "rollRight", "zMinus": self.rotateCamera(axis: SIMD3(0, 0, 1), radians: -.pi / 12)
            case "panUp": self.pan.y += 0.08
            case "panDown": self.pan.y -= 0.08
            case "in": self.zoomBy(factor: 1.2, at: CGPoint(x: self.bounds.midX, y: self.bounds.midY))
            case "out": self.zoomBy(factor: 1 / 1.2, at: CGPoint(x: self.bounds.midX, y: self.bounds.midY))
            case "resetLabel":
                self.measurementOffsets.removeValue(forKey: self.measurementKey(self.scene.selectedAtomIndices))
            default: break
            }
            self.setNeedsDisplay(self.bounds)
        }
    }

    deinit {
        if let cameraObserver { NotificationCenter.default.removeObserver(cameraObserver) }
        for observer in activationObservers { NotificationCenter.default.removeObserver(observer) }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        for observer in activationObservers { NotificationCenter.default.removeObserver(observer) }
        activationObservers.removeAll()
        guard let window else { return }
        let center = NotificationCenter.default
        activationObservers.append(center.addObserver(forName: NSApplication.didBecomeActiveNotification, object: NSApp, queue: .main) { [weak self] _ in
            self?.requestActivationRedraw()
        })
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.didChangeOcclusionStateNotification,
                     NSWindow.didDeminiaturizeNotification] {
            activationObservers.append(center.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                self?.requestActivationRedraw()
            })
        }
        requestActivationRedraw()
    }

    private func requestActivationRedraw() {
        guard !activationRedrawPending else { return }
        activationRedrawPending = true
        // AppKit can still be updating the window/layer during activation.
        // Coalesce notifications and acquire the next drawable on the next turn.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.activationRedrawPending = false
            guard self.renderingReady, let window = self.window, window.isVisible,
                  !window.isMiniaturized, window.occlusionState.contains(.visible),
                  !self.isHiddenOrHasHiddenAncestor else { return }
            // Static scenes have no display timer to recover a missed redraw.
            // Refresh the size-dependent targets and explicitly submit one frame;
            // retain continuous rendering for vibrations and coordinate dragging.
            self.releaseDrawables()
            let continuous = self.scene.animate || self.atomDragActive
            self.enableSetNeedsDisplay = !continuous
            self.isPaused = !continuous
            self.setNeedsDisplay(self.bounds)
            self.draw()
        }
    }

    func capture(to url: URL) {
        do {
            try exportPNG(to: url, width: Int(drawableSize.width), height: Int(drawableSize.height), dpi: 72)
        } catch {
            onRenderingFailure?(error.localizedDescription)
        }
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }

    private func buildPipelines(device: MTLDevice) {
        let shaderBundle = ChemistryResources.bundle
        shaderBundlePath = shaderBundle.bundlePath
        let library: MTLLibrary?
        if let compiledLibrary = try? device.makeDefaultLibrary(bundle: shaderBundle) {
            library = compiledLibrary
        } else if let sourceURL = shaderBundle.url(forResource: "MoleculeShaders", withExtension: "metal"),
                  let source = try? String(contentsOf: sourceURL, encoding: .utf8) {
            library = try? device.makeLibrary(source: source, options: nil)
        } else {
            library = nil
        }
        guard let library else { renderingFailure = "Could not load or compile ChemViewer’s bundled Metal shaders."; return }

        let atomDescriptor = MTLRenderPipelineDescriptor()
        atomDescriptor.label = "Atom impostors"
        atomDescriptor.vertexFunction = library.makeFunction(name: "atomVertex")
        atomDescriptor.fragmentFunction = library.makeFunction(name: "atomFragment")
        atomDescriptor.colorAttachments[0].pixelFormat = colorPixelFormat
        atomDescriptor.depthAttachmentPixelFormat = depthStencilPixelFormat
        atomDescriptor.rasterSampleCount = sampleCount
        atomPipeline = try? device.makeRenderPipelineState(descriptor: atomDescriptor)

        let bondDescriptor = MTLRenderPipelineDescriptor()
        bondDescriptor.label = "Bond lines"
        bondDescriptor.vertexFunction = library.makeFunction(name: "bondVertex")
        bondDescriptor.fragmentFunction = library.makeFunction(name: "bondFragment")
        bondDescriptor.colorAttachments[0].pixelFormat = colorPixelFormat
        bondDescriptor.depthAttachmentPixelFormat = depthStencilPixelFormat
        bondDescriptor.rasterSampleCount = sampleCount
        bondPipeline = try? device.makeRenderPipelineState(descriptor: bondDescriptor)
        if atomPipeline == nil || bondPipeline == nil { renderingFailure = "Could not create ChemViewer’s Metal render pipelines." }
    }

    private func buildMeshes(device: MTLDevice) {
        var sphere: [MetalVertex] = [], cylinder: [MetalVertex] = []
        appendSphere(at: .zero, radius: 1, color: SIMD4(1, 1, 1, 1), into: &sphere)
        appendCylinder(from: .zero, to: SIMD3(0, 0, 1), radius: 1, color: SIMD4(1, 1, 1, 1), into: &cylinder)
        sphereMesh = device.makeBuffer(bytes: sphere, length: MemoryLayout<MetalVertex>.stride * sphere.count)
        cylinderMesh = device.makeBuffer(bytes: cylinder, length: MemoryLayout<MetalVertex>.stride * cylinder.count)
        sphereVertexCount = sphere.count; cylinderVertexCount = cylinder.count; meshBuildCount += 1
    }

    /// Move the orbit pivot to the structure without moving its rendered pixels.
    private func rebaseOrbitCenter() {
        guard !scene.atoms.isEmpty else { return }
        let next = scene.atoms.reduce(SIMD3<Float>(repeating: 0)) { $0 + SIMD3($1.position.x, $1.position.y, $1.position.z) } / Float(scene.atoms.count)
        let delta = next - center
        let rotated = cameraRotation() * SIMD4(delta.x, delta.y, delta.z, 0)
        let aspect = max(Float(bounds.width), 1) / max(Float(bounds.height), 1)
        let scale = fitScale * zoom * min(1, aspect)
        pan.x += rotated.x * scale / aspect
        pan.y += rotated.y * scale
        center = next
    }

    func releaseDetachedResources() {
        for observer in activationObservers { NotificationCenter.default.removeObserver(observer) }
        activationObservers.removeAll()
        delegate = nil; isPaused = true; enableSetNeedsDisplay = false
        scene = RenderScene(atoms: [], bonds: [], displacements: [], amplitude: 0, animate: false, showDisplacementVectors: false, selectedAtomIndices: [])
        sphereMesh = nil; cylinderMesh = nil; commandQueue = nil
        atomPipeline = nil; bondPipeline = nil; depthState = nil
        releaseDrawables()
    }
    func captureViewportState() -> MolecularViewportState {
        MolecularViewportState(center: center, fitScale: fitScale, yaw: yaw, pitch: pitch, roll: roll, zoom: zoom, pan: pan, labelOffsets: measurementOffsets, orbit: orbit)
    }
    func restoreViewportState(_ state: MolecularViewportState) {
        center = state.center; fitScale = state.fitScale; yaw = state.yaw; pitch = state.pitch
        roll = state.roll; orbit = state.orbit; zoom = state.zoom; pan = state.pan; measurementOffsets = state.labelOffsets
        setNeedsDisplay(bounds)
    }
    func resetDocumentViewport() {
        directDrag = nil; heldLeftAtom = nil; dragPreviewPositions = nil
        orbit = simd_quatf(angle: 0, axis: SIMD3<Float>(0, 0, 1))
        yaw = 0.45; pitch = -0.30; roll = 0; zoom = 1; pan = .zero
        measurementOffsets.removeAll(); recalculateBounds(); setNeedsDisplay(bounds)
    }

    private func recalculateBounds() {
        guard !scene.atoms.isEmpty else { center = .zero; fitScale = 0.12; return }
        let sum = scene.atoms.reduce(SIMD3<Float>(repeating: 0)) {
            $0 + SIMD3($1.position.x, $1.position.y, $1.position.z)
        }
        center = sum / Float(scene.atoms.count)
        let maximum = scene.atoms.map {
            simd_length(SIMD3($0.position.x, $0.position.y, $0.position.z) - center)
        }.max() ?? 1
        let margin = scene.atoms.map(atomRadius).max() ?? 0.4
        fitScale = 0.88 / max(maximum + margin, 0.8)
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard renderingReady,
              let drawable = currentDrawable,
              let pass = currentRenderPassDescriptor,
              let commandBuffer = commandQueue?.makeCommandBuffer(),
              let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: pass),
              atomPipeline != nil,
              bondPipeline != nil else { return }

        let positions = displacedPositions()
        measurementOverlay.captions = captionAnnotations(positions: positions, size: bounds.size)
        measurementOverlay.annotations = liveMeasurementAnnotations(positions: positions, size: bounds.size, rememberOffsets: true)
        encodeMolecule(encoder, positions: positions, size: drawableSize)
        commandBuffer.present(drawable)
        commandBuffer.addCompletedHandler { [weak self] buffer in
            let failure = buffer.error?.localizedDescription
            let completed = buffer.status == .completed
            DispatchQueue.main.async {
                if completed { self?.completedFrameCount += 1 }
                else if let failure { self?.renderingFailure = failure; self?.onRenderingFailure?(failure) }
            }
        }
        commandBuffer.commit()
    }

    private func liveMeasurementAnnotations(positions: [SIMD3<Float>], size: CGSize, rememberOffsets: Bool) -> [MeasurementAnnotation] {
        let overlayBounds = CGRect(origin: .zero, size: size)
        var selections = measurementSelections
        if showMeasurementOverlay && !selections.contains(where: { measurementIdentity($0) == measurementIdentity(scene.selectedAtomIndices) }) { selections.insert(scene.selectedAtomIndices, at: 0) }
        var annotations: [MeasurementAnnotation] = []
        for indices in selections {
            guard var annotation = MeasurementAnnotation.make(positions: positions, indices: indices, project: { self.projectPosition(positions[$0], size: size) }) else { continue }
            let key = measurementKey(indices)
            annotation.labelOffset = measurementOffsets[key] ?? .zero
            if annotation.labelOffset == .zero && annotations.contains(where: { $0.labelRect(in: overlayBounds).insetBy(dx: -3, dy: -3).intersects(annotation.labelRect(in: overlayBounds)) }) {
                for row in 1...16 {
                    let direction: CGFloat = row % 2 == 1 ? 1 : -1
                    annotation.labelOffset.y = direction * CGFloat((row + 1) / 2) * (annotation.labelRect(in: overlayBounds).height + 8) / max(size.height, 1)
                    if !annotations.contains(where: { $0.labelRect(in: overlayBounds).insetBy(dx: -3, dy: -3).intersects(annotation.labelRect(in: overlayBounds)) }) { break }
                }
                if rememberOffsets { measurementOffsets[key] = annotation.labelOffset }
            }
            annotations.append(annotation)
        }
        return annotations
    }

    private func encodeMolecule(_ encoder: MTLRenderCommandEncoder, positions: [SIMD3<Float>], size: CGSize) {
        // Distance-independent shading in the viewer and all exports.
        var atomInstances: [MetalInstance] = []
        atomInstances.reserveCapacity(scene.atoms.count)
        let selected = Set(scene.selectedAtomIndices)
        for (index, atom) in scene.atoms.enumerated() where scene.isAtomVisible(index) {
            let base = ElementTable.color(for: atom.element)
            // xyzrender paton-inspired pale C/H/N palette; all source atoms stay visible.
            var color = SIMD4<Float>(base.0, base.1, base.2, 1)
            if atom.element == "C" { color = scene.style == .publication ? SIMD4(0.667, 0.667, 0.667, 1) : SIMD4(217.0/255, 217.0/255, 217.0/255, 1) }
            if atom.element == "H" { color = SIMD4(250.0/255, 250.0/255, 250.0/255, 1) }
            if atom.element == "N" && scene.style != .publication { color = SIMD4(127.0/255, 127.0/255, 191.0/255, 1) }
            if scene.style == .paton { color = PatonAppearance.color(for: atom.element) }
            if selected.contains(index) { color = SIMD4(1, 0.68, 0.12, 1) }
            for channel in 0..<3 {
                let c = color[channel]
                color[channel] = c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            color.w = 0
            let radius = atomRadius(atom)
            atomInstances.append(MetalInstance(origin: SIMD4(positions[index], 1), x: SIMD4(radius, 0, 0, 0), y: SIMD4(0, radius, 0, 0), z: SIMD4(0, 0, radius, 0), color: color))
        }
        var bondInstances: [MetalInstance] = []
        let bondColor = (scene.style == .publication || scene.style == .paton) ? SIMD4<Float>(0.008, 0.008, 0.008, 1) : SIMD4<Float>(0.08, 0.08, 0.08, 1)
        for bond in scene.bonds where scene.style != .spaceFilling && positions.indices.contains(bond.first) && positions.indices.contains(bond.second) {
            if !scene.isAtomVisible(bond.first) || !scene.isAtomVisible(bond.second) { continue }
            var color = bondColor; color.w = 0
            appendCylinderInstance(from: positions[bond.first], to: positions[bond.second], radius: scene.style == .paton ? 0.07894737 : 0.085, color: color, into: &bondInstances)
        }
        if scene.showDisplacementVectors {
            // Instance alpha is the Paton whitening mask, not transparency. A value of 1
            // turns arrows white; keep it zero and use saturated dark violet.
            let vectorColor = SIMD4<Float>(0.12, 0.015, 0.32, 0)
            for index in scene.atoms.indices where scene.displacements.indices.contains(index) && scene.isAtomVisible(index) {
                let origin = SIMD3(
                    scene.atoms[index].position.x,
                    scene.atoms[index].position.y,
                    scene.atoms[index].position.z
                )
                let displacement = scene.displacements[index]
                let delta = SIMD3(displacement.x, displacement.y, displacement.z) * scene.amplitude * 5
                let magnitude = simd_length(delta)
                guard magnitude > 1e-6 else { continue }
                let tip = origin + delta
                appendLine(from: origin, to: tip, color: vectorColor, into: &bondInstances)

                let direction = delta / magnitude
                let reference = abs(direction.z) < 0.9 ? SIMD3<Float>(0, 0, 1) : SIMD3<Float>(0, 1, 0)
                let side = simd_normalize(simd_cross(direction, reference))
                let headLength = min(magnitude * 0.28, 0.18 / max(fitScale, 0.01))
                let headWidth = headLength * 0.45
                let base = tip - direction * headLength
                appendLine(from: tip, to: base + side * headWidth, color: vectorColor, into: &bondInstances)
                appendLine(from: tip, to: base - side * headWidth, color: vectorColor, into: &bondInstances)
            }
        }

        var uniforms = MetalUniforms(modelViewProjection: makeMVP(size: size), normalMatrix: cameraRotation(), style: SIMD4(scene.style.shaderStyle, 0, 0, 0))
        encoder.setDepthStencilState(depthState)
        if !bondInstances.isEmpty, let mesh = cylinderMesh,
           let buffer = device?.makeBuffer(bytes: bondInstances, length: MemoryLayout<MetalInstance>.stride * bondInstances.count) {
            encoder.setRenderPipelineState(bondPipeline)
            encoder.setVertexBuffer(mesh, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<MetalUniforms>.stride, index: 1)
            encoder.setVertexBuffer(buffer, offset: 0, index: 2)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: cylinderVertexCount, instanceCount: bondInstances.count)
        }
        if !atomInstances.isEmpty, let mesh = sphereMesh,
           let buffer = device?.makeBuffer(bytes: atomInstances, length: MemoryLayout<MetalInstance>.stride * atomInstances.count) {
            encoder.setRenderPipelineState(atomPipeline)
            encoder.setVertexBuffer(mesh, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<MetalUniforms>.stride, index: 1)
            encoder.setVertexBuffer(buffer, offset: 0, index: 2)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: sphereVertexCount, instanceCount: atomInstances.count)
        }
        encoder.endEncoding()
    }

    /// Separate render targets: GIF creation never changes the visible scene or playback.
    func animationRenderer(frames: [MoleculeFrame], amplitude: Float = 0, displacements: [Vector3] = [], style: MolecularStyle? = nil, fixedFrameWidth: Float? = nil) -> MolecularMTKView {
        let renderer = MolecularMTKView()
        renderer.scene = scene
        if let style { renderer.scene.style = style }
        renderer.measurementOffsets = measurementOffsets
        renderer.scene.animate = false
        renderer.scene.preservedHydrogenIndices = Array(Set(scene.preservedHydrogenIndices + scene.selectedAtomIndices.filter { scene.atoms.indices.contains($0) && scene.atoms[$0].element == "H" }))
        renderer.scene.selectedAtomIndices = []
        renderer.scene.showDisplacementVectors = false
        renderer.yaw = yaw; renderer.pitch = pitch; renderer.roll = roll; renderer.orbit = orbit
        let points = frames.flatMap { frame in frame.atoms.enumerated().flatMap { i, atom -> [SIMD3<Float>] in
            let p = SIMD3(atom.position.x, atom.position.y, atom.position.z)
            guard displacements.indices.contains(i) else { return [p] }
            let d = displacements[i]; let delta = SIMD3(d.x, d.y, d.z) * amplitude
            return [p - delta, p + delta]
        } }
        if let first = points.first {
            var low = first, high = first
            for p in points { low = simd_min(low, p); high = simd_max(high, p) }
            renderer.center = (low + high) / 2
            let radius = points.map { simd_length($0 - renderer.center) }.max() ?? 1
            let margin = frames.flatMap(\.atoms).map(renderer.atomRadius).max() ?? 0.5
            let extent = max(radius + margin, 0.8)
            if let fixedFrameWidth {
                // A square image spans [-1, 1] in orthographic view coordinates.
                renderer.fitScale = 2 / fixedFrameWidth
                renderer.depthLimit = max(100, extent * renderer.fitScale + 1)
            } else {
                renderer.fitScale = 0.88 / extent
            }
        }
        return renderer
    }

    func renderAnimationFrame(_ frame: MoleculeFrame, positions: [SIMD3<Float>], size: Int, measurementIndices: [Int] = [], measurementSelections: [[Int]] = [], transparentBackground: Bool = false) throws -> CGImage {
        guard (128...2048).contains(size), positions.count == frame.atoms.count else {
            throw AnimationExportError.message("The GIF frame is invalid.")
        }
        // Assign fields directly to retain the fixed camera fitted across the entire animation.
        // scene didSet may refit for a changed atom count, so restore framing afterward.
        let fixedCenter = center, fixedScale = fitScale
        scene.atoms = frame.atoms; scene.bonds = frame.bonds
        center = fixedCenter; fitScale = fixedScale
        let overlaySize = CGSize(width: min(size, 640), height: min(size, 640))
        let selections = measurementSelections + (measurementIndices.isEmpty ? [] : [measurementIndices])
        let annotations = selections.compactMap { animationAnnotation(positions: positions, indices: $0, size: Int(overlaySize.width)) }
        if annotations.count != selections.count {
            throw AnimationExportError.message("The selected measurement is undefined in a frame (coincident atoms or a collinear dihedral). Export without the label or choose different atoms.")
        }
        return try renderExportImage(positions: positions, width: size, height: size, overlaySize: overlaySize, annotations: annotations, transparentBackground: transparentBackground)
    }

    func exportPNG(to url: URL, width: Int, height: Int, dpi: Int) throws {
        guard (1...4096).contains(width), (1...4096).contains(height), (1...1200).contains(dpi),
              !scene.atoms.isEmpty else {
            throw AnimationExportError.message("Choose a molecule, dimensions up to 4096 pixels, and a DPI between 1 and 1200.")
        }
        let positions = displacedPositions()
        let overlayScale = min(CGFloat(width), CGFloat(height)) / max(1, min(bounds.width, bounds.height))
        let overlaySize = CGSize(width: CGFloat(width) / overlayScale, height: CGFloat(height) / overlayScale)
        let annotations = liveMeasurementAnnotations(positions: positions, size: overlaySize, rememberOffsets: false)
        let image = try renderExportImage(positions: positions, width: width, height: height, overlaySize: overlaySize, annotations: annotations, transparentBackground: false)
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
            throw AnimationExportError.message("Cannot create a PNG encoder.")
        }
        CGImageDestinationAddImage(destination, image, [kCGImagePropertyDPIWidth: dpi, kCGImagePropertyDPIHeight: dpi] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else {
            throw AnimationExportError.message("Cannot encode the PNG image.")
        }
        try (data as Data).write(to: url, options: .atomic)
    }

    private func renderExportImage(positions: [SIMD3<Float>], width: Int, height: Int, overlaySize: CGSize, annotations: [MeasurementAnnotation], transparentBackground: Bool) throws -> CGImage {
        guard renderingReady, positions.count == scene.atoms.count, let device,
              let command = commandQueue.makeCommandBuffer() else {
            throw AnimationExportError.message("The Metal renderer is unavailable or the structure is invalid.")
        }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: colorPixelFormat, width: width, height: height, mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]; descriptor.storageMode = .private
        guard let color = device.makeTexture(descriptor: descriptor) else { throw AnimationExportError.message("Cannot allocate export render texture.") }
        descriptor.textureType = sampleCount > 1 ? .type2DMultisample : .type2D
        descriptor.sampleCount = sampleCount
        let multisample = sampleCount > 1 ? device.makeTexture(descriptor: descriptor) : nil
        guard sampleCount == 1 || multisample != nil else {
            throw AnimationExportError.message("Cannot allocate the antialiased export texture.")
        }
        descriptor.pixelFormat = depthStencilPixelFormat; descriptor.usage = .renderTarget
        guard let depth = device.makeTexture(descriptor: descriptor) else { throw AnimationExportError.message("Cannot allocate export depth texture.") }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = multisample ?? color
        pass.colorAttachments[0].resolveTexture = multisample == nil ? nil : color
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = multisample == nil ? .store : .multisampleResolve
        pass.colorAttachments[0].clearColor = transparentBackground ? MTLClearColorMake(0, 0, 0, 0) : MTLClearColorMake(1, 1, 1, 1)
        pass.depthAttachment.texture = depth; pass.depthAttachment.loadAction = .clear; pass.depthAttachment.clearDepth = 1
        guard let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { throw AnimationExportError.message("Cannot encode export frame.") }
        encodeMolecule(encoder, positions: positions, size: CGSize(width: width, height: height))
        let rowBytes = ((width * 4 + 255) / 256) * 256
        guard let buffer = device.makeBuffer(length: rowBytes * height, options: .storageModeShared),
              let blit = command.makeBlitCommandEncoder() else { throw AnimationExportError.message("Cannot read export frame.") }
        blit.copy(from: color, sourceSlice: 0, sourceLevel: 0, sourceOrigin: .init(), sourceSize: .init(width: width, height: height, depth: 1), to: buffer, destinationOffset: 0, destinationBytesPerRow: rowBytes, destinationBytesPerImage: rowBytes * height)
        blit.endEncoding(); command.commit(); command.waitUntilCompleted()
        if let error = command.error { throw error }
        let source = buffer.contents().assumingMemoryBound(to: UInt8.self)
        var rgba = Data(count: rowBytes * height)
        rgba.withUnsafeMutableBytes { raw in
            let target = raw.bindMemory(to: UInt8.self)
            for i in stride(from: 0, to: rowBytes * height, by: 4) {
                let alpha = transparentBackground ? source[i + 3] : 255
                target[i + 3] = alpha
                for channel in 0..<3 {
                    let component = source[i + 2 - channel]
                    if alpha == 0 { target[i + channel] = 0 }
                    else if alpha == 255 { target[i + channel] = component }
                    else {
                        // MSAA coverage is premultiplied in linear space before sRGB encoding.
                        let encoded = Float(component) / 255
                        let linear = encoded <= 0.04045 ? encoded / 12.92 : pow((encoded + 0.055) / 1.055, 2.4)
                        let straight = min(1, linear / (Float(alpha) / 255))
                        let color = straight <= 0.0031308 ? straight * 12.92 : 1.055 * pow(straight, 1 / 2.4) - 0.055
                        target[i + channel] = UInt8(clamping: Int((color * 255).rounded()))
                    }
                }
            }
        }
        guard let provider = CGDataProvider(data: rgba as CFData),
              let image = CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: rowBytes, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { throw AnimationExportError.message("Cannot create export image.") }
        let captions = captionAnnotations(positions: positions, size: overlaySize)
        guard !annotations.isEmpty || !captions.isEmpty else { return image }
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: width * 4, bitsPerPixel: 32),
              let context = NSGraphicsContext(bitmapImageRep: bitmap) else { throw AnimationExportError.message("Cannot draw the export labels.") }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        let imageBounds = CGRect(x: 0, y: 0, width: width, height: height)
        context.cgContext.clear(imageBounds)
        context.cgContext.draw(image, in: imageBounds)
        context.cgContext.scaleBy(x: CGFloat(width) / overlaySize.width, y: CGFloat(height) / overlaySize.height)
        for caption in captions { caption.draw() }
        for annotation in annotations { annotation.draw(in: CGRect(origin: .zero, size: overlaySize), background: !transparentBackground) }
        NSGraphicsContext.restoreGraphicsState()
        guard let annotated = bitmap.cgImage else { throw AnimationExportError.message("Cannot finish the export labels.") }
        return annotated
    }

    private func captionAnnotations(positions: [SIMD3<Float>], size: CGSize) -> [AtomCaptionAnnotation] {
        guard scene.atomCaption != .none else { return [] }
        let mvp = makeMVP(size: size)
        return scene.atoms.enumerated().compactMap { index, atom in
            guard positions.indices.contains(index), scene.isAtomVisible(index) else { return nil }
            let clip = mvp * SIMD4(positions[index], 1)
            guard abs(clip.w) > 0.000001 else { return nil }
            return AtomCaptionAnnotation(point: CGPoint(x: CGFloat(clip.x / clip.w + 1) * size.width / 2, y: CGFloat(clip.y / clip.w + 1) * size.height / 2), label: scene.atomCaption.label(element: atom.element, index: index))
        }
    }

    func animationAnnotation(positions: [SIMD3<Float>], indices: [Int], size: Int) -> MeasurementAnnotation? {
        let mvp = makeMVP(size: CGSize(width: size, height: size))
        var annotation = MeasurementAnnotation.make(positions: positions, indices: indices) { index in
            let clip = mvp * SIMD4(positions[index], 1)
            guard abs(clip.w) > 0.000001 else { return nil }
            return CGPoint(x: CGFloat(clip.x / clip.w + 1) * CGFloat(size) / 2,
                           y: CGFloat(clip.y / clip.w + 1) * CGFloat(size) / 2)
        }
        annotation?.labelOffset = measurementOffsets[measurementKey(indices)] ?? .zero
        return annotation
    }

    private func atomRadius(_ atom: Atom) -> Float {
        switch scene.style {
        case .spaceFilling: return (ElementTable.covalentRadius(for: atom.element) + 0.7) * 0.8
        case .sticks: return 0.10
        case .paton:
            // xyzrender atom_scale 2.5 × radius_scale .075; hydrogen h_scale .6.
            let radii: [String: Float] = ["H": 1.2, "C": 1.7, "N": 1.55, "O": 1.52, "F": 1.47, "P": 1.8, "S": 1.8, "Cl": 1.75, "Br": 1.85, "I": 1.98]
            return (radii[atom.element] ?? 1.5) * 0.1875 * (atom.element == "H" ? 0.6 : 1)
        default: return atom.element == "H" ? 0.22 : min(0.50, 0.20 + ElementTable.covalentRadius(for: atom.element) * 0.22)
        }
    }

    private func appendSphere(at center: SIMD3<Float>, radius: Float, color: SIMD4<Float>, into vertices: inout [MetalVertex]) {
        let rings = 16, segments = 24
        func vertex(_ ring: Int, _ segment: Int) -> MetalVertex {
            let theta = Float(ring) * .pi / Float(rings)
            let phi = Float(segment) * 2 * .pi / Float(segments)
            let n = SIMD3<Float>(sin(theta) * cos(phi), cos(theta), sin(theta) * sin(phi))
            return MetalVertex(position: center + n * radius, color: color, normal: n)
        }
        for r in 0..<rings { for j in 0..<segments {
            let a = vertex(r, j), b = vertex(r + 1, j), c = vertex(r + 1, j + 1), d = vertex(r, j + 1)
            vertices.append(contentsOf: [a, b, c, a, c, d])
        } }
    }

    private func appendCylinder(from start: SIMD3<Float>, to end: SIMD3<Float>, radius: Float, color: SIMD4<Float>, into vertices: inout [MetalVertex]) {
        let delta = end - start
        guard simd_length(delta) > 1e-6 else { return }
        let axis = simd_normalize(delta)
        let ref = abs(axis.z) < 0.9 ? SIMD3<Float>(0, 0, 1) : SIMD3<Float>(0, 1, 0)
        let u = simd_normalize(simd_cross(axis, ref)), v = simd_cross(axis, u)
        for j in 0..<16 {
            func n(_ i: Int) -> SIMD3<Float> {
                let angle = Float(i) * 2 * .pi / 16
                return u * cos(angle) + v * sin(angle)
            }
            let n1 = n(j), n2 = n(j + 1)
            let a = MetalVertex(position: start + radius * n1, color: color, normal: n1)
            let b = MetalVertex(position: end + radius * n1, color: color, normal: n1)
            let c = MetalVertex(position: end + radius * n2, color: color, normal: n2)
            let d = MetalVertex(position: start + radius * n2, color: color, normal: n2)
            vertices.append(contentsOf: [a, b, c, a, c, d])
        }
    }

    private func appendCylinderInstance(from start: SIMD3<Float>, to end: SIMD3<Float>, radius: Float, color: SIMD4<Float>, into instances: inout [MetalInstance]) {
        let delta = end - start, length = simd_length(end - start)
        guard length > 1e-6 else { return }
        let axis = delta / length
        let ref = abs(axis.z) < 0.9 ? SIMD3<Float>(0, 0, 1) : SIMD3<Float>(0, 1, 0)
        let u = simd_normalize(simd_cross(axis, ref)), v = simd_cross(axis, u)
        instances.append(MetalInstance(origin: SIMD4(start, 1), x: SIMD4(u * radius, 0), y: SIMD4(v * radius, 0), z: SIMD4(delta, 0), color: color))
    }

    private func appendLine(from start: SIMD3<Float>, to end: SIMD3<Float>, color: SIMD4<Float>, into instances: inout [MetalInstance]) {
        appendCylinderInstance(from: start, to: end, radius: 0.035, color: color, into: &instances)
    }

    var viewingRotation: simd_float4x4 { cameraRotation() }

    private func rotateCamera(axis: SIMD3<Float>, radians: Float) {
        guard simd_length_squared(axis) > 1e-12 else { return }
        orbit = simd_normalize(simd_quatf(angle: radians, axis: simd_normalize(axis)) * orbit)
    }

    private func cameraRotation() -> simd_float4x4 {
        let camera = simd_float4x4(orbit) * simd_float4x4.rotation(radians: roll, axis: SIMD3(0, 0, 1)) *
            simd_float4x4.rotation(radians: pitch, axis: SIMD3(1, 0, 0)) *
            simd_float4x4.rotation(radians: yaw, axis: SIMD3(0, 1, 0))
        if let animationRotation { return camera * simd_float4x4(animationRotation) }
        return camera
    }

    private func displacedPositions() -> [SIMD3<Float>] {
        if let dragPreviewPositions { return dragPreviewPositions }
        let elapsed = scene.animate ? CACurrentMediaTime() - animationStart : animationElapsed
        let phase = scene.vibrationPlayback?.factor(at: ProcessInfo.processInfo.systemUptime) ?? Float(sin(elapsed * Double(scene.vibrationSpeed) * 2 * .pi))
        return scene.atoms.enumerated().map { index, atom in
            var value = SIMD3(atom.position.x, atom.position.y, atom.position.z)
            if scene.displacements.indices.contains(index) {
                let displacement = scene.displacements[index]
                value += SIMD3(displacement.x, displacement.y, displacement.z) * scene.amplitude * phase
            }
            return value
        }
    }

    private func makeMVP(size: CGSize? = nil) -> simd_float4x4 {
        let width = max(Float((size ?? drawableSize).width), 1)
        let height = max(Float((size ?? drawableSize).height), 1)
        let aspect = width / height
        let projection = simd_float4x4.orthographic(
            left: -aspect,
            right: aspect,
            bottom: -1,
            top: 1,
            near: -depthLimit,
            far: depthLimit
        )
        let translation = simd_float4x4.translation(SIMD3(pan.x * aspect, pan.y, 0))
        let rotation = cameraRotation()
        let scale = simd_float4x4.scale(fitScale * zoom * min(1, aspect))
        return projection * translation * rotation * scale * simd_float4x4.translation(-center)
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        prepareAtomDrag(at: convert(event.locationInWindow, from: nil))
        heldLeftAtom = draggingEnabled && event.modifierFlags.intersection([.shift, .command, .control, .option]).isEmpty ? pressedAtom : nil
        attemptedDirectDrag = false
    }

    private func prepareAtomDrag(at point: CGPoint) {
        previousMouse = point
        mouseDownPoint = previousMouse
        didDrag = false; atomDragActive = false; dragAttempted = false
        pressedAtom = atomIndex(at: previousMouse)
        let aspect = max(Float(bounds.width), 1) / max(Float(bounds.height), 1)
        dragUnitsPerPoint = 2 / max(Float(bounds.height) * fitScale * zoom * min(1, aspect), 1e-6)
        dragInverseRotation = cameraRotation().transpose
    }

    override func mouseDragged(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let threshold: CGFloat = heldLeftAtom == nil ? 3 : 1
        didDrag = didDrag || hypot(point.x - mouseDownPoint.x, point.y - mouseDownPoint.y) > threshold
        if didDrag { moveDirectDrag(to: point) }
    }

    private func startDirectDragIfNeeded() {
        guard draggingEnabled, let seed = heldLeftAtom, !attemptedDirectDrag else { return }
        attemptedDirectDrag = true
        guard let drag = onBeginDirectGeometryDrag?(seed) else { return }
        directDrag = DirectDragSession(drag: drag, pointerBase: drag.frame, frame: drag.frame, anchor: mouseDownPoint)
    }

    private func moveDirectDrag(to point: CGPoint) {
        startDirectDragIfNeeded()
        guard var session = directDrag else { return }
        let x = Float(point.x - session.anchor.x) * dragUnitsPerPoint
        let y = Float(point.y - session.anchor.y) * dragUnitsPerPoint
        if let moved = try? session.drag.moving(in: session.pointerBase, by: dragWorldVector(SIMD4(x, y, 0, 0))) {
            session.frame = moved
            displayDirectDrag(session)
        }
        previousMouse = point
    }

    private func dragWorldVector(_ screen: SIMD4<Float>) -> Vector3 {
        let world = dragInverseRotation * screen
        return Vector3(world.x, world.y, world.z)
    }

    private func displayDirectDrag(_ session: DirectDragSession) {
        directDrag = session
        dragPreviewPositions = session.frame.atoms.map { SIMD3($0.position.x, $0.position.y, $0.position.z) }
        setNeedsDisplay(bounds)
    }

    override func keyDown(with event: NSEvent) {
        guard draggingEnabled, heldLeftAtom != nil,
              event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty else { super.keyDown(with: event); return }
        if event.keyCode == 53, directDrag != nil {
            directDrag = nil; dragPreviewPositions = nil; heldLeftAtom = nil
            setNeedsDisplay(bounds)
            return
        }
        guard let key = event.charactersIgnoringModifiers,
              let adjustment = directDragAdjustment(for: key) else { super.keyDown(with: event); return }
        startDirectDragIfNeeded()
        didDrag = true
        guard var session = directDrag else { return }
        if let moved = try? session.drag.adjusting(in: session.frame, by: adjustment) {
            session.frame = moved; session.pointerBase = moved; session.anchor = previousMouse
            displayDirectDrag(session)
        }
    }

    private func directDragAdjustment(for key: String) -> GeometryDragAdjustment? {
        let distance = dragTranslationStep.isFinite && dragTranslationStep > 0 ? dragTranslationStep : 0
        let angle = dragRotationStep.isFinite && dragRotationStep > 0 ? dragRotationStep : 0
        if key == "2" || key == "8" || (dragScope == .atom && (key == "1" || key == "3")) {
            let direction: Float = key == "8" || key == "3" ? 1 : -1
            return .depth(dragWorldVector(SIMD4(0, 0, direction * distance, 0)))
        }
        if dragScope == .fragment {
            switch key {
            case "4": return .twist(-angle)
            case "6": return .twist(angle)
            case "7": return .bondLength(-distance)
            case "9": return .bondLength(distance)
            default: return nil
            }
        }
        guard dragScope == .molecule else { return nil }
        switch key {
        case "1", "3": return .rotate(dragWorldVector(SIMD4(1, 0, 0, 0)), key == "1" ? -angle : angle)
        case "4", "6": return .rotate(dragWorldVector(SIMD4(0, 1, 0, 0)), key == "4" ? -angle : angle)
        case "7", "9": return .rotate(dragWorldVector(SIMD4(0, 0, 1, 0)), key == "7" ? -angle : angle)
        default: return nil
        }
    }

    override func otherMouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        previousMouse = convert(event.locationInWindow, from: nil)
        mouseDownPoint = previousMouse
        didDrag = false
    }
    override func otherMouseUp(with event: NSEvent) {}
    override func otherMouseDragged(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        didDrag = didDrag || hypot(point.x - mouseDownPoint.x, point.y - mouseDownPoint.y) > 3
        guard didDrag else { return }
        pan.x += Float(point.x - previousMouse.x) / max(Float(bounds.width), 1) * 2
        pan.y += Float(point.y - previousMouse.y) / max(Float(bounds.height), 1) * 2
        previousMouse = point
        setNeedsDisplay(bounds)
    }

    private func translateAtomsDragged(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        let threshold: CGFloat = draggingEnabled && pressedAtom != nil ? 1 : 3
        didDrag = didDrag || hypot(point.x - mouseDownPoint.x, point.y - mouseDownPoint.y) > threshold
        if draggingEnabled, let seed = pressedAtom {
            if didDrag && !dragAttempted {
                dragAttempted = true
                atomDragActive = onBeginAtomDrag?(seed) ?? false
                if atomDragActive {
                    dragBasePositions = displacedPositions()
                    activeDragIndices = onDragAtomIndices?() ?? [seed]
                    pendingDragDelta = .zero
                    enableSetNeedsDisplay = false; isPaused = false
                }
            }
            if atomDragActive {
                let x = Float(point.x - mouseDownPoint.x) * dragUnitsPerPoint
                let y = Float(point.y - mouseDownPoint.y) * dragUnitsPerPoint
                var delta = dragInverseRotation * (event.modifierFlags.contains(.option) ? SIMD4<Float>(0, 0, -y, 0) : SIMD4<Float>(x, y, 0, 0))
                switch dragAxis {
                case .screen: break
                case .x: delta = SIMD4(x + y, 0, 0, 0)
                case .y: delta = SIMD4(0, x + y, 0, 0)
                case .z: delta = SIMD4(0, 0, x + y, 0)
                }
                pendingDragDelta = Vector3(delta.x, delta.y, delta.z)
                var preview = dragBasePositions
                for index in activeDragIndices where preview.indices.contains(index) { preview[index] += SIMD3(delta.x, delta.y, delta.z) }
                dragPreviewPositions = preview
                setNeedsDisplay(bounds)
            }
            return
        }
    }

    override func mouseUp(with event: NSEvent) {
        if directDrag != nil {
            let point = convert(event.locationInWindow, from: nil)
            if point != previousMouse { moveDirectDrag(to: point) }
            if let session = directDrag { onFinishDirectGeometryDrag?(session.drag, session.frame) }
            directDrag = nil; heldLeftAtom = nil; dragPreviewPositions = nil
            setNeedsDisplay(bounds)
            return
        }
        heldLeftAtom = nil
        if atomDragActive { commitAtomDrag(); return }
        guard !didDrag else { return }
        let point = convert(event.locationInWindow, from: nil)
        if event.clickCount == 2, atomIndex(at: point) == nil, let bond = bondAt(point) {
            onBondDoubleClick?(bond.first, bond.second); return
        }
        guard let index = atomIndex(at: point) else {
            if bondAt(point) == nil { onEmptyClick?(placementPosition(at: point)) }
            return
        }
        let extend = !event.modifierFlags.intersection([.shift, .command]).isEmpty
        onAtomClick?(index, extend)
    }

    private func commitAtomDrag() {
        atomDragActive = false
        onPreviewAtomDrag?(pendingDragDelta)
        onFinishAtomDrag?()
        enableSetNeedsDisplay = !scene.animate; isPaused = !scene.animate
        setNeedsDisplay(bounds)
    }

    override func rightMouseDown(with event: NSEvent) {
        directDrag = nil; heldLeftAtom = nil; dragPreviewPositions = nil
        if atomDragActive { commitAtomDrag() }
        previousMouse = convert(event.locationInWindow, from: nil)
        mouseDownPoint = previousMouse
        didDrag = false
        translationRequested = draggingEnabled && event.modifierFlags.contains(.control)
        if translationRequested {
            window?.makeFirstResponder(self)
            prepareAtomDrag(at: previousMouse)
        }
        rotationRequested = draggingEnabled && !translationRequested && event.modifierFlags.contains(.option)
        rotatingAtoms = false
        pressedAtom = atomIndex(at: previousMouse)
        dragInverseRotation = cameraRotation().transpose
    }

    override func rightMouseDragged(with event: NSEvent) {
        if translationRequested { translateAtomsDragged(with: event); return }
        let point = convert(event.locationInWindow, from: nil)
        didDrag = didDrag || hypot(point.x - mouseDownPoint.x, point.y - mouseDownPoint.y) > 3
        guard didDrag else { return }
        if rotationRequested {
            if !rotatingAtoms {
                guard let seed = pressedAtom, onBeginAtomDrag?(seed) == true else { return }
                rotatingAtoms = true; atomDragActive = true
                activeDragIndices = onDragAtomIndices?() ?? [seed]
                dragBasePositions = displacedPositions()
                rotationCenter = onRotationPivot?() ?? .zero
            }
            let dx = Float(point.x - mouseDownPoint.x)
            let dy = Float(point.y - mouseDownPoint.y)
            if let bondAxis = onRotationBondAxis?() {
                rotationAxis = bondAxis; rotationDegrees = (dx + dy) * 0.5
            } else {
                let axis = dragInverseRotation * SIMD4<Float>(-dy, dx, 0, 0)
                rotationAxis = Vector3(axis.x, axis.y, axis.z)
                rotationDegrees = hypot(dx, dy) * 0.5
            }
            let frame = MoleculeFrame(id: 0, atoms: scene.atoms.enumerated().map {
                Atom(id: $0.offset, element: $0.element.element, position: Vector3(dragBasePositions[$0.offset].x, dragBasePositions[$0.offset].y, dragBasePositions[$0.offset].z))
            })
            if let rotated = try? GeometryEditor.rotating(in: frame, atomIndices: activeDragIndices,
                  around: rotationCenter, axis: rotationAxis, degrees: rotationDegrees) {
                dragPreviewPositions = rotated.atoms.map { SIMD3($0.position.x, $0.position.y, $0.position.z) }
            }
            setNeedsDisplay(bounds)
            return
        }
        let dx = Float(point.x - previousMouse.x) * 0.01
        let dy = Float(point.y - previousMouse.y) * 0.01
        if event.modifierFlags.contains(.shift) {
            rotateCamera(axis: SIMD3(0, 0, 1), radians: dx + dy)
        } else {
            // One screen-space axis for diagonal motion; precomposition keeps
            // directions consistent after any number of turns or pole crossings.
            let axis = SIMD3<Float>(dy, -dx, 0)
            rotateCamera(axis: axis, radians: simd_length(axis))
        }
        previousMouse = point
        setNeedsDisplay(bounds)
    }

    override func rightMouseUp(with event: NSEvent) {
        if translationRequested {
            if atomDragActive { commitAtomDrag() }
            translationRequested = false
            return
        }
        if rotatingAtoms {
            atomDragActive = false; rotatingAtoms = false
            onPreviewAtomRotation?(rotationAxis, rotationDegrees)
            onFinishAtomDrag?()
        }
        // A click still finishes placement/clears selection; rotation preserves it.
        if !didDrag && !rotationRequested { onClearSelection?() }
        rotationRequested = false
        setNeedsDisplay(bounds)
    }

    func placementPosition(at point: CGPoint) -> Vector3 {
        let width = max(Float(bounds.width), 1), height = max(Float(bounds.height), 1)
        let aspect = width / height
        let scale = max(fitScale * zoom * min(1, aspect), 1e-8)
        let x = (Float(point.x) / width * 2 - 1 - pan.x) * aspect / scale
        let y = (Float(point.y) / height * 2 - 1 - pan.y) / scale
        // Intersect the orthographic ray with camera-space Z=0 analytically.
        // NDC Z=0 is Metal's near clip plane, and inverse-projection cancellation
        // also loses precision when zoomed out. Neither belongs in placement.
        let worldDelta = cameraRotation().transpose * SIMD4<Float>(x, y, 0, 0)
        return Vector3(center.x + worldDelta.x, center.y + worldDelta.y, center.z + worldDelta.z)
    }

    func projectedAtomPoint(_ index: Int) -> CGPoint? {
        guard scene.atoms.indices.contains(index) else { return nil }
        return projectPosition(displacedPositions()[index])
    }

    private func projectPosition(_ p: SIMD3<Float>, size: CGSize? = nil) -> CGPoint? {
        let clip = makeMVP(size: size) * SIMD4(p.x, p.y, p.z, 1)
        let projectionSize = size ?? bounds.size
        guard abs(clip.w) > 1e-7 else { return nil }
        return CGPoint(x: CGFloat((clip.x / clip.w + 1) / 2) * projectionSize.width, y: CGFloat((clip.y / clip.w + 1) / 2) * projectionSize.height)
    }

    override func scrollWheel(with event: NSEvent) {
        // A trackpad fling must not continue shrinking the molecule after release.
        guard event.momentumPhase.isEmpty else { return }
        applyScrollZoom(delta: Float(event.scrollingDeltaY), precise: event.hasPreciseScrollingDeltas,
                        at: convert(event.locationInWindow, from: nil))
    }

    override func magnify(with event: NSEvent) {
        zoomBy(factor: exp(max(-0.18, min(0.18, Float(event.magnification)))),
               at: convert(event.locationInWindow, from: nil))
    }

    func applyScrollZoom(delta: Float, precise: Bool, at point: CGPoint) {
        guard delta.isFinite else { return }
        let exponent = max(-0.18, min(0.18, delta * (precise ? 0.006 : 0.06)))
        zoomBy(factor: exp(exponent), at: point)
    }

    func zoomBy(factor: Float, at point: CGPoint) {
        guard factor.isFinite, factor > 0 else { return }
        let anchor = CGPoint(x: max(0, min(bounds.width, point.x)), y: max(0, min(bounds.height, point.y)))
        let before = placementPosition(at: anchor)
        let next = min(max(zoom * factor, 0.1), 20)
        guard next != zoom else { return }
        zoom = next
        // Keep the point beneath the pointer fixed instead of zooming around an
        // unrelated canvas origin and throwing an off-center fragment out of view.
        let clip = makeMVP(size: bounds.size) * SIMD4(before.x, before.y, before.z, 1)
        pan.x += Float(anchor.x / max(bounds.width, 1)) * 2 - 1 - clip.x / clip.w
        pan.y += Float(anchor.y / max(bounds.height, 1)) * 2 - 1 - clip.y / clip.w
        setNeedsDisplay(bounds)
    }

    func bondAt(_ point: CGPoint) -> Bond? {
        let projected = displacedPositions().map { projectPosition($0) }
        var best: (Bond, CGFloat)?
        for bond in scene.bonds {
            guard projected.indices.contains(bond.first), projected.indices.contains(bond.second),
                  let a = projected[bond.first], let b = projected[bond.second],
                  scene.isAtomVisible(bond.first) && scene.isAtomVisible(bond.second) else { continue }
            let dx = b.x-a.x, dy = b.y-a.y, length = dx*dx+dy*dy
            guard length > 1 else { continue }
            let t = max(0, min(1, ((point.x-a.x)*dx+(point.y-a.y)*dy)/length))
            let distance = hypot(point.x-a.x-t*dx, point.y-a.y-t*dy)
            if distance <= 7 && (best == nil || distance < best!.1) { best = (bond, distance) }
        }
        return best?.0
    }

    private func atomIndex(at point: CGPoint) -> Int? {
        let mvp = makeMVP()
        var best: (index: Int, depth: Float)?
        for (index, position) in displacedPositions().enumerated() {
            if !scene.isAtomVisible(index) { continue }
            let clip = mvp * SIMD4(position.x, position.y, position.z, 1)
            guard abs(clip.w) > 1e-7 else { continue }
            let ndc = clip / clip.w
            let projected = CGPoint(
                x: CGFloat((ndc.x + 1) * 0.5) * bounds.width,
                y: CGFloat((ndc.y + 1) * 0.5) * bounds.height
            )
            let dx = projected.x - point.x
            let dy = projected.y - point.y
            let distanceSquared = dx * dx + dy * dy
            let radius = max(CGFloat(atomRadius(scene.atoms[index]) * fitScale * zoom) * min(bounds.width, bounds.height) / 2, 6)
            guard distanceSquared <= radius * radius else { continue }
            if best == nil || ndc.z < best!.depth {
                best = (index, ndc.z)
            }
        }
        return best?.index
    }
}

private extension simd_float4x4 {
    static func translation(_ value: SIMD3<Float>) -> simd_float4x4 {
        simd_float4x4(
            SIMD4(1, 0, 0, 0),
            SIMD4(0, 1, 0, 0),
            SIMD4(0, 0, 1, 0),
            SIMD4(value.x, value.y, value.z, 1)
        )
    }

    static func scale(_ value: Float) -> simd_float4x4 {
        simd_float4x4(
            SIMD4(value, 0, 0, 0),
            SIMD4(0, value, 0, 0),
            SIMD4(0, 0, value, 0),
            SIMD4(0, 0, 0, 1)
        )
    }

    static func rotation(radians: Float, axis: SIMD3<Float>) -> simd_float4x4 {
        let a = simd_normalize(axis)
        let c = cos(radians)
        let s = sin(radians)
        let t = 1 - c
        return simd_float4x4(
            SIMD4(t * a.x * a.x + c, t * a.x * a.y + s * a.z, t * a.x * a.z - s * a.y, 0),
            SIMD4(t * a.x * a.y - s * a.z, t * a.y * a.y + c, t * a.y * a.z + s * a.x, 0),
            SIMD4(t * a.x * a.z + s * a.y, t * a.y * a.z - s * a.x, t * a.z * a.z + c, 0),
            SIMD4(0, 0, 0, 1)
        )
    }

    static func orthographic(
        left: Float,
        right: Float,
        bottom: Float,
        top: Float,
        near: Float,
        far: Float
    ) -> simd_float4x4 {
        simd_float4x4(
            SIMD4(2 / (right - left), 0, 0, 0),
            SIMD4(0, 2 / (top - bottom), 0, 0),
            SIMD4(0, 0, 1 / (far - near), 0),
            SIMD4(
                -(right + left) / (right - left),
                -(top + bottom) / (top - bottom),
                -near / (far - near),
                1
            )
        )
    }
}
