# Architecture

## Decision

The Mac application uses SwiftUI/AppKit for system integration and Metal for
rendering. Scientific parsing, models and geometry algorithms live in the shared
ChemCraftCore Swift module. ChemViewerPortable uses that same core to generate
an offline browser viewer on Windows, Linux and macOS. Optional Python helpers
provide chemistry, drawing, plotting, catalog and workflow integration; the
separate reference_parser.py remains an independent validation oracle.

This choice favors native file dialogs, Retina rendering, keyboard/window
behavior, ARM64 performance, and a self-contained `.app`. It carries more
up-front rendering work than Qt or Electron but avoids Wine and a bundled browser
runtime. Repairing the official Mac build remains preferable if target-machine
evidence proves it can deliver parity reliably. The official b638m artifacts
were acquired for static inspection. Their strings identify ARM as Free Pascal
3.2.2 and Intel as Free Pascal 3.2.0; both use
Lazarus LCL/Cocoa and TAChart. They have only Apple system dylib/framework load
commands. Without proprietary Pascal source, a durable repair of widget or
application logic is unlikely; target-Mac crash evidence remains necessary
before closing Strategy A.

## Modules

```text
ChemViewerApp (SwiftUI/AppKit; product name `ChemViewer`)
    ├── Data Explorer and inspectors
    ├── document/window state
    └── MolecularMTKView
            └── Metal shaders

ChemCraftCore (platform-neutral Swift)
    ├── molecule/trajectory/mode models
    ├── parser registry
    ├── XYZ parser
    ├── ORCA parser
    └── bond inference

Validation tools (Python stdlib)
    └── independent extraction and corpus assertions
```

## Data model and units

- Cartesian positions and normal-mode displacements: ångström-compatible
  floating-point values as printed by the source file.
- Energies: Hartree in the stored scientific model; UI conversions will be
  explicit rather than destructive.
- Frequencies: cm⁻¹, with negative values retained as imaginary modes.
- Intensities/activities: stored separately because ORCA/Gaussian quantities
  are not interchangeable.
- Frames are immutable values at parser boundaries. UI selection and animation
  state do not modify parsed scientific values.

## Parser contract

Every parser must:

1. Preserve source values and units.
2. Reject malformed mandatory records instead of inventing data.
3. Return warnings for partial optional sections.
4. Be callable off the main thread.
5. Have at least one independently checked fixture before being marked tested.

The registry selects parsers from extension plus bounded content signatures.
Future parsers should implement the same output model, with format-specific
metadata attached through typed extensions rather than UI conditionals.

## Geometry editing

`ChemCraftCore.GeometryEditor` implements value-semantic Cartesian operations
independently of SwiftUI: atom replacement, selected-atom translation, distance
measurement, and bond-length adjustment along the observed bond direction. The
coordinate sheet edits a draft and commits atomically, while `WorkspaceStore`
retains the previous frame for undo. Angle, dihedral, fragment-side selection,
and export remain separate acceptance-tested increments.

## Rendering

The initial renderer uses point-sprite sphere impostors and Metal line bonds.
It already supports rotation, pan, zoom, Retina drawable sizing, animated
normal coordinates, and scaled normal-mode arrows. Planned evolution:

1. Instanced tessellated spheres/cylinders with depth and MSAA.
2. Atom/bond ID picking pass.
3. Periodic cells, labels, vectors, and multiple structures.
4. Marching-cubes compute pipeline for cube/MO/density isosurfaces.
5. Off-screen supersampled image and frame-sequence export.

Large-file parsing and surface construction must use detached tasks with
cancellation and bounded memory. GPU buffers are rebuilt only when the selected
frame, representation, or animation phase requires it.

## Packaging

Swift Package Manager provides repeatable compilation and unit tests.
`scripts/build-macos.sh` builds ARM64, assembles the app bundle, copies resource
bundles, ad-hoc signs for local use, and verifies the result. Release packaging
will add hardened-runtime entitlements, Developer ID signing, notarization, and
stapling after the target Mac is available.

## Command Line Tools validation path

The local packaging script can use the existing scientific assertion cases through an explicit standalone runner when XCTest is absent; CI stays on genuine XCTest. `AppSmokeTest` is opt-in via `--smoke-test` and exercises the live SwiftUI/Metal app. Renderer initialization failures surface as user-visible errors instead of a silent empty viewport. `ParsedDocument.vibrationalFrameIndex` binds frequency vectors to their source geometry; workspace load generations reject stale asynchronous completions and edited geometries cannot animate old normal modes.

## Rendering/UI revision (0.2.0)

The Metal renderer now draws sphere/cylinder meshes with a depth attachment and MSAA, preserves paused phase, and supports PNG readback. Workspace retains exact decoded source text from the same background read used for parsing. SwiftUI exposes five reference-style views, summary navigation, native menus and camera controls. See `rendering-and-ui-2026-10-19.md` for architecture, attribution and limits.

## 0.3.0 energy and geometry workflows

ChemCraftCore owns EnergyUnit/EnergyRecord/XYZCommentEnergy and tested distance/angle transforms. Workspace retains per-frame undo and original source provenance while clearing energy for modified geometry. CalculationAbstractView, SelectionInspector and GeometryNavigationKeys expose the native UI. EnergyLandscapeView serializes explicit Hartree/coordinate data; MatplotlibRunner runs the bundled Python resource off the UI thread in a separate configured environment. See `energy-and-editing-2026-10-19.md`.

## 0.4.0 manipulation and thermochemistry

ChemCraftCore now owns ORCA thermochemistry records, section/frame provenance, complete H−E/G−E sums, symmetric angle rotations, graph fragment membership and rigid axis rotations. Workspace stages drag previews against an immutable base and commits one undo entry on mouse-up. The Metal view converts pointer displacements through the inverse camera transform. ClipboardSupport defaults to the user clipboard for explicit actions and accepts a private pasteboard for tests. Abstract numeric/copy presentation and ManipulationToolbar expose these operations. Details: `thermochemistry-and-manipulation-2026-10-19.md`.

Direct geometry dragging builds a graph from the current frame's explicit or
inferred bonds. The largest branch from the grabbed atom supplies the fixed
side. Equal branch sizes use the lowest directly bonded atom index, and
multiple bonds into the fixed branch prevent a constrained swing. The core
projects the requested attachment direction onto the original bond sphere and
applies one rigid rotation about the fixed atom. AppKit converts the pointer
and held keys from view axes and previews coordinates locally in Metal.
Releasing the button commits a single workspace edit with optional new-bond
generation; Escape discards the preview.

## 0.5.0 local interaction / instanced renderer

Local Metal-view previews now consume pointer events without publishing Workspace geometry changes until mouse-up. Static unit sphere/cylinder buffers are drawn with per-instance transforms/colors; coordinator connectivity is cached until atom data change. Native hit-transparent MeasurementOverlayView draws selected 2/3/4-atom guides/labels, and the same snapshot is composited into exported GPU PNGs. Numeric values reuse GeometryEditor conventions. See `measurements-and-smooth-drag-2026-10-19.md`; earlier per-frame mesh/per-move document descriptions are superseded.

## 0.6.0 appearance and animation export

`MolecularAppearance` supplies the licensed Paton CPK palette. Metal handles native HLS radial gradients and fog. `MolecularMTKView.encodeMolecule` is shared by live drawable and independent offscreen MSAA/depth rendering. `AnimationExportView` snapshots the active camera and scientific frame/mode data; `AnimationExporter` fixes bounds across the animation, and the serial `GIFWriter` actor uses ImageIO with atomic final replacement. See [implementation and limits](paton-and-gif-2026-10-19.md).

## 0.6.1 — uniform shading by distance

At the user’s request, depth fog is disabled for both atoms and bonds. The shared native render path now sends zero fog weight, so farther objects retain the same element colors and surface gradient as nearer objects. This applies to the viewport, PNGs and GIFs. Paton palette, outlines and radial shading remain. Verify by rotating a deep structure and comparing near/far atoms of the same element. This supersedes the 0.6.0 depth-fog behavior.

0.6.2: Offscreen `renderAnimationFrame` optionally composites `MeasurementAnnotation` in an AppKit-compatible bitmap context. Projection uses the offscreen camera and output dimensions; numeric labels use the precise sample positions. `AnimationExporter` validates selected indices/trajectory identity layout and scales ImageIO delays by playback speed. The dialog defaults to half speed.

## 0.7.0 unified builder and classic shell

See [the migration architecture and reconciliation](moleculeview-integration-2026-10-19.md). Core IntegratedBuilding namespaces the original algorithms; BuildingProject bridges project JSON and core atoms. Workspace snapshots now include groups/selections and support topology changes and redo. The newer ORCA energy/thermochemistry parser remains authoritative; the original parser supplements earlier per-frame modes and printed facts and provides Gaussian geometry fallback. SwiftUI classic controls and optional BuilderPanel retain the instanced Metal view. Source excerpts preserve original text and recenter for source links.

## 0.7.1 — left explorer restored by default

The geometry/frequency Result Explorer is visible on the left at startup again, as requested. Its geometry selection, per-frame frequency selection and arrow navigation are retained; View → Result Explorer or the sidebar toolbar button still toggles it. The optional right-hand builder remains available with +/Cmd-B. This supersedes 0.7.0’s initially hidden explorer. Verify by opening a multi-geometry ORCA output and browsing geometries and modes from the left panel.

## 0.7.2 — optional frequency vectors

Frequency displacement vectors default to off. The toolbar Vectors checkbox, native Display → Displacement Vectors menu, and classic in-window Display → Frequency Vectors menu share the same toggle. Select a normal mode and toggle vectors without changing animation or coordinates.

## 0.7.3 — stable view while selecting atoms

A native regression reproduced selection resizing the 3D canvas: the bottom inspector was inserted/removed and had variable height for 1/2/3/4 selections, changing projection and apparent molecule position without a camera reset. The inspector now has a stable 140-point scrollable area, with an empty-selection hint. Its content can scroll horizontally in narrow split/builder layouts without changing the canvas. The status row also has a fixed height. Separately, camera dragging now waits for movement over 3 points; small click jitter does not rotate/pan. Atom manipulation retains its existing 1-point activation threshold. Selection colors and measurement edits remain functional.

The native smooth regression now exercises a real click with subpixel movement, then 1/2/3/4 selections and clearing, and verifies viewport object identity, bounds, camera rotation and all projected atom positions in window coordinates (0.05-point tolerance). This supplements the existing local atom-drag/undo, guide/PNG and mouse-camera direction checks.

## 0.7.4 — draggable measurement labels

Enable Show bond length/angle/dihedral, then drag the white numeric label box to move it away from the structure. The hand cursor identifies the draggable area. Only the label receives those drag events; clicks outside it continue to select atoms or rotate/drag the molecule, and right-click still clears selection. The numeric measurement and its atom guides remain tied to the selected atoms. Reset label restores automatic placement.

Offsets are stored locally per geometry and ordered atom selection, as fractions of viewport width/height. Reselecting the same measurement restores its placement during the current view session. PNG capture uses the live placement; the independent GIF renderer copies the offset map and applies the same normalized offset at its output resolution while recomputing each frame's value. Export still fits all frames once, so absolute pixel placement can differ with aspect ratio/framing. Labels stay inside image bounds. New file/view sessions and atom-count changes clear positions; working project files do not serialize label positions. Dragging a label does not change coordinates, selection, animation or camera and does not add geometry undo entries.

Native regression coverage uses mouse handlers on 2/3/4-atom label boxes, verifies 70×30-point label motion, pass-through away from the box, unchanged numeric values/geometry/camera, retained placement on reselection, PNG exports, offset preservation through both GIF renderer copies, an actual moved-dihedral GIF, reset, and prior smooth camera/selection/drag checks. Scientific core tests remain unchanged. Manual pointer feel and all output sizes still require user acceptance.

## 0.7.5 — macOS application icon

The app now ships an original generated blue/teal molecular icon instead of the generic application placeholder. Packaging/ChemViewerIcon.png is the transparent master; scripts/build-icon.sh creates all ten standard/Retina PNG slots (16–1024 physical pixels) and Packaging/ChemViewer.icns. The macOS build copies the ICNS into Contents/Resources, and CFBundleIconFile references it before code signing. This is app identity artwork, not a chemically interpreted structure. Verify the installed icon in Finder and the Dock after relaunch; macOS may cache an older icon on a running app. No scientific/rendering behavior changes.

## 0.8.0 — detected NEB reaction profiles and optional markers

The energy sheet now auto-selects a complete ORCA NEB/NEB-TS path-summary dataset, separate from Cartesian optimization history. It defaults to a reactant/refined-TS/product diagram; all images and ordinary PES lines are also selectable. Forward/reverse barriers use the explicit refined TS and printed relative energies, not the highest CI or rounded-Hartree subtraction. Structures are taken only from validated optional companion files. All scatter markers can be turned off. PDF/SVG/PNG/CSV/JSON exports include provenance. See docs/neb-reaction-profiles-2026-10-19.md for scientific semantics, implementation, tests and limitations.

## 0.8.1 — transparent GIFs and box-free atom captions

GIF export now defaults to **Transparent background**; clear that checkbox for the previous white background. Atom-number, element and combined captions have no painted background in the viewport, PNGs or GIFs. Transparent GIF measurement text also omits its white box, while its numeric value, guide lines and moved placement are retained. The live draggable measurement-label box remains for normal viewing. Camera angle, scientific coordinates, playback speed and label offsets are unchanged.

The independent Metal export targets clear to RGBA zero and preserve alpha through readback. MSAA coverage colors are unpremultiplied in linear space to avoid dark fringes. Caption/measurement compositing clears its bitmap before drawing. GIF supports binary transparency, not partial opacity; export thresholds coverage at 50 percent, retaining opaque white atoms rather than color-keying white. Subtle semitransparent guide planes cannot retain fractional opacity in GIF.

GIFWriter now uses ImageIO to quantize each independent frame, then streams GIF89a image blocks with local palettes, an infinite-loop extension, explicit delay and disposal-to-background (method 2). Independent full-image frames prevent the differential-frame/disposal interaction that otherwise causes stale atom trails or disappearing stationary atoms. No Python installation is required for export. Existing temp-file cancellation and atomic final replacement remain.

Validation: 25 standalone core cases and the three integrated suites passed during the signed arm64 build. Expanded native animation tests verify transparent corners, frame-by-frame masks against independently rendered alpha images, preserved white atoms, an opaque-white option, all three caption modes with zero white-background pixels, timing/loops/cancellation/measurements and unchanged document/camera. Independent Pillow compositing checked all 12 frequency frames at every pixel: disposal 2, no trails or missing opaque atoms, and no caption boxes. The smooth/label-placement workflow is also checked. Evidence is outside the repository in Downloads/chemviewer-transparent-work.

### ORCA XYZ trajectory comments (0.8.2)
`XYZCommentEnergy` recognizes the complete `Coordinates from ORCA-job <name> E <number>` comment separately from generic named fields. This format produces Hartree records and frame energies while preserving original comments and source lines. Generic whitespace-separated `E` comments are not assigned units.

## GitHub Swift 6.1 compatibility fix
Actions run 39299377644 failed while type-checking `ManipulationToolbar.scopeIcon` on Xcode 16.4 / Swift 6.1.2 ARM64. Local Swift 6.3.3 had accepted the same Canvas expression. Extracted drawing into a typed GraphicsContext helper, separated trigonometric/CGFloat arithmetic, and replaced nested ternaries with a scope switch. Icon geometry and colors are unchanged. Local debug build passes; remote CI will verify the actual older toolchain.

## 0.9.0 — fragment builder, UFF and local ChemRefine

Added 258 original generated fragments/metal centers, searchable categories, immediate click-to-attach, current-selection fragments and saved XYZ fragments, all-element click placement, removal of unused X sites, genuine cancellable RDKit UFF with fixed atoms/undo/stale-result protection, and the actual separately installed local ChemRefine GUI embedded in WebKit with seed/config/template export and result import. See [building and local workflows](building-and-local-workflows.md) for usage, scientific limits and evidence. User chose UFF/ChemRefine first; UMA is deferred until model access exists. Local runtime is installed under Application Support/ChemViewer/chemistry-venv. ORCA calculations require configuring an installed executable; GUI bootstrap/validation are tested, not an unavailable ORCA calculation.

## 0.9.1 — free placement, preview gallery and ChemRefine tab

Fragment selection now arms placement on empty space as well as attachment to
atoms. Mouse coordinates are unprojected onto the current camera plane; insertion
preserves framing so the fragment centroid stays at the clicked location. New
molecules have an empty editable canvas. Selected/imported fragments without H/X
can still be placed freely; H/X is required only for attachment.

Command-B and the + toolbar button open a popup gallery with searchable categories
and lazy, cached thumbnails rendered by the native Paton Metal renderer. The
original seven templates are included alongside the 258 fragment/metal entries
(265 choices); the sidebar catalog is removed. Command-Shift-B opens remaining
Build & Edit controls (custom fragments, atoms, transforms, UFF and exports).
Right-click or Finish placement ends placement.

ChemRefine is now a dedicated main tab (Command-6), with its local editor spanning
the workspace and no modal sheet or explorer/edit sidebar. It retains workflow
creation, new workflow, browser opening and result import. Starting a workflow
selects this tab; UFF and the chemistry runtime are unchanged.

Validation: 28 standalone core regressions and three migrated suites passed.
A real packaged Mac test opened the preview popup, rendered organic/metal previews,
placed fragments by actual mouse down/up on an initially empty canvas, repeated
placement after rotation/zoom, checked world and projected click coordinates,
verified unchanged framing, undo and inactive-click safety, and loaded the live
local ChemRefine editor in the dedicated tab. Local evidence stays in Downloads.

The ChemRefine tab retains its WKWebView for the current server session across tab changes. The native acceptance test switches to Image and back, verifies the same web view and JavaScript state survive, and checks the real editor still renders. This preserves unsaved workflow form edits while viewing/building structures.

The final gallery-to-edit-panel regression exposed an intermediate empty-scene update that consumed camera preservation before inserted atoms reached the renderer. Preservation now remains armed until atom data changes, so the first placement after opening/closing editing controls still matches the click. The packaged mouse/projection test passes this sequence. Edit controls also prefer X over H when initializing a fragment attachment site, preserving coordination donor stoichiometry.

## 0.9.2 — builder depth and camera stability (2026-10-20)

Reproduced the reported disappearing fragments: the old empty-canvas unprojection
used Metal NDC Z=0 (the near clip plane), putting the first fragment ~833.37 Å from
the empty scene's origin. Earlier gates checked projected X/Y but missed depth
and raster visibility. Placement now analytically intersects the orthographic ray
with camera-space Z=0. It avoids near-plane placement and inverse-projection
cancellation when zoomed out.

After insertion, the orbit pivot is rebased to the mean atom position with pan
compensation; molecular coordinates and click-screen positions are preserved.
Rotation therefore pivots around the built structure rather than the empty
canvas origin. Scroll zoom is pointer-anchored, uses separate precise-device and
wheel sensitivities, limits per-event jumps and ignores trackpad momentum after
release. Pinch magnification uses the same zoom path. A visible Fit all button is
available in the placement banner. Offscreen preview/export renderers no longer
consume live viewport commands.

The native placement gate now checks reasonable empty-scene world coordinates,
actual nonwhite rendered pixels through four zoom-out steps, restoration and two
zoom-in steps, pointer anchor precision, a large trackpad-delta bound, stable
orbit centroid under mouse dragging, and unchanged geometry. It retains popup,
attachment-site, fit, undo and persistent ChemRefine-tab checks. Local PNGs/logs
are under Downloads and /private/tmp, not committed. No existing geometry files
are automatically repositioned: old assemblies placed at differing zoom levels
may contain unintended relative depth and should be rebuilt or reviewed.

## 0.9.3 — editable elements and periodic-table atom tool (2026-10-20)

Build is now a dedicated dropdown in the native menu bar, in-window menu bar,
and toolbar. Fragment Library (Cmd-B), Add Atom (Cmd-Shift-A), Build & Edit
(Cmd-Shift-B) and Finish Placement are available together. The existing fragment
gallery, thumbnails and camera/zoom behavior remain available.

Add Atom opens all 118 elements arranged as a periodic table, with separate
lanthanide/actinide rows and an X dummy-site button. As of 0.13.2, clicking a
heavy atom attaches the chosen element while preserving the host; clicking H
replaces H in place. Attachment can use an available terminal H/X site or a
least-crowded direction. Empty space places an atom; right-click finishes.
Explicit heavy-element replacement remains in Coord. Placement produces starting
geometries and does not assign quantum bond orders or optimize valence.


Coord now provides editable element fields as well as Cartesian coordinates.
Symbols are case-insensitive and atomic numbers are accepted. Apply normalizes
symbols, commits one undoable edit, and invalidates the edited geometry's energy.
Empty or unknown symbols disable Apply and coordinate copying until corrected.
The core BuildingProject replacement operation validates symbols and atom index,
preserving atom order, positions, project groups, selection, charge and spin.

## 0.10.0 — Draw workspace and persistent measurements (2026-10-20)

Measurements are now per-frame pinned atom selections in WorkspaceStore, separate
from active selection. SelectionInspector toggles membership, lists visible
labels, removes each independently and offers Hide all. Right-click deselects
without removing pins. Geometry snapshots include pins; unrelated atom additions
preserve them, topology changes remap surviving unique atom identities by exact
position/element, and Undo restores the prior annotations. Geometry changes
recompute values. Default collisions receive separate normalized label offsets;
all labels remain individually draggable and are rendered in PNG/GIF exports.
The old single-selection renderer API remains for existing tests/export callers.
Pins are session state per geometry, not saved in .cvproject files.

Draw (Cmd-7) sits immediately after ChemRefine and uses the full content area.
MolecularSketch in ChemCraftCore holds explicit atom/bond connectivity, bond
orders, formal charges, wedge/dash direction, tetrahedral/E/Z metadata and
explicit hydrogen/radical information. The native AppKit canvas supports atoms,
bond dragging/connection, 3–8-membered rings/benzene, move/pan/zoom/fit, erase,
charges and one-gesture undo. MolecularDrawingStore retains the draft across tab
changes and keeps an independent 100-entry undo/redo history, JSON save/open,
SMILES import, Clean 2D and optional debounced automatic 3D generation.

The packaged drawing_bridge.py runs in the existing local chemistry runtime.
RDKit sanitizes explicit connectivity, depicts imported structures, adds H,
embeds a deterministic ETKDGv3 conformer and uses UFF where parameterized.
Disconnected components are separated. Wedge/dash and imported E/Z/chirality,
explicit H and radical counts survive round trips. Isotopes are rejected because
the viewer Atom model cannot preserve them. Missing UFF parameters or iteration
limits are explicit in status. This is one starting conformer, not a conformer
search or a quantum-chemistry optimization. No MolDraw code/assets/services are
bundled. The native preview uses the existing Paton Metal renderer.

Generation runs in a cancellable child process with a 45-second limit, private
temporary files and generation/revision guards. Edits cancel stale work and
prevent old results from replacing a newer draft. A stale preview is marked and
cannot be transferred. Use 3D in Viewer transfers the explicit-H geometry and
charge with user-selected multiplicity as an undoable current-frame edit; merely
sketching or generating a preview leaves the viewer document unchanged.

Measurement tracking also spans trajectory frames with the same atom count and
element ordering: enabling/removing a pin updates every compatible frame, and
values are recomputed for the current coordinates. Frames with different atom
ordering/composition keep separate pin sets. The native gate checks two frames
with independently known 2.0/2.3 Å distances and propagates removal to both.

## 0.10.1 — centered captions and native ChemRefine execution (2026-10-20)

AtomCaptionAnnotation uses CoreText glyph-path bounds to center visible text ink
on the projected atom center. It draws directly into the transparent overlay;
the same method serves the viewport, PNG and GIF. This replaces the old +5/+5
pixel offset and avoids ascender/descender padding shifting labels optically.

WorkflowRunner adds native Run ChemRefine, Check workflow, Create missing
templates, Install required backends, Choose ORCA and log/folder controls.
ChemistryRuntime flushes the live Alpine form's pending YAML debounce, saves the
actual input.yaml, then saves an open template editor against that new config.
This ordering supports newly added unsaved steps. Raw YAML remains the source
when raw-edit mode is active. Existing workflows can be opened in the local GUI.

workflow_bridge.py uses the pinned ChemRefine validation/scaffold/provisioning/
agent_tools APIs. Required local input/template/executable/resource-budget
findings block launch. It checks complete ORCA core components, rejects Linux/
Windows binaries on macOS, requires mpirun for parallel ORCA templates and
checks writable output/scratch directories. The configured ORCA directory is
passed through PATH/ORCADIR, with an explicit workflow executable taking priority.
Python backend requirements come from each selected engine's registered
backend_requirement. Missing backends can be installed into ChemRefine-managed
isolated environments; no unrelated MLIP stack is installed. Model checkpoints
and selected MLIP calculators/weights are checked before pipeline launch.
Unavailable access/weights/imports block the run; models produced by an earlier
training step remain deferred to that step's normal runtime contract.

Execution uses ChemRefine's real detached start_run API. The pipeline owns its
lock, scheduling, caches and scientific outputs and survives editor/helper/app
closure. Native monitoring reads actual ChemRefine status/log tails, recognizes
successful, failed/empty and unexpectedly stopped drivers, and can reconnect to
the saved last run after reopening the workflow. Old monitor responses cannot
replace a newer run's status. Setup cancellation terminates its child process
group; cancellation is not offered during the combined Run preflight/launch,
avoiding a race that could conceal an already detached calculation. The native
button runs the full pipeline from step 1; the embedded editor retains its
Resume/recovery actions. ORCA and gated model credentials are not bundled.

## ORCA 6.1 package readiness — 0.10.2

The native workflow bridge accepts either complete helper family beside the
ORCA driver: `orca_startup`/`orca_leanscf` (the supplied 6.1.1 packages) or
`orca_scf`/`orca_gtoint` (older layouts). Helpers must be executable; a partial
family still blocks launch. This is an installation check, not a guarantee that
every optional ORCA module or MPI runtime is available. Missing ChemRefine
`slurm-header` warnings now block local runs too: its local scheduler still
requires the header when generating the job script. Scaffold creates missing
headers without replacing user templates.

## Embedded workflow dashboard — 0.10.3

ChemRefineWebDelegate supplies WKUIDelegate confirmation/alert/prompt sheets and
a scoped WKScriptMessageHandlerWithReply. The document-start workflow_dashboard
resource intercepts local /api/run requests before editor initialization,
then routes action/target to WorkflowRunner.launchFromEditor. This flushes live
YAML/templates and reuses native checks, environment, detached launch and
monitoring. The integration does not modify upstream ChemRefine files.

workflow_summary reads finite Hartree rows from actual steps.csv, joins them to
configured step names and real run/cache states, and reports each step's minimum
plus count/conformer/energy type. Missing data stays null, unsuccessful-cache
results are marked previous, and unit conversion is display-only. The embedded
summary refresh also refreshes the original status table to avoid stale state
after drivers that finish before the editor's first poll. Clipboard output uses
plain tab-separated display values through the native handler.

## User-selected UMA Python — 0.10.4

WorkflowRunner persists an optional UMA interpreter default, resolves typed
environment directories/tilde without resolving executable symlinks, and exposes
a native picker/import checker/explicit apply control. The normal save path
flushes pending per-step inputs and fills only missing FAIRChem backend_python
values; explicit apply replaces the current workflow's FAIRChem overrides.
Non-FAIRChem families and other engines are untouched. Raw YAML is parsed and
re-emitted only if a default needs insertion. The embedded Run panel exposes
per-step MLIP Python fields backed by the real options, not local display state.
The bridge check-python action runs the selected interpreter with subprocess
arguments and reports real imports/version/prefix/server dependencies. No UMA
installation path is hardcoded in application code.

## Skeletal layout and ring catalog — 0.10.5

SketchLayout in ChemCraftCore supplies terminal bond angle selection, atomic
zigzag-chain insertion and explicit SketchRingTemplate elements/bond orders.
MolecularDrawingCanvas keeps chain previews local until mouse-up and commits
one graph edit, reusing drawing Undo/3D generation. Terminal bond drags snap to
120-degree directions (linear for triple bonds), with Option override. The
SwiftUI toolbar renders original vector ring/chain glyphs and a visual ring
popover. Formal charge tools move to More without altering graph semantics.

## Draw preview lifecycle — 0.10.6

MoleculeDrawingStore publishes queued/error/version state. Debounced automatic
generation captures the drawing revision and detaches its completed debounce
Task before run() cancels previous work. Revision/generation guards still
prevent cancelled/stale jobs from replacing new geometry. Empty graphs clear
preview immediately. previewFrame uses a monotonically changing local geometry
ID, ensuring the Metal preview recomputes bounds for same-atom-count changes
without modifying main viewer frame identities or orbit rotation. DrawView
displays queued/running/error states directly in the preview panel, dims stale
geometry and retains its existing current-preview guard for transfer/copy.

## Remote files and workflows — 0.10.7

RemoteConnection owns saved Codable profiles, the remote browser/editor and
cancelable requests. Original remote_bridge.py invokes system OpenSSH with
argument arrays, BatchMode, a private multiplex socket and normal host-key
verification. Interactive authentication is delegated to a generated Terminal
command. The helper is shipped as source and executed in-memory by the selected
remote Python; no service is installed. Explicit non-login Bash setup avoids
another login startup sequence. Python paths may designate environment folders.

Structured JSON carries paths/data separately from shell commands. The fixed
bootstrap and executable are shell-quoted; profile setup is deliberately
user-authored Bash. Transfers verify SHA-256 and atomically replace a cache file
keyed by host/full path, retaining its original basename for parser detection.
Editor saves compare the loaded digest and use atomic replacement; symlinks are
refused for editing. Uploads validate relative names and create an exclusive new
workflow folder. No local executable paths are silently rewritten for a cluster.

remote_agent.py delegates validation/start/status/results to the remote installed
ChemRefine API. Remote launch requires explicit slurm dispatch and available
sbatch/squeue, and blocks missing input/template/executable/header warnings.
The existing local runner retains its local-only restriction. The detached
remote controller survives disconnects and owns the pipeline lock; canceling a
viewer request does not promise cancellation of submitted calculations. Request
and cleanup deadlines bound unresponsive SSH processes; no cluster-wide cancel
or scancel action is exposed.

## Persistent remote channel — 0.10.8

RemoteSSHSession owns one OpenSSH child with persistent stdin/stdout. The fixed
bootstrap enables remote_agent's newline-framed --chemviewer-serve loop inside
Python's argv, not as an argument to the outer Bash command. Directory changes
and workflow operations are serialized RPCs; Python imports/environment setup
remain warm. No additional remote service, port or package is installed.

RemoteConnection invokes the local helper only to prepare the initial SSH
arguments, interactive authentication or an upload manifest. It decodes remote
file contents, checks SHA-256 and atomically replaces its native cache. Session
identity includes host/Python/setup, excludes directory, and changes only when
connection settings change or the channel is explicitly closed/lost. No failed
mutation is automatically replayed. Cancellation closes only the owned channel;
stale replies cannot replace a new session. A 90-second watchdog closes the
child, with bounded termination escalation for that child only.

Pipe reads use POSIX read so short responses return immediately rather than
waiting for a length-sized FileHandle read to fill. A background dispatch queue
keeps stream IO/JSON decoding off the main thread. The helper catches per-request
errors and remains available for later RPCs. Directory listing uses scandir and
entry types rather than stat-ing every entry for file sizes. A bounded cache
keeps listing results for 120 seconds; Refresh bypasses it and mutations clear
it. The Parent button uses the returned parent path for cache reuse.

## Document workspace and persistent explorer — 0.10.9

DocumentTabs owns one WorkspaceStore per source identity (local URL or host/path).
Only the active store is injected into ContentView and commands. Models retain
per-file source/frames, undo/redo, selections, pinned measurements, appearance,
drawing graph and view state. Menu bindings resolve the current store at use
time rather than capturing a closed document. Opening an existing identity
selects it; close guards unsaved geometry/drawing state and explicitly clears
heavy data, including cached drawing results/history. Last-close leaves an empty
workspace. Tab layout/state is not persisted across application quit.

MoleculeMetalView compares document identity and viewport generation before
swapping a shared scene: saves old camera/label placement and restores the new
file's state. New source URLs reset initialization while same-file reload keeps
the view. Captures from an obsolete load generation cannot overwrite a new
file's state. Abstract follows the same file view; Draw has separately versioned
preview state. Dismantled views clear delegate, buffers, pipelines, drawables and
coordinator references; Source text previews clear detached text storage. Loaded
Image tab switches reuse a Metal view/mesh, and inactive playback/trajectory/Draw
workers are suspended. Parsed data/undo remain in RAM until close.

RemoteExplorerView uses lazily fetched tree nodes on the existing persistent RPC
channel. Folder expansion queues while another request owns the channel; cancel/
profile changes invalidate queued or stale updates. Settings/SLURM remain in the
existing sheet; file selection enters DocumentTabs directly. Remote xyzfile inputs
fetch explicit companions through the same session and pass filename→cache URL
mappings to the parser, avoiding source-path rewriting or directory traversal in
cache writes. Source/geometry values are retained; no calculation is executed.

ORCAInputParser lives in ChemCraftCore. It tokenizes quoted filenames/comments,
reads ordinary Cartesian rows/Fortran exponents and explicit charge/spin, converts
inline Bohr using0.529177210903Å and delegates XYZ parsing to the existing reader.
ParsedDocument has optional charge/multiplicity. Unsupported coordinate forms
are source-only or explicitly rejected, never fabricated. Input geometries do
not inherit calculation energies from companion comment lines.

## Explorer loading — 0.10.10

Connection identity invalidation now belongs to RemoteConnection.profile rather
than the settings sheet. RemoteExplorerView uses a cancellable task keyed by
profile/host/Python/setup, waits for busy requests, and loads missing root nodes
once per task. Failed requests keep an explicit manual Browse/Refresh retry;
there is no indefinite reconnect loop. Recursive rows share their root model.
All-file default, Home/Parent navigation and minimum list height avoid hidden
files and collapsed folder contents. Existing persistent SSH/cache is reused.

## Unified remote workflow editor — 0.10.11

LocalWorkflowView is the ChemRefine destination shell, preserving the local
runtime/browser and embedding RemoteWorkflowView for SSH execution. Connection
settings now contain only profiles/authentication/environment/text editing;
submission, status and upload actions moved to ChemRefine. Successful first RPC
on a newly established channel selects SSH mode, without overriding subsequent
explicit local selection on every request. File-menu workflow actions route to
remote path pickers while SSH mode is selected.

RemoteWorkflowRuntime owns a foreground SSH GUI wrapper, an SSH -N loopback-only
forward and a separately cached WKWebView. The wrapper passes an explicit config
to `python -m chemrefine gui --no-browser --port 0`; its stdin EOF terminates only
its own GUI child. Token URLs remain in private temporary logs/browser state,
not console/status/settings. Tunnel/server failure invalidates the editor;
profile identity changes stop its processes. Existing system SSH multiplexing
and host-key checks remain in force. No remote server installation is needed.

Remote folder/file pickers share persistent JSON RPC with the explorer. Creating
from a structure sends inputs to a new exclusive remote directory with SLURM,
relative paths and no Mac executable defaults. Upload retains its dedicated
local chooser by explicit name. Remote web /api/run requests are intercepted
and routed through native save + remote dispatch/scheduler/file preflight for
all supported launch actions/targets. Native Run/Resume follows the same path;
status reads saved results without saving pending drafts. Actual form/template
save runs against the remote GUI API, never the local chemistry runtime.

## SSH forwarding ownership and explorer ordering — 0.10.12

Reproduction demonstrated that a multiplexed `ssh -N -L` can exit0 while the
master still serves HTTP200. Version0.10.11 incorrectly monitored this setup
process as a persistent child and stopped the healthy GUI on its2-second poll.
The bridge now prepares explicit `ssh -O forward` and matching `-O cancel`
commands. Runtime waits for successful setup completion, probes HTTP readiness,
monitors only the owned foreground GUI session and cancels the exact forwarding
binding at stop. It never stops the user's SSH master or submitted jobs.

ExplorerOrder persists Name/Extension selection. Root and recursively expanded
folders share a directory-first comparator, lowercase extension grouping and
localized natural filename ordering. A double-click on the label changes the
root; the disclosure arrow retains tree expansion. Root navigation queues behind
an ongoing shared request with identity/cancellation guards, and keeps folder
caching/persistent RPC. Sorting itself makes no network requests.

## BosTMC catalog and candidate documents — 0.11.0

`BosTMCView` / `BosTMCStore` implement a dedicated native screening workspace,
with a shared source-host catalog, criteria, paginated table, selected-record
Metal preview, and raw descriptor/source inspector. The ordinary geometry sidebar
and navigation-key interception are disabled in this tab. A candidate preview
does not mutate the active molecular document. Opening a candidate uses a
`DocumentTabs` identity suffix derived from dataset settings and CSV row ID:
reopening the same record deduplicates, while distinct spin records remain
independent even when they point at the same XYZ. CSV integral charge and positive
multiplicity are applied after asynchronous parsing under a viewport generation
guard; geometry edits are not overwritten. Provenance is recorded as a document
warning; CSV descriptor energies are not injected into XYZ frame energies.

Original stdlib-only `bostmc_catalog.py` streams CSV into a private SQLite index
on the source host. Fingerprints use CSV absolute path, size and modification
nanoseconds. A background process and file lock serialize index creation; an
atomic rename publishes only complete indexes. Raw source strings coexist with
numeric shadow columns/indexes. Source changes invalidate the fingerprint;
malformed records fail rather than silently shifting descriptors. Optional
source-host cache location supports HPC storage policies. No source files are
modified and no scheduler job is submitted by indexing.

`remote_bridge.py` embeds this resource ahead of `remote_agent.py`; the existing
persistent SSH RPC handles catalog start/status/query/detail/files/export.
Local mode invokes the same resource with JSON request/response files. Generation
checks reject stale query/preview responses after source or selection changes.
Result pages contain at most 200 rows (native default 50); selected XYZ retrieval
uses the existing verified remote-file cache. Filters use bound SQL parameters
and whitelisted columns. Array aggregates parse JSON/Python literals and exclude
known atom/index keys from structured records; ambiguous structures need explicit
dataset validation. Filtered exports stream batches of 500 and retain all raw columns.
Associated Psi4 outputs are displayed as text, not parsed scientific results.

## BosTMC hybrid source and compact catalog — 0.11.1

CSV location and structure-file location are independent. `remote` selects the
catalog transport; `filesRemote` selects structure/output transport for a local
catalog. Local descriptors, statistics, filters and graphs never require SSH.
Embedded XYZ is parsed immediately from the selected CSV record; associated source
lookup is explicit. Filename-based geometries use `bostmc-resolve` with a small
refcode/multiplicity/filename record on the SSH host, requiring no remote CSV or
remote catalog index. The existing persistent transport/checksum cache is reused.

Schema fingerprint v2 stores scalar strings/numeric indexes in a compact candidates
table and source byte offsets/lengths in `payloads`. A binary-line CSV iterator
tracks multiline UTF8/CRLF records correctly. Large XYZ/MOL2/list cells remain in
the read-only source CSV; detail/export reconstruct the complete raw record through
a bounded seek. This avoids duplicating gigabytes of molecular content inside
SQLite pages used for queries. Source fingerprint checks reject a changed CSV.
Existing schema-v1 indexes are retained but not reused by v2.

Import collects finite numeric ranges/counts and categorical options once. Text
indexes use matching NOCASE comparisons; default refcode ordering uses its index.
Histogram requests aggregate 24 bins locally and are cached per source/property.
Graphs always identify the full-catalog population and selected raw descriptor;
orbital α/β levels and dipole components have separate units/plots. A native
Canvas avoids additional plotting or database dependencies. UI labels/grouping
are display metadata; filtering/export keys and raw values are unchanged.

## SSH master recovery without session destruction — 0.11.2

`remote_bridge.control_path` reads a validated per-host `.active` marker inside
the existing private owner-only control directory. Absent a marker, the original
stable socket is used, preserving compatibility. The marker admits only the
host-hash plus a 12-digit random hex suffix; symlinks/path traversal are refused.

Explicit authentication allocates a fresh socket, uses ControlMaster=yes,
ControlPersist=8h, ConnectTimeout=12, ServerAliveInterval=15 and CountMax=2.
A private pending file is atomically published as `.active` only after ssh -fN
success. Failure/cancellation cleans the pending file and leaves the previous
selection unchanged. Old sockets/masters are neither unlinked nor terminated.
Existing editor forwarding cancellation retains its originally prepared arguments.
Normal directory requests continue reusing one persistent helper. No remote action
or submitted calculation is replayed during recovery. The user SSH config is not
modified, and authentication remains exclusively interactive in Terminal.

## 0.12.0 — portable presentation boundary and release gates

The native SwiftUI/AppKit/Metal executable remains a macOS-only target. The
manifest now declares ChemCraftCore and ChemViewerPortable on every supported
host and adds the native executable only on macOS. PortableDocument exports a
versioned JSON presentation model and base64-embedded standalone HTML; source
text enters the DOM through textContent, never HTML interpretation. The Canvas
renderer owns only camera/display state, while shared parsers, source-frame
association, element colors, inferred bonds and XYZ writing remain in the core.
Browser distance uses equilibrium coordinates and has an independent water oracle.
It is a preview interface, not a complete replacement for the native app.

Apple-only simd imports were removed from the scientific/building module. Small
Double-precision VectorMath operations use standard-library SIMD3 and have
Cartesian/right-hand-rule oracles plus the original fragment rigid-transform
regressions. Existing macOS Float coordinate / Double energy boundaries remain.
Explicit app resource lists avoid shipping interpreter-generated bytecode; the
build replaces its generated resource bundle instead of retaining removed assets.

BosTMC type/view names and visible labels are corrected. Existing UserDefaults
keys, cache paths and document identity suffixes intentionally retain their legacy
spelling to preserve installed state and document deduplication. The synthetic
native catalog test now seeds a loaded document before checking that candidates
create independent tabs, avoiding an incorrect assumption about blank-tab reuse.

CI is a single dependency graph with a fail-closed release-gate. Core coverage
uses LLVM line data; Python helper coverage includes branches. Per-module floors
and source inventories must match. Every push, PR and merge-group receives the
checks. Protected main enforces PR/strict status/linear history and blocks force
pushes/deletion. See release-process.md for the exact support and approval policy.

Native packaging correction: all renderer, plotting and remote-helper lookups
now use ChemistryResources.bundle, preferring Contents/Resources. A packaged app
never falls back to SwiftPM's generated absolute development path; an incomplete
app returns missing-resource errors rather than the accessor's fatal trap.
`--resource-smoke-test` validates containment/all assets without starting the GUI.
The relocated ZIP gate also removes one temporary helper and verifies refusal.
This corrects a real crash in the separately downloaded CI app that was hidden
by local build-tree fallback, despite successful signing and compilation.

## 0.12.1 — BOS-TMC donor-element filtering

The display name is BOS-TMC; tab identifiers, saved preference keys, source paths
and legacy cache directories retain their previous values for compatibility.
Numeric categorical metadata orders by the indexed scalar value, fixing the
coordination-number dropdown's lexical ordering without rewriting source strings.

Cache fingerprint version 3 adds a compact `coordinating_elements` table keyed by
(element, candidate_id). The virtual `coordinating_atom` filter sends
`mode: elements_all` and explicit element symbols. Indexed membership clauses are
combined with AND, allowing additional donors. The source field is
`coordinating_atoms` (or singular `coordinating_atom` when that is the CSV header).
JSON/Python literal string lists and canonical scalar symbols are accepted;
malformed/missing lists fail closed. Neither molecular formulas nor geometries
supply missing donor information. CSV exports retain original columns and values.

The existing 118-element native periodic table now optionally binds a multi-select
list. The BOS-TMC dropdown remains open while elements toggle; Done/Escape closes
it, and Apply submits the criterion. Existing single-element builder selection
retains its arm-and-dismiss behavior. Local and SSH catalog helpers use the same
query implementation; reindexing uses a new cache without deleting version 2.

Catalog worker liveness uses a read-only Win32 process handle on Windows, with
explicit handle closure; POSIX hosts use signal zero. Windows signal zero is
CTRL_C_EVENT and must never be used as a liveness probe. Real child-process and
Win32 handle-lifetime regressions run with the portable catalog suite.

## Vibration freeze and displaced seeds — 0.13.0

ChemCraftCore/Vibration.swift owns the monotonic display clock and original
Cartesian displacement calculation. WorkspaceStore and the Metal viewport share
the same clock, so pause, extrema and displaced XYZ export use one signed phase.
Speed changes preserve phase; source/frame/mode changes reset it. The display
rate is independent of the signed physical frequency. The original frame and
mode remain intact; derived frames clear energy and energy-bearing comments.

The dedicated control row uses native AppKit buttons for accessibility and
physical-GUI regression. Paton instance alpha is a whitening mask, not opacity:
displacement arrows now use zero for this channel with dark violet RGB and
thicker shafts. Raw Metal source is copied into the resource bundle explicitly
for runtime compilation; Swift 6.4's default build engine otherwise attempts a
build-time metal compiler unavailable in Command Line Tools installations.

The macOS packager normalizes Swift 6.4's nested Contents/Resources bundle and
earlier SwiftPM flat resources to the existing flat shipped layout. The existing
relocated-resource and removed-helper negative controls remain unchanged.

Catalog status rechecks published index/terminal status after a worker exits,
closing a TOCTOU window where fast successful builds appeared stopped. Two
controlled interleaving regressions cover completed indexes and original errors.

Background catalog workers execute a unique private cache script rather than
placing the embedded helper in argv, keeping Windows launches below command
limits. Completed workers remove their script; launch failures remove it and
close the log handle. A padded 64 KB embedded source exercises the real child
process, and a failed-launch regression verifies cleanup on every platform.

## Native SDK identity and appearance — 0.13.1

The 0.13.0 local Swift 6.4 swiftbuild executable reported LC_BUILD_VERSION SDK
13.0 despite compiling against SDK26.5. Minimum deployment OS13.0 is distinct
from the build SDK. This changed native framework compatibility behavior: gray
panels, expanded menu labels and older-looking picker controls. The 0.12 local
binary identified SDK26.5; its theme/menu source had not changed in 0.13.

The packager now explicitly uses native SwiftPM and checks the executable's SDK
against xcrun's selected SDK before signing. Generated Info.plist records DTSDKName;
the relocated archive gate verifies that provenance and rejects a test copy
mislabeled SDK13.0, alongside the existing missing-helper negative control.
No restyling or vibration-control changes are needed to restore the earlier look.

Native artifact CI uses macos-26 with Xcode26.5, aligning the distributed app's SDK
with the accepted local appearance baseline. The portable/test matrix remains
on its existing systems. GitHub's [runner inventory](https://github.com/actions/runner-images/blob/main/images/macos/macos-26-arm64-Readme.md#xcode)
lists that Xcode and SDK on this image. The deployment minimum remains macOS13.

## Molecule editing corrections — 0.13.2 (2026-11-09)

Atom placement preserves clicked heavy atoms and attaches the chosen element;
clicking H replaces only that H at its existing coordinates. Explicit element
changes remain available in Coordinates. Fragment mode requires an ordered
fixed/moving bonded pair: select two atoms before choosing Fragment, or select
the fixed atom then the moving atom after enabling it. It never defaults to the
whole connected molecule. Ring bonds cannot define a detached fragment.

Select two atoms and press Control-B to toggle their bond. Double-click the
visible middle of a bond to remove it; use Control-B to recreate it. Connectivity
edits override inferred bonds, survive coordinate transforms, undo/redo, and
.cvproject save/reopen. XYZ stores coordinates only and re-infers connectivity
when reopened. These controls do not assign bond orders or optimize geometries.

Validation: regression checks cover ordered fragment boundaries, native mouse
and Control-B events, heavy-atom preservation, H replacement, connectivity
persistence and legacy projects. Physical GUI and release results recorded in
the handoff/release PR; automated builds alone are not interactive acceptance.


## Delete selected atoms — 0.13.3

In the molecule view, select atoms and press Delete (Backspace on a Mac keyboard)
or forward Delete. Only selected atoms are removed; Undo restores them. Text
editors and open sheets retain normal typing behavior. No selection is a no-op.
Native --manipulation-smoke-test checks both key codes, multi-atom removal, Undo,
empty selection and focused text editing. Release evidence is recorded in the PR.


## Connected motif selection — 0.13.4

Fragment mode selects the whole ligand connected to a clicked/dragged atom,
including H, while stopping at every metal. Chelating and bridging ligands remain
together; metals and other ligands stay fixed. A metal seed selects that metal
alone. Metal-free motifs use ordinary connectivity. Manual bond edits determine
membership. Source coordination bonds are retained; the cut is for traversal only.
For the optional one-side boundary workflow, select an ordered fixed/moving
bonded pair and use Build → Select Bond Side; ring boundaries remain invalid.
Fragment itself always selects the ligand at the last atom, even when two atoms were
selected beforehand.
Native --manipulation-smoke-test exercises rigid whole-motif dragging, switching
components, direct dragging from no selection, deleted-bond membership and Undo,
alongside the retained boundary, Delete-key and bond-editing checks. This
supersedes the mandatory-boundary behavior introduced in 0.13.2. Release evidence
is recorded in the release PR.

User clarification: stop at metals. --ligand-selection-smoke-test uses an
original explicit-bond Fe chelate/Ru-bridge graph, with separate OH/Cl ligands
and a metal-free CH component. Its independent expected ligand is atoms 1–5
(zero-based), including H; all other coordinates stay fixed under rigid drag.
Fixture: Tests/fixtures/integrated-building/synthetic-ligand-motif.cvproject.
Core ligand traversal and metal-policy tests accompany native click/drag, Undo,
unchanged-source and retained-coordination-bond assertions.


## Metal substitution and motif rotation — 0.13.5

Choosing a metal and clicking another metal replaces it in place, preserving
atom count, coordinates and current connectivity; H replacement and other
heavy-atom bonded addition remain available. Undo restores the original metal.
A ligand click retains whole-ligand selection with metal boundaries. A metal
click selects its complete attached motif while stopping at other metals, and
automatically chooses the clicked metal as the rotation pivot. A confirmed
large-graph bug counted distant spatial-cell candidates against the close-contact
budget, truncating bonds. The new axis rejection preserves the same pairwise
covalent-radius criterion while excluding distant candidates from that budget.
A synthetic 4,800-carbon lattice with a remote Cs reproduces the old failure
(11,654 rather than 13,520 bonds); the independent axial-neighbor oracle now
checks all 13,520 bonds, full ligand membership and rigid rotation. This is a
graph stress fixture, not an optimized chemical structure.

Use Rotate motif X/Y/Z ± and the degree field. Pivot supports group center,
attachment/first atom, world origin or Coordinating metal. The Metal picker
identifies the chosen coordinating atom when a ligand bridges multiple metals.
Motif transforms retain connectivity, keep other atoms fixed, clear stale energy
and support Undo. Native acceptance activates real rotation buttons and checks
90° coordinates around a non-origin Ru center and the ligand centroid, alongside
metal substitution and topology preservation. The provided private two-Li XYZ has two 21-atom motifs. Read-only native tests
select each by its metal and verify X/Y/Z 90° rotations with the other unit fixed,
exact Undo and unchanged source bytes. The private input is not redistributed.


## One main window for file opens — 0.13.6

Finder/Open With file events add tabs to the single main window. Reopening the
same file activates its existing tab without discarding edits. Batched opens
create one tab per unique path. With no visible main window, file opening shows
one window and retains existing in-process tabs. Startup file events queue until
the document collection is configured. The former WindowGroup could instantiate
multiple windows sharing the same DocumentTabs, duplicating the visible tabs.
The main scene is now a singleton Window; AppKit file events own URL routing.
Native --file-open-smoke-test sends actual Launch Services file opens, verifies
window/tab counts and retained edits, closes/reopens only its own test window,
and tests the startup queue. Hosted CI alone does not establish GUI acceptance.

## Right-drag camera rotation — 0.13.7

Right-drag updates unrestricted yaw/pitch; Shift-right-drag updates roll.
Selection clearing occurs on stationary right-button release, preserving selection
during camera rotation. No molecular coordinates are changed. The native
--animation-smoke-test checks >360-degree turns, reverse rotation, roll, retained
selection/geometry and GIF camera preservation. Physical-Mac isolated native animation and editing acceptance passed; 51 core
standalone regressions and three migrated building suites passed. SDK/resource
archive checks and both negative controls passed. Hosted XCTest and downloaded
artifact acceptance are tracked separately in the release PR.

## Metal-aware geometry cleanup — 0.13.8

The previous RDKit DetermineBonds path fails on Cu (Z=29) before optimization.
Automatic now bypasses RDKit valence assignment for metals, using tblite 0.8.0
GFN2-xTB/ASE BFGS (gas phase, nonperiodic, H–Rn). Nonmetal structures retain UFF
with a GFN2 fallback on bond-order/parameter failure; an explicit method selector
is available. Charge/multiplicity and fixed indices propagate. Energies retain
backend units (UFF kcal/mol, xTB eV); they are not assigned as electronic Hartree
energies to the edited frame. Connectivity, selection and Undo are retained.
Invalid electron/spin counts, dummy sites, overlap, missing backend, elements
above Rn, SCF failure, iteration limit, nonfinite/increased energy or moved fixed
atoms cannot apply coordinates. Cleanup cannot guarantee a chemically correct
minimum or applicability to every system. Update existing runtimes with
bash scripts/setup-chemistry.sh; pinned tblite is also in scientific CI.

Fixture Tests/fixtures/cleanup/copper-hydride.json is an independently constructed
CuH regression seed, not an experimental or high-level optimized structure.
A separate scalar bounded minimization using the raw tblite API (Bohr/Hartree)
is the numeric oracle for ASE BFGS (angstrom/eV); bond tolerance 0.015 Å, energy
0.001 eV and free force ≤0.05 eV/Å. Tests also cover Li/Fe/Pt, charge/open-shell
propagation, fixed atoms, nonconvergence, invalid input, fallback and backend
absence/corruption. Full Python suite: 118 tests, 3 optional proprietary fixture
skips; chemistry bridge line+branch coverage 91.25%, increased floor to 90%.
Native --metal-cleanup-smoke-test covers Cu cleanup, fixed atom, topology,
selection, exact Undo, invalid-spin refusal, cancellation and UFF water angle.
Physical Mac UUID-isolated cleanup/editing/ligand/vibration/Metal/export and
50-document-switch acceptance passed. The charged Cu(NH3)2+ synthetic fixture
copper-diammine.json also converges; raw-API energy and free-atom gradient checks
verify the reported eV and force threshold. Neither fixture establishes accuracy
against high-level quantum chemistry. Local 51 standalone core regressions,
three migrated building suites and relocated SDK/resource negative controls pass.
Full local XCTest is unavailable under CLT; hosted and downloaded-build outcomes
are tracked in the release PR.

Primary API/units/element documentation:
https://tblite.readthedocs.io/en/stable/users/ase.html
https://tblite.readthedocs.io/en/latest/api/python.html

## Rotate a fragment by dragging — 0.13.9

Enable Fragment dragging, then hold Option and right-drag an atom of the motif
to change its coordinates. Ordinary right-drag remains camera rotation.
The free gesture rotates rigidly about the selected pivot using screen-relative
axes. To turn a phenyl/substituent attached to a larger organic molecule, turn
off dragging, select the fixed-side atom then the bonded atom on the moving
side, and choose Build → Select Bond Side. Option-right-drag an atom on that side
to rotate around the attachment bond (0.5 degree per horizontal/vertical point).
The ring remains whole and the other side stays fixed. Ring-internal boundaries
are rejected; this workflow requires a bond that separates the graph.

The preview is renderer-local; release commits one undoable coordinate change,
retains connectivity/selection and clears stale energy. Camera, source file and
unselected atoms remain unchanged. Direct Fragment selection retains its existing
whole-ligand/metal-motif policy; use Select Bond Side to isolate an organic
substituent rather than its entire connected organic molecule.
Native --fragment-rotation-smoke-test uses an original substituted hexagon with
an independent 90-degree Cartesian oracle, fixed remainder, actual mouse events,
unchanged camera, topology preservation, Undo and free rigid-rotation checks.
Physical/native and downloaded release evidence is tracked in the release PR.


## Camera controls — 0.13.10

Right-drag now precomposes a normalized quaternion about the screen-space
axis (dy, −dx, 0). This keeps pointer axes fixed after roll and pole crossings;
it also makes each diagonal event a single rotation. The quaternion accompanies
legacy initial Euler angles in MolecularViewportState and animationRenderer.
Reset clears it and restores the initial centered fit. AppKit CameraButton
controls expose X/Y/Z ±15°, closer/further scale and reset. The orthographic
projection uses scale for apparent depth; molecular coordinates stay unchanged.
Left gestures only select, while explicit builder translation uses Control-right-drag
and Option-right-drag retains fragment rotation. See scientific-validation.md
for acceptance evidence and scripts/check-macos-camera.py for test isolation.

User clarification: middle-button drag pans the camera in the pointer direction,
including over atoms and while editing mode is enabled. It never edits molecular
coordinates or selection. Coordinate translation uses Control-right-drag only
while the explicit Drag toggle is on; disabling Drag prevents coordinate edits.
Ordinary right-drag rotates, left-click selects and Option-right-drag rotates a
fragment only while Drag is enabled. The top-toolbar Drag toggle shows its state.
The native camera regression checks pan displacement in points and confirms that
panning preserves orientation, scale, geometry and selection; disabled dragging
is also checked. Validation above predates this clarification unless stated below.


## Connected geometry editing — 0.13.11

ChemCraftCore GeometryEditor owns additive bond generation, new-contact comparison
and connected-side translation/rotation. Numeric fragment edits cut the edited
boundary; ligand traversal excludes all metals. Rings/overlapping branches refuse
transactionally. Atom-only primitives remain available to existing core clients;
the numeric inspector exposes fragment movement modes by default. Result topology
is pinned across numeric transforms. The AppKit/SwiftUI layer commits one Undo
snapshot, invalidates stale energies and renders explicit connectivity. Drag
preview remains local to Metal; optional new-contact inference runs once at
release against the gesture's original coordinates, retaining pre-existing manual
deletions. Explicit Generate merges all present geometric contacts instead.

## Pasted Cartesian coordinates — 0.13.12

`PastedCoordinates` in ChemCraftCore validates full XYZ trajectories or headerless
Element X Y Z rows in angstrom, normalizes element symbols/atomic numbers and
rejects nonfinite coordinates, unknown elements and empty frames. Full XYZ keeps
comment/energy/frame semantics. Headerless rows require exactly four fields.
Input is bounded to 10 MB, 10,000 atoms/frame and 500,000 atoms total. XYZ parser
reservation is bounded by available lines so a corrupt count cannot reserve an
unbounded atom array. The native paste sheet uses ordinary text editing and an
explicit clipboard read; Render validates before creating a separate unsaved
DocumentTabs workspace. Original tabs, edits and clipboard contents are retained.

## Direct Coord-tab paste — 0.13.13

The Coord tab now always contains a multiline coordinate paste area, including
an empty workspace. Click it, press Command-V and Render; no Edit menu or dialog
is needed. Full XYZ or Element X Y Z rows in Å open a new unsaved document tab.
The existing row editor remains below the paste area in a resizable split.
Malformed input stays inline; original documents and edits remain available.
This supersedes the 0.13.12 Coord action that opened a dialog. The optional
Edit-menu and toolbar dialog remain available. Core parsing and units are unchanged.


## Selected hydrogen visibility — 0.13.14 (2026-11-18)

With Hydrogens off, selected H atoms remain visible; unselected H atoms hide.
All selected hydrogens are retained, including a selection mixed with heavy
atoms. Deselecting an H hides it immediately; turning Hydrogens on restores all.
RenderScene.isAtomVisible supplies the common rule for Metal atom/bond rendering,
displacement arrows, captions, atom/bond picking and image/animation exports.
A bond is visible only when both endpoints are visible. Molecular coordinates,
connectivity, parser values and source files are unchanged by the display toggle.

The native hydrogen-visibility smoke uses original synthetic O/H/H coordinates,
actual mouse selection/deselection, live caption counts, bond picking, multiple /
empty / heavy-only selections and exported Metal pixel differences. Validation
outcomes are recorded in the handoff after execution. Full XCTest requires Xcode;
the installed Command Line Tools cannot supply XCTest.

GIF renderers preserve the selected H visibility separately when clearing orange
selection highlighting, including the second renderer used for style refitting.
The new smoke checks both renderer copies and submits an offscreen Metal frame.

## Viewport reactivation recovery — 0.13.15

MolecularMTKView observes app activation and its own window's key, occlusion
and deminiaturization notifications. It coalesces them onto the next main-queue
turn, refreshes size-dependent render targets and explicitly draws a frame for
a visible attached renderer. Static scenes retain on-demand rendering; animated
scenes retain their display loop. Dismantling removes observers, and pending
callbacks check rendering resources before acquiring a drawable. No scientific
state or camera reset is involved.

## Reaction mechanism composer — 0.14.0

The native draft survives navigation among ChemRefine, BOS-TMC and Image.
Catalyst capture uses the catalog's resolved XYZ and source metadata. Builder
capture snapshots a complete frame or selected atoms in source row order.
The exporter writes relative paths and generated ORCA or UMA starter templates
in a staging directory. The local Python bridge serializes the YAML, loads
it through the installed ChemRefine schema and checks directory expansion
before publishing the folder. Single entries use `input`, and lists use separate
`input_dir` slots. ChemRefine owns Cartesian expansion, chemistry planning,
atom correspondence, optimized endpoint handoff, calculation and reports.
The optional runtime remains separately packaged. It is pinned to the published
mechanism revision of the user's ChemRefine fork.

## ChemRefine destination header — 0.14.1

The segmented destination picker and its label share their intrinsic width.
The SSH hostname sits in a separate single-line field with middle truncation
and a tooltip. Header actions use intrinsic button widths. Compact layouts
give the destination control its own horizontal row.

## Multi-calculation reaction stages — 0.15.0

Each reaction stage stores four independent ordered calculation lists.
ChemViewer reads the installed ChemRefine engine registry and model schema
through the existing local workflow bridge. Each engine supplies its
operations, template suffix, starter text and declared options. Native
fields set common choices. Contextual YAML mappings merge into the generated
document with broader overrides applied last. The same merge runs for preview
and export. ChemRefine validates the schema and expands variants before the
folder is published. Generated templates use distinct branch and step paths,
and a custom package-relative template root receives the generated files.

Each stage remembers the selected calculation group. Endpoint lists start empty.
An unset operation prompts for a choice, while an explicit “Infer from input”
omits the operation from YAML. Method and model text belongs to its calculation
and survives engine changes.

The mechanism form and YAML share a resizable split view. Live rendering and export share the package builder, override merge and deterministic YAML emitter. The draft path accepts incomplete fields. Export enforces source, template, schema and variant checks. Edits invalidate the clipboard action until the debounced preview refresh completes.

## High-resolution graphics export

PNG and GIF use the viewport's Metal pipelines with offscreen color and depth
targets sized in output pixels. PNG uses the live camera, scene, and projected
overlays. ImageIO records the selected DPI independently of raster size.
GIF uses an isolated renderer with fixed framing. Rotation composes a
right-handed, molecular-axis rotation with the starting view about the fitted
geometry center. Samples span one turn with the endpoint excluded, and atom
positions and distances are invariant. Captions and measurement guides are
projected for each view and scaled when drawing into the larger raster.

Fixed-scale GIF framing uses the same animation center as automatic fitting.
The square orthographic projection spans two view units, so a selected width
of W ångströms uses a view scale of 2/W and yields N/W pixels per ångström at
resolution N. The depth interval expands when needed at high magnification.

## Copying 2D structures

The draw canvas and clipboard bitmap share the AppKit bond and atom painters.
Copy uses the committed MolecularSketch and its atom bounds. The offscreen
white canvas renders at up to three pixels per drawing unit, capped at 3072
pixels on the long edge. A single pasteboard item carries PNG and TIFF.
