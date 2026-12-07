# Feature parity matrix

Status meanings: **Implemented** has source; **Tested** passed a meaningful test;
**Partial** handles a bounded subset; **Blocked** lacks required environment or
artifact; **Not started** has no implementation. “Implemented” does not imply
parity or daily-use readiness.

## Current platform status — 0.12.0 (2026-10-23)

The task-oriented [feature guide](user-guide.md) and [portable support matrix](portable-viewer.md)
are the current entry points. Historical milestone tables below retain their
original evidence dates; “no Mac host” entries in the initial table are superseded
by later recorded native releases and do not describe the current Mac environment.

| Capability | Native Mac | Windows/Linux portable preview |
|---|---|---|
| XYZ, ORCA output/input, Gaussian Cartesian subset | Implemented, core regressions | Same core; genuine Linux XCTest/CLI pass locally; hosted Windows XCTest47 verified; full required CI tracked in PR1 |
| Atom/bond display, camera, source, trajectory | Metal; native regression | Offline browser view; real Chromium regressions pass on Mac |
| Negative modes / printed vectors | Animation and optional arrows | Animation, source-frame binding; no arrows |
| Energies | Abstract, explicit conversion, plots | Absolute Eh plot, JSON/XYZ; missing values remain absent |
| Coordinates/project editing, builder, drawing, UFF | Implemented with bounded native tests | Pending |
| Measurement annotations | 2/3/4 atoms, persistent labels, exports | Two-atom distance only |
| PNG / GIF / Matplotlib figures | Implemented | Viewport PNG only; XYZ and versioned JSON available |
| BosTMC, SSH explorer, ChemRefine | Native panels; external-service limits documented | Pending equivalent UI |
| Automated coverage | Per-file core + Python floors; app packaging | All-platform core/CLI/browser/packaging CI added |
| Branch safeguards | Main requires PR and up-to-date release-gate; force push/deletion blocked | Same repository policy |
| Full cross-platform 1.0 | **Not established** | Physical desktops, packaging/runtime delivery and missing UI workflows remain |

## Historical initial inventory — 2026-10-16

| Capability | macOS implementation | Test status | Gap / next acceptance test |
|---|---|---|---|
| Native ARM64 app bundle | Implemented build/package script | Blocked: no macOS host | Build, launch, reopen on Apple Silicon |
| macOS open panel | Implemented | Blocked: no macOS host | Open/deny/cancel and security-scoped URLs |
| XYZ single/multi-frame | Implemented | Swift test not run | Build on Mac; compare 23 installed XYZ files |
| ORCA Cartesian geometry | Implemented | Oracle tested | Compile Swift; compare all installed ORCA files |
| ORCA energies | Position-based frame association implemented | Oracle tested; new Swift test not run | Large multi-job/optimization corpus comparison |
| ORCA frequencies | Last compound-job section implemented for observed layout | Oracle tested; new Swift test not run | ORCA 5/6, NumFreq, OptTS, imaginary cases |
| ORCA mode vectors | Implemented for observed block layout | Oracle tested | Block paging, large molecules, missing modes |
| ORCA IR intensity | Implemented for observed layout | Oracle tested | Unit labels and additional ORCA variants |
| Metal atoms/bonds | Implemented prototype | Blocked: no macOS host | Depth, picking, Retina, 10k/100k atom benchmarks |
| Rotate/pan/zoom | Implemented; screen-relative right-drag, axis buttons and centered reset (0.13.10); historical evidence below | Blocked: no macOS host | Gesture/trackpad regression |
| Vibration animation | Implemented | Blocked: no macOS host | Visual/vector comparison against Windows |
| Displacement-vector arrows | Implemented in Metal | Swift/UI test not run | Direction/scale comparison against Windows |
| Imaginary-mode marking | Implemented | Swift test not run | Real TS fixture and sign convention |
| Geometry trajectory controls | Partial: frame selection and 0.5 s play/pause | Not tested | Mac playback, energies, convergence graphs |
| Atom selection | Implemented CPU screen-space picking and four-atom ordered selection | Swift/UI test not run | Retina/depth/overlap picking tests on Mac |
| Distance/angle/dihedral readout | Implemented with Windows sign/order convention | Python oracle passed; Swift test not run | Mac click-selection acceptance test |
| Bond selection | Not started | — | GPU ID-picking tests |
| Cartesian coordinate editing/undo | Partial: coordinate table and undo | Swift test not run | Mac UI test, export, multi-step undo |
| Internal-coordinate editing | Core bond-length operation only | Swift test not run | Angle/dihedral and fragment-side transforms |
| Fragments and symmetry | Not started | — | Clean-room fragment DB and symmetry tests |
| Gaussian parser | Not started | — | Geometry/frequency/fchk fixtures |
| Q-Chem/NWChem/GAMESS/Molpro/ADF | Not started | — | Per-format fixture matrix |
| CIF/PDB/SDF/Molden/VASP/QE | Not started | — | Per-format structural tests |
| Cube/volumetric parser | Not started | — | Grid/unit/endian validation |
| MO/density/ESP surfaces | Not started | — | Marching-cubes numerical/visual tests |
| Orbital energy diagrams | Not started | — | Occupancy/spin/energy comparisons |
| IR spectrum plots | Partial: sticks plus Gaussian/Lorentzian broadening | Swift test not run | Export and Windows contour comparison |
| Raman spectrum plots | Not started | — | Activity-to-intensity conversion and laser units |
| TDDFT/UV-vis/CD/NMR | Not started | — | Property-specific fixtures |
| PES/IRC/NEB | Not started | — | ORCA 6 reaction-path validation |
| Tables and data export | Not started | — | Round-trip and unit tests |
| Image/animation export | Not started | — | Pixel/metadata/frame tests |
| xTB integration | Not started | — | Version capture and reference calculations |
| Official Mac ARM repair | Static artifact inspected; runtime blocked | Missing target Mac/crashes | Run diagnostic collection on target Mac |
| Official Mac Intel/Rosetta | Static artifact inspected; runtime blocked | Missing target Mac | Architecture and workflow matrix |
| Windows GUI reference audit | Partial, evidence-backed | Menus, XYZ, camera, measurements, ORCA modes/trajectory, orbital dialog, exports, Gaussian PES tree and IRC roots observed | Focus-safe IRC retest, IR activation, vector incident, complete NEB and ORCA OptTS fixture remain |
| Deep REA native audit | Partial: Ghidra 12.1.4 analyzed immutable PE | Protector blocks feature mapping | Authorized runtime evidence or unprotected vendor build |

## Release gate

A feature can move to **complete** only when its implementation is exercised on
Apple Silicon, scientific outputs match an independent oracle/reference within
documented tolerances, interactive behavior has a reproducible GUI procedure,
and limitations are recorded. The present repository does not meet the release
gate for daily full-parity use.

## Local Mac validation update (2026-10-19)

The table above contains historical Windows-session statuses. ARM64 packaging and strict signature checks now pass on this Mac. Eleven standalone core regression methods and the packaged live-Metal integration check pass; genuine XCTest is still unavailable under Command Line Tools. XYZ/ORCA parsing, Windows line endings, frequency geometry binding, negative-mode data, coordinate undo, selection propagation and animation/pause have automated local evidence. Human-visible rendering/gesture/dialog rows remain pending; no full-parity release is claimed. See `mac-validation-2026-10-19.md`.

## Rendering and interface revision (0.2.0)

Image/Abstract/Source/Coord/Image/Abs are now implemented; summary navigation, source viewing, coordinate Apply/Undo, camera controls and display schemes are exposed. GPU atoms/bonds now have true depth, shaded meshes and antialiasing. Viewport PNG export and order-independent atom overlap passed packaged automated checks. Actual tab screenshots were inspected; physical gesture/dialog acceptance and large-system performance remain pending. Fragment building and the remaining scientific feature matrix are still incomplete. See `rendering-and-ui-2026-10-19.md`.

## 0.3.0 energy/editing update

Implemented: ORCA SCF/final-energy provenance, XYZ comment energies with explicit unit selection, Abstract energy/structure browsing, arrow navigation, unlimited selection, second-only/symmetric distance editing, A–B–C angle editing, per-geometry Undo and Matplotlib energy-profile export. Sixteen core cases, three plotting tests and packaged control/GPU workflow checks pass locally. Full manual gesture/dialog acceptance, multidimensional PES inference and bonded-fragment propagation remain outside this update. Details: `energy-and-editing-2026-10-19.md`.

## 0.4.0 update

Implemented and locally exercised: ORCA enthalpy/Gibbs/ZPE extraction and complete-correction sums, clean numeric Abstract copying, coordinate TSV/XYZ copying, right-click deselection, symmetric angle editing, atom/connected-fragment/whole-geometry dragging, boundary-pair fragment detection, ±X/Y/Z rigid rotation/translation, pivot choice and one-step gesture undo. Nineteen core cases and all three packaged workflow checks pass. Fragment construction/manual bonds and arbitrary ring subgroups remain unfinished. See `thermochemistry-and-manipulation-2026-10-19.md`; historical earlier table statuses are superseded only for these bounded features.

## 0.5.0 update

Optional bond-length/angle/signed-dihedral overlays and PNG annotations are implemented and locally exercised. Four-atom measurement has an explicit panel readout. Mouse grab rotation is corrected, per-event document updates removed, and static GPU-instanced meshes replace CPU triangle regeneration. Nineteen core cases and four packaged workflow checks pass. Local 500-atom CPU submission median 17.05 → 1.17 ms; broad large-system/manual input acceptance remains pending. See `measurements-and-smooth-drag-2026-10-19.md`.

## 0.6.0 update

Paton is the default native appearance; all prior styles remain selectable. Multi-geometry and normal-mode GIF export now share the Metal renderer and preserve the current viewing angle, with fixed full-animation framing, configurable size/rate, looping, ping-pong and cancellation. The Paton implementation adapts xyzrender styling rather than invoking its SVG engine. Programmatic native-Mac export and interaction checks are recorded in [the release notes](paton-and-gif-2026-10-19.md); broad manual acceptance and full parity remain pending.

## 0.6.1 — uniform shading by distance

At the user’s request, depth fog is disabled for both atoms and bonds. The shared native render path now sends zero fog weight, so farther objects retain the same element colors and surface gradient as nearer objects. This applies to the viewport, PNGs and GIFs. Paton palette, outlines and radial shading remain. Verify by rotating a deep structure and comparing near/far atoms of the same element. This supersedes the 0.6.0 depth-fog behavior.

## 0.6.2 — measurement labels and slower GIFs

Select 2 atoms for length, 3 for angle (B is the vertex in A→B→C), or 4 for a signed dihedral, in order. Choose File → Export Animation as GIF… and enable **Include measurement label and guides**. The current ordered selection supplies one measurement per GIF. Its numeric value and projected guides are recomputed from each frame's actual coordinates, including sinusoidal frequency displacements. Labels use Å or degrees, retain the viewer’s angle, and use the same guide/dihedral-plane drawing as the native view. The toggle starts enabled when the viewer’s measurement overlay was enabled. Labels require stable atom ordering and matching element sequences across trajectory frames. If a selected angle/dihedral is undefined in a frame, export reports an error rather than writing a misleading value; temporary output is removed and any existing destination remains intact.

Playback speed offers Normal, Half, Quarter and Eighth; Half is the new dialog default. Frame-rate choices now include 1 and 2 fps. Every frame is retained; GIF delay is `1 / (fps × speed)`, with an approximate loop duration shown. GIF centisecond quantization/player behavior may slightly change actual timing. These choices apply to both trajectories and frequencies. Display speed remains illustrative, not physical vibrational time. Coordinates, amplitude and camera orientation are unchanged.

## 0.7.0 MoleculeView integration

The full reconciliation of the two independent apps' implemented features is in [moleculeview-integration-2026-10-19.md](moleculeview-integration-2026-10-19.md). Fragment templates/import/attachment, topology editing, legacy/new saved projects, redo, bond-axis numeric transforms, captions/H visibility, live speed, Gaussian geometries, earlier compound-job mode association and classic shell are now in ChemViewer, retaining its previous analysis, editing, rendering and GIF features. This unifies the implemented features of both apps; it does not claim complete Chemcraft parity.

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

### 0.8.2 XYZ energies
ORCA trajectory comments with whitespace-separated `E <value>` are recognized in addition to `Energy=` fields. Tested with synthetic frame/provenance and exponent regressions and every energy in the reported 12-frame trajectory; user data remains local.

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

## Draw and persistent labels — 0.10.0

| Capability | Implementation | Validation / boundary |
|---|---|---|
| Multiple persistent distance/angle/dihedral labels | Per-frame pins independent of selection; individual remove/drag; PNG and GIF | Native four-label/deselect/tab/drag/export and geometry-update/undo gate |
| Full Draw tab beside ChemRefine | Native 2D canvas and Paton 3D preview | Native mouse-drawn ethanol and benzene → real RDKit 3D + completed Metal frames |
| Explicit drawing chemistry | Single/double/triple bonds, rings, elements, charge, wedge/dash | Core graph and Python formula/geometry/stereo oracles |
| Local 2D → 3D | RDKit ETKDGv3 + optional UFF, explicit H | One conformer; full conformer search and quantum optimization not claimed |
| Drawing import/save | SMILES, Clean 2D, own graph JSON, copy SMILES/XYZ | Chiral/E/Z/explicit-H/radical round-trip tests; no MolDraw design-file compatibility |
| Persistent draft and cancellation | Independent drawing history; background revision-checked process | Native tab/undo/redo/auto-preview/immediate-cancel/undoable viewer transfer |

Pins persist in the current open session per geometry. Loading another document
starts a fresh annotation set; .cvproject does not yet serialize labels. Deleting
an annotated atom removes the affected annotation, with geometry Undo restoring
it. Unsupported isotopic input is rejected rather than losing isotope metadata.

## Centered captions and executable ChemRefine workflows — 0.10.1

| Capability | Status/evidence | Boundary |
|---|---|---|
| Atom numbers/element labels centered on spheres | Native pixel bounds for H/I/Cl/O12/Ru123 and projected atom centers; actual PNG inspected; GIF regression passed | Common renderer path for viewport/PNG/GIF, no caption background boxes |
| Native Run ChemRefine | Actual detached two-step PySCF calculation, energy/result files, live log/status, server-shutdown survival | Full run from step 1; recovery/Resume remains in embedded editor |
| Save current editor before run | Native unsaved basis change and new second step/template tested | YAML saved before template so newly added steps resolve correctly |
| Workflow readiness | 11 Python runner tests; missing inputs/templates/ORCA/weights/backends and GPU budget refusal | Checks declared engine requirements; custom Python templates can have additional imports/runtime requirements |
| Backend installation | Real isolated PySCF backend provisioned; selected missing extras only | UMA/other gated weights still require user access; unused backends are not preinstalled |
| ORCA execution | Blocked on this Mac: user confirmed not installed | Official installer/account download required; no real ORCA/MPI calculation claimed |

## ORCA 6.1 installation compatibility — 0.10.2

- Complete 6.1.1 helper layout accepted; legacy helper layout retained.
- Missing required job header blocks execution before a driver is launched,
  including local dispatch.
- Chemistry integration suite: 26 tests passed, including both helper layouts
  and missing-header launch refusal. ARM64 build/core and native workflow gates
  passed. See the current execution validation record for actual engine runs.

Actual native serial ORCA 6.1.1 H2 HF/STO-3G pipeline now passes: normal
termination, one survivor, zero failures, -1.116759307204 Eh; independent
PySCF reference differs by 1.9243e-10 Eh. UMA CPU single point independently
matches fairchem and stretched-H2 optimization converges. These supersede the
0.10.1 ORCA installation blocker; parallel ORCA/MPI remains untested.

## ChemRefine dashboard — 0.10.3

Bottom-right Run/Resume/recovery now display native confirmations and use the
same live-editor save/check/model/ORCA environment path as native Run. Optional
step targets are preserved for targeted actions; run locks remain owned by
ChemRefine. A step summary shows names/fallback Step N, engine/status, minimum
reported energy, units, energy type and conformer/count. Missing results stay
blank; prior unsuccessful-cache rows are labeled previous. Unit selector and
copy table supplement existing per-conformer results. Upstream files unchanged.

## UMA environment selection — 0.10.4

Native persisted default/picker/check/apply and editable per-step MLIP paths are
implemented. Default-only filling preserves explicit overrides and other engine
families; explicit apply intentionally replaces current workflow UMA paths.
Raw YAML insertion and pending typed-input flushing are supported. The actual
installed UMA interpreter/imports were checked successfully; model readiness is
still performed at run time. See uma-environment-settings-2026-10-20.md.

## Skeletal drawing improvements — 0.10.5

Tested zigzag carbon-chain dragging and 120-degree terminal extensions, local
preview/one Undo, visible benzene/saturated ring glyphs and a 14-template ring
palette including unsaturated/heterocyclic structures. All 14 placed templates
passed native local 3D generation with independent expected formulas. Formal
charge editing is under More; source charge data is retained. This adds regular
ring/vertex attachment, not automatic bond-fused rings or full ChemDraw parity.

## Draw preview reliability — 0.10.6

Native-tested automatic rapid chain edits, same-count ethanol/ether isomer
changes verified against actual Metal scene atoms/geometry ID, cancelled-result
refusal, invalid-valence error/recovery and clearing old geometry. Queue, running
and generation errors are visible in the 3D panel; stale geometry is dimmed and
transfer remains disabled. This does not generate a valid conformer for invalid
chemical connectivity; such inputs are reported and can be corrected/retried.

## SSH access and remote SLURM — 0.10.7

Implemented configurable saved SSH profiles; interactive Terminal authentication;
remote directory browser; automatic file caching/refresh; explicit text editing;
new-folder workflow uploads; remote environment/preflight checks; detached
ChemRefine Run/Resume; manual/10-second status refresh and copied Hartree results.
Unit transport/API tests use local fixtures and mocked dispatch, not a scheduler.
A native macOS sheet acceptance test passes; live ORCD authentication, Python/
ChemRefine 2.0.0, scheduler-command availability and home listing were verified.
See remote-connections-2026-10-20.md for final transfer evidence and limitations.
No actual SLURM calculation has been submitted/validated by this release; cluster
headers, engine paths and dependencies remain user-configured. This is cached
file access, not a mounted remote filesystem, and companion files are not synced.

## Remote navigation responsiveness — 0.10.8

Tested persistent SSH/Python RPC channel, two-minute recent-folder cache with
explicit Refresh, reduced directory metadata work, connection/timing indicator
and explicit Disconnect. Native tests verify reuse/error recovery/cache/refresh/
file integrity/reconnection. Live ORCD same-process requests measured1282ms first,
11ms warm and <1ms cached in one sample; folder/server conditions may differ.
Authentication expiry still needs login. No new SLURM scientific execution
validation is claimed; no jobs were submitted for these performance checks.

## File workspace — 0.10.9

Native-tested persistent remote tree with geometry/frequency explorer retained,
XYZ/output/ORCA-input document tabs, local multi-file opening/dedup and remote
host/path dedup.50loaded switches share one renderer/mesh while preserving
camera/zoom/labels/selection and independent edits/undo/drawings. Inactive workers
pause; detached GPU/text state and closed document data are cleared. Cmd-W closes
the active tab; unsaved geometry/drawing close is guarded. Data remains in RAM
for open tabs; tab/session restoration after quit is not implemented.

ORCA *xyz Cartesian, inline Bohr conversion, charge/spin and explicit xyzfile
companions are parsed. Live ORCD test opened remote XYZ and an input with its
companion as separate tabs without a modal. Templates/internal/%coords can show
Source; expression/annotated rows and Bohr xyzfile are not converted. Multi-input
charge/spin apply to the first block with a visible warning. No input energies
or real SLURM execution are inferred/claimed. See document-workspace-2026-10-21.md.

## Explorer initialization — 0.10.10

Sidebar initialization now waits for busy connection requests and follows
connection identity changes. All files default visible; parent/home controls
and loading/empty/filter states added. Native regression covers busy mount,
missing cached nodes, empty child, connection changes and helper reuse.

## Unified SSH workflow destination — 0.10.11

Remote ChemRefine generation, editing, cluster file/template pickers, upload,
SLURM preflight/Run/Resume/status and step-result copying now live in ChemRefine.
Local execution/editor remains available through the same tab's Run on selector.
SSH settings is a compact connection-only sheet. Live remote GUI, remote drafts,
creation and non-SLURM rejection tested; local actual PySCF workflow/dashboard
regression passes. A real SLURM calculation is still not scientifically validated.

## Remote stability/navigation — 0.10.12

Corrected false editor disconnection after successful multiplex forwarding setup.
Explicit per-binding forward/cancel ownership; remote idle/draft/HTTP survival
regression extends beyond the monitor interval. Explorer adds persisted Name or
Extension sorting for roots/children and native-tested double-click folder entry
with cached return on the same helper. No new SLURM scientific validation.

## BosTMC screening — 0.11.0

Implemented independent catalyst-candidate browser for local or SSH-hosted CSVs:
background source-host indexing, configurable cache location, all-column AND
criteria, numeric/array/text/missing-value filters, sorting, column selection,
pagination, raw descriptor copy, filtered CSV export, native XYZ preview and
associated Psi4/MOL2 source inspection. Spin-state records remain separate;
opening a viewer document propagates CSV charge and multiplicity without merging
states that share geometry paths. Existing molecule editing/analysis remains
available after opening the candidate.

Tested with the supplied 43-column schema and independently generated synthetic
records, including a native 7-atom geometry, two spin states, exact energy strings,
and real SSH transfer/index/query/export. No actual BosTMC scientific record or
large production CSV has been validated: SSH CSV/root paths are still pending.
Psi4 scientific-output parsing, catalytic-activity prediction, automatic
mechanistic ranking and dataset-specific semantic interpretation are not claimed.

## BosTMC local descriptors / remote structures — 0.11.1

Implemented independent local CSV/SSH file sources, compact offset-backed indexing,
NOCASE index-aligned text filters, cached scalar histograms, scalar-only grouped
filter menus, dataset-derived category dropdowns, two-ended numeric sliders with
exact limits, and selected-molecule distribution/orbital/dipole graphs. Removed
whole-molecule lists, XYZ/MOL2 and geometry details from filter/table UI; preserved
all source values in copy/export and retained metal-only scalar charge/spin fields.
Embedded XYZ previews work offline; SSH output discovery is explicit/on demand.

Actual supplied 263,235-record/2.7 GB catalog and synthetic compatibility tests pass
locally. Native slider drags and GUI/graph acceptance are recorded in validation.
New hybrid file resolution is tested with synthetic spin-folder files; this release
does not claim an authenticated lookup of the actual BosTMC HPC output folders,
whose saved root was found but whose live SSH request timed out. Source-only Psi4 inspection remains unchanged.

## SSH stalled-master recovery — 0.11.2

Fixed explicit Authenticate reusing the same stalled master. Fresh private socket
publication is conditional on successful authentication; cancellation preserves
previous selection. Master-level keepalives are explicit. Existing jobs, masters
and SSH configuration are unchanged. Native persistent transport/cache regression
and 73 Python tests pass, including successful/failed publication and old socket
preservation. Actual connection authenticated, but trivial commands and SFTP still
stalled outside the application; successful live remote browsing is not claimed.

## 0.12.1 — BOS-TMC name, numeric categories and donor filter

The panel/tab name is BOS-TMC. Coordination-number categorical options sort by
numeric value. A coordinating-atom periodic-table dropdown supports multiple
required elements: all selected elements must occur in the declared donor list;
extra donor types are allowed. N and Na are distinct. The same indexed filter
runs locally and through the remote helper, combines with existing criteria and
preserves source CSV export. Missing donor data is excluded without inference.
The version 3 cache requires reindexing once and retains old caches. Existing
single-element builder behavior and saved user settings remain compatible.

## 0.13.0 — vibration freeze, extrema and arrow contrast

Implemented visible vector toggling, current-phase freeze/resume, positive and
negative extrema, and separate frozen displaced-XYZ export. Source structures,
frequencies, intensity/activity values and modes are retained; derived seeds
carry no calculated energy. Dark violet arrows fix the Paton alpha-mask
whitening bug. Independent core arithmetic/clock regressions pass via the
standalone runner. Native button/renderer checks pass for all five styles, along with general
Metal/export, 50 document switches and GIF regressions. Hosted release gates
remain pending.
No optimization convergence or imaginary-frequency removal is guaranteed.

## 0.13.1 — restore 0.12 native appearance

Corrected a build-SDK identification regression rather than changing the theme.
Physical comparison of synthetic water in actual 0.12 and 0.13 executables
reproduced white/compact versus gray/expanded native controls. A rebuilt 0.13.1
with correct SDK26.5 metadata restores the white panels and compact controls.
Violet vectors, freeze/resume, both maxima and displaced XYZ remain intact and
pass their native checks. Build/archive SDK identity is now gated; hosted and
downloaded artifact evidence is recorded in the version's release PR.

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

Implemented: screen-relative right-drag in every direction, six native X/Y/Z
±15° camera buttons, closer/further arrows, zoom and centered original-view reset.
Left-click selects; left-drag moves neither camera nor geometry. Explicit
coordinate translation uses Control-right-drag; Option-right-drag rotates fragments.
This supersedes earlier Option-left-drag pan / left camera gesture descriptions.
Native acceptance and its environment limits are recorded in
scientific-validation.md; this does not establish broader Chemcraft parity.

User clarification: middle-button drag pans the camera in the pointer direction,
including over atoms and while editing mode is enabled. It never edits molecular
coordinates or selection. Coordinate translation uses Control-right-drag only
while the explicit Drag toggle is on; disabling Drag prevents coordinate edits.
Ordinary right-drag rotates, left-click selects and Option-right-drag rotates a
fragment only while Drag is enabled. The top-toolbar Drag toggle shows its state.
The native camera regression checks pan displacement in points and confirms that
panning preserves orientation, scale, geometry and selection; disabled dragging
is also checked. Validation above predates this clarification unless stated below.

Clarified mapping: local native camera/pan/gate, manipulation, ligand, fragment,
smooth and tab checks PASS; downloaded implementation app camera/editing/general
checks PASS. See scientific-validation.md and PR23 for final CI evidence.


## Bond generation and whole-fragment numeric edits — 0.13.11

Use **Generate bonds** in the selection inspector, Build menu or Build & Edit
panel to add distance-detected bonds. It retains existing manual bonds and orders.
With two atoms selected, **Create bond / Remove bond** or Control-B changes that
specific connection, including a pair outside the automatic distance cutoff.
These operations support Undo and are stored in `.cvproject`; XYZ stores only
coordinates and redetects connectivity when reopened.

**Add new bonds after dragging** defaults on and can be toggled in Build, the
editing panel or the dragging toolbar. On release it adds contacts that became
close between the moved group and the rest during the coordinate drag. Existing bonds stay intact, and manually
deleted pairs already close before the drag remain absent. Explicit Generate
bonds intentionally redetects all current close pairs. This uses covalent-radius
connectivity heuristics, not calculated quantum bond orders or valence assignment.

For numeric edits, turn Drag off to select an ordered pair or A–B–C triplet.
The distance field moves the whole second-side fragment, keeping the first side
fixed; the alternate setting moves both fragments equally. Angle editing keeps
B fixed and rotates the complete C-side fragment, or A/C fragments equally.
Internal fragment geometry, unrelated atoms and existing connectivity are retained.
For a metal–ligand distance, select the fixed metal first: the whole ligand moves,
including chelates/bridges, while traversal stops at every metal. A ring or
interconnected branches that cannot separate rigidly are refused without edits.
Numeric editing is an explicit action; the Drag toggle continues to gate only
coordinate dragging. Camera/right-drag, middle-button pan and left selection
retain their 0.13.10 mapping.

Local native number-field/fragment/bond controls, drag auto-bond on/off, Undo,
project save, ligand and retained camera/editing workflows PASS. Core runner58
and independent Python Cartesian oracle PASS. Hosted/downloaded gate outcomes
are tracked in the release PR; see scientific-validation.md for bounded evidence.

## Paste coordinates — 0.13.12

Native Edit → Paste Coordinates… (Command-Shift-V), toolbar clipboard icon and
Coord action open a text sheet. Full XYZ trajectories or Element X Y Z rows in Å
render in a new unsaved tab. Malformed input reports an error without changing
existing documents. Core numeric and isolated native acceptance are provided;
this adds a bounded clipboard workflow and does not establish full format parity.

Local 60 core/three migrated suites, UUID-isolated native text/Render/Metal and
original edited-tab preservation pass (2026-11-16). Hosted XCTest/downloaded
artifact and broad manual clipboard ergonomics remain pending.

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

Tested locally on 2026-11-18: native hydrogen selection/deselection, visible/hidden
bond picking, captions and Metal export; general packaged regression passed.
Evidence and remaining XCTest/hosted/manual limits are recorded in the handoff.

## Viewport activation recovery — 0.13.15 (2026-11-20)

Implemented an explicit Metal refresh after app activation, window uncovering,
key-window return and restore from minimize. Static molecules previously relied
on an on-demand invalidation with no activation recovery. The reported symptom
is a frozen molecule while menus/tabs respond. A sample of the user's 0.13.14
process showed an idle AppKit event loop, not a main-thread deadlock. A brief
isolated Command-Tab test did not reproduce the intermittent freeze. The new
regression failed on the previous renderer because activation submitted no new
GPU frame. This establishes a recovery gap, not a proven cause for every freeze.
Validation outcomes follow in the handoff; prolonged background and external
display checks remain pending.

## Reaction mechanism composer — 0.14.0

| Workflow | Implementation and local evidence |
|---|---|
| BOS-TMC catalyst list, substrate alternatives and fixed reagents | Native catalyst controls exercised against a synthetic catalog. Four independent catalyst/substrate combinations passed ChemRefine planning. |
| Initial and product core authoring | Native whole-frame and selected-atom capture passed. The one-based metal anchor, original row order, Å distances and conserved atom inventories were checked. |
| Linked stages and workflow authoring | Generated YAML and assets opened and saved in the real embedded editor. The independent oracle verified eight stage plans, two retained catalyst identities and four fresh reagent identities in the second stage of each variant. |
| Execution and results | Existing local runner, ORCA/UMA starter templates and a link to ChemRefine's report. This release exercised planning and the editor, with new ORCA/UMA calculations and SSH/SLURM mechanism execution pending. |

ChemRefine's **Run on** control was checked on macOS 0.14.1 with a long SSH
hostname. Both destinations and the mechanism composer remained reachable.

ChemRefine 0.15.0's native composer exposes expandable calculation lists in
every reaction stage, with installed engine and operation choices, write-in
methods or models and contextual structured YAML overrides. Native UI acceptance,
YAML preview and export, and ChemRefine dry-run planning passed. Execution of
the new mixed-engine calculation sequence remains unverified.

The 0.15.1 native mechanism editor groups calculations by endpoint, path
scoring and TS refinement. Method and model fields start blank. Endpoint
preparation is optional, and the operation picker uses descriptive names for
optimization, single points and frequencies.

The 0.15.2 mechanism composer displays draft YAML beside the editor or below it in a compact window. Copy YAML copies the displayed draft. Engine and guesser display names are independent of their serialized identifiers.

## High-resolution graphics export (0.15.3)

Native PNG exports accept independent pixel dimensions up to 4096 per side
and 1–1200 print DPI. Native GIF exports add 1536 and 2048-pixel resolutions
and X, Y, or Z rotation for a single current geometry. The physical Mac
animation harness decodes high-resolution output and verifies axis math,
looping, PNG print metadata, and preservation of source geometry. The portable
viewer continues to offer viewport PNG export.

GIF framing in 0.15.4 supports a fixed width in ångströms across rotation,
frequency, and trajectory exports. The native regression checked physical
scale in decoded GIF pixels. The physical GUI saved a fixed-scale rotation
and recalled its width on reopening the export dialog.

## Copy 2D structure (0.15.5)

Native Draw can copy the current 2D sketch, including one imported from
SMILES, as a PNG/TIFF clipboard image. The native Mac test exercised a chiral
import and AppKit image decoding, and the GUI exposed the action only while
the sketch contained atoms.

## Atom, fragment and molecule dragging (0.15.6)

The native Drag toolbar offers individual atoms, attached fragments and
connected molecules. Left-drag swings a fragment rigidly at its attachment.
Held number keys adjust depth, twist and bond length. The modifier gestures
for ligand/motif translation and rotation remain available. [Chemcraft's
construction manual](https://chemcraftprog.com/help/constrmol.html) describes
the scopes and mappings. The open Mac trial exposed the four toolbar controls
visually. Its custom controls returned `AXError.notImplemented` on pointer
activation, so exact vendor sensitivity, tie handling and ring behavior are
unverified. The portable viewer has no coordinate dragging.
