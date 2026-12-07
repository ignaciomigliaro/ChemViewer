# ChemViewer macOS GUI acceptance tests

These tests translate observed Windows reference behavior into release gates
for the independent macOS app. Automated core tests may establish scientific
values, but interactive rows require an actual Apple Silicon GUI run.

## Required Apple Silicon matrix

Record Mac model, macOS version, Xcode/Swift version, display scale, build SHA,
and whether the app came from a local build or GitHub artifact. Test at Retina
scale and, when available, an external display.

| ID | Expected ChemViewer behavior | Fixture | Acceptance criterion | Current state |
|---|---|---|---|---|
| CV-GUI-001 | Launch native app and show empty workspace | none | arm64 executable; no crash; responsive window | Pending Mac |
| CV-GUI-002 | Open from toolbar, Cmd+O, Finder, and drag/drop | `water.xyz` | all routes produce the same 3 atoms; cancel is harmless | Partial source; drag/drop pending |
| CV-GUI-003 | Render atoms/bonds at Retina resolution | `methane.xyz` | correct 5 atoms/4 bonds; no clipping or blurry scaling | Pending Mac |
| CV-GUI-004 | Rotate with drag and right-drag; pan with Option-drag; wheel zoom | `methane.xyz` | each gesture changes only intended camera state; right-drag matches Windows rotation | Implemented; pending Mac |
| CV-GUI-005 | Select one to four atoms with click plus Shift/Cmd-click | `water.xyz`, `dihedral.xyz` | selection highlight and ordered identities are stable | Implemented; pending Mac |
| CV-GUI-006 | Display distance, angle, and signed dihedral | same | 0.95720 A, 104.520 degrees, 116.565 degrees within 1e-5/1e-3/1e-3 | Core implemented; Swift/GUI pending |
| CV-GUI-007 | Edit Cartesian coordinates and undo | `water.xyz` | committed coordinate changes geometry; undo restores exact values | Partial source; pending Mac |
| CV-GUI-008 | Browse a multi-frame trajectory and play/pause | deterministic multi-XYZ plus ORCA optimization | frame count/order exact; 0.5 s playback cycles without UI blocking | Implemented; pending Mac |
| CV-GUI-009 | Parse ORCA compound optimization/frequency | authorized hashed reference file | final energy -76.360968646 Eh; 9 modes; key frequencies exact within 0.01 cm^-1 | Oracle pass; Swift/Mac pending |
| CV-GUI-010 | Animate the 1606.12 cm^-1 normal mode | ORCA reference | continuous symmetric motion; pause freezes; amplitude changes display only | Source implemented; pending Mac |
| CV-GUI-011 | Mark and animate imaginary mode | clean-room negative-mode fixture | negative value remains negative/red; no real-frequency reinterpretation | Unit source exists; real OptTS fixture needed |
| CV-GUI-012 | Toggle displacement arrows | mode fixture | arrow origin/direction follows source vectors; toggle never crashes | Source implemented; pending Mac |
| CV-GUI-013 | Show IR sticks and broadened curves | ORCA reference | source positions/intensities preserved; Gaussian/Lorentzian HWHM semantics pass | Core implemented; pending Mac |
| CV-GUI-014 | Open/save structure | `water.xyz` | exported XYZ reparses with identical symbols/coordinates | Save not implemented |
| CV-GUI-015 | Export image | `water.xyz` | requested pixel size, background, and antialiasing are deterministic | Not implemented |
| CV-GUI-016 | Load MO/density grid and render signed isosurfaces | clean-room cube/fchk fixture | grid dimensions/units exact; +/- lobes and isovalue controls visible | Not implemented |
| CV-GUI-017 | IRC/PES/NEB navigation and energy plot | licensed-to-use redistributable fixtures | frame order, reaction coordinate, absolute/relative energy and barriers match oracle | Not implemented |
| CV-GUI-018 | Large-system responsiveness | generated 10k and 100k atom cases | no main-thread parsing stall; documented memory/frame-time limits | Pending |

## Procedure and evidence

For every interactive case:

1. Record input path and SHA-256.
2. Start from a new app launch and document all clicks/shortcuts.
3. Capture before/after screenshots and app/system logs.
4. Record displayed and parsed numeric values separately.
5. Repeat once after relaunch and once from the packaged `.app`.
6. Mark pass only when both scientific and interaction criteria pass.

GitHub Actions on `macos-15` can compile and execute Swift unit tests natively
on Apple Silicon and produce an ad-hoc-signed artifact. It cannot validate
human-visible Metal output or normal macOS interaction; those rows remain
pending until observed on the physical Mac.

## Automated local evidence (2026-10-19)

The packaged `--smoke-test` passed in a real local SwiftUI window with live Metal frame completion. This supplies partial automated evidence for CV-GUI-001/002/003/005/007/011/012: programmatic file opening, actual shader/pipeline loading, selection propagation, coordinate undo and negative-mode animation/pause were exercised. It does not mark native dialog clicking, Finder routing, visual/vector agreement, Retina appearance, or gestures passed. Native parsing separately passed the CV-GUI-009 numeric reference; GUI labels still need inspection. See `mac-validation-2026-10-19.md`.

## 0.2.0 visual checks

The five tabs were activated in a real packaged window and their screenshots inspected. CV-GUI-003 now also has GPU evidence for depth-order independence, shader loading and PNG capture; CV-GUI-015 has a successful current-resolution PNG path (save-dialog interaction and configurable export size remain pending). Check Cmd+1…5, coordinate Apply/Undo, split-pane fitting, all display styles, camera rail, and File → Export Image as PNG manually. Full pointer/gesture acceptance remains open. Details: `rendering-and-ui-2026-10-19.md`.

## 0.3.0 added acceptance procedures

On multi-XYZ, verify Abstract energy rows, selected structure, arrow browsing and explorer scrolling. Choose the unit for unlabelled comment energies. Left-click at least five atoms without modifiers, toggle one off, and Clear. Select two atoms, apply each distance mode and verify the fixed atom/midpoint; Undo. Select three atoms and edit A–B–C angle; verify B is the vertex and both adjacent distances are unchanged. Navigate away/back and Undo. Plot energy versus geometry index, selected distance and selected angle; change units/reference, update, and export all files. On ORCA, follow SCF and final-energy source links to exact highlighted lines. Local packaged routing/rendering checks and synthetic screenshots passed; manual hardware/dialog acceptance remains pending. Details: `energy-and-editing-2026-10-19.md`.

## 0.4.0 added procedures

Right-click must clear all atoms without rotating. Select A/B/C and test C-only versus symmetric A/C angle edits about B. Enable hand/Atom and drag one atom, then Undo once; only that atom changes. Select a bonded A/B pair, choose Fragment, check B-side highlighting, drag/rotate with attachment pivot and verify outside atoms stay fixed. Test each ±axis button and whole-geometry dragging. In Abstract copy numeric E/H/G and sums, verify the chosen electronic base, and expand details only when needed. In Coord copy pending edits as TSV and XYZ. Automated mouse-handler/clipboard/visual checks passed with synthetic fixtures; full human pointer/trackpad/button acceptance remains pending. See `thermochemistry-and-manipulation-2026-10-19.md`.

## 0.5.0 added procedures

Select 2/3/4 atoms and toggle the corresponding measurement overlay; inspect the guide, label, signed dihedral and annotated PNG. Clear selection and confirm guides disappear. Drag each manipulation scope and confirm the molecule tracks the pointer continuously, final coordinates match the preview and one Undo restores it. With dragging disabled, pull a front atom right/up and confirm the view follows right/up; coordinates must remain unchanged. Packaged pointer-handler, overlay, GPU and PNG checks pass locally; manual trackpad feel and broad large-molecule testing remain pending. Details: `measurements-and-smooth-drag-2026-10-19.md`.

## 0.6.0 added procedures

Confirm a fresh app defaults to xyzrender · Paton and change all five styles. Open multi-XYZ, rotate to a recognizable non-default angle, export a looping GIF with and without forward/backward playback; inspect playback externally and confirm its angle matches. Repeat for an ORCA frequency at a visibly nonzero amplitude. Check dimensions/speed, cancellation, replacing an existing GIF, and no changes to the viewer camera/geometry. Test entry from each tab. Export fits the full animation once and does not preserve zoom/pan; this is intentional and must be clear in the sheet. Programmatic checks do not replace these human acceptance steps. See paton-and-gif-2026-10-19.md.

## 0.6.1 — uniform shading by distance

At the user’s request, depth fog is disabled for both atoms and bonds. The shared native render path now sends zero fog weight, so farther objects retain the same element colors and surface gradient as nearer objects. This applies to the viewport, PNGs and GIFs. Paton palette, outlines and radial shading remain. Verify by rotating a deep structure and comparing near/far atoms of the same element. This supersedes the 0.6.0 depth-fog behavior.

## 0.6.2 — measurement labels and slower GIFs

Select 2 atoms for length, 3 for angle (B is the vertex in A→B→C), or 4 for a signed dihedral, in order. Choose File → Export Animation as GIF… and enable **Include measurement label and guides**. The current ordered selection supplies one measurement per GIF. Its numeric value and projected guides are recomputed from each frame's actual coordinates, including sinusoidal frequency displacements. Labels use Å or degrees, retain the viewer’s angle, and use the same guide/dihedral-plane drawing as the native view. The toggle starts enabled when the viewer’s measurement overlay was enabled. Labels require stable atom ordering and matching element sequences across trajectory frames. If a selected angle/dihedral is undefined in a frame, export reports an error rather than writing a misleading value; temporary output is removed and any existing destination remains intact.

Playback speed offers Normal, Half, Quarter and Eighth; Half is the new dialog default. Frame-rate choices now include 1 and 2 fps. Every frame is retained; GIF delay is `1 / (fps × speed)`, with an approximate loop duration shown. GIF centisecond quantization/player behavior may slightly change actual timing. These choices apply to both trajectories and frequencies. Display speed remains illustrative, not physical vibrational time. Coordinates, amplitude and camera orientation are unchanged.

## 0.7.0 merged-app procedures

Inspect the in-window File/Edit/View/Display/Tools/Compute/Help strip, classic tabs/toolbar/footer and white canvas. Open +/Cmd-B, build methane and attach methyl to a terminal H; confirm 8-atom ethane, selected inserted fragment and 1.52 Å C–C distance. Undo/Redo and inspect restored groups and selection. Import an XYZ fragment with X site; attach/remove dummies, duplicate/delete/insert/replace, numeric ordered selection and connected/imported-group selection. Set a bonded pair as axis, select a fragment and rotate/translate; verify outside atoms remain fixed. Save/reopen .cvproject and legacy .mvproject and check atoms/groups/selection/charge/multiplicity. Export XYZ/ORCA and reject unresolved dummy sites. Test H hiding and all captions in viewer/PNG/GIF, camera roll/pan and GIF angle. Open Gaussian geometry, compound-job ORCA modes/facts and verify source jumps. Repeat all earlier energy, plotting, drag, measurement and GIF workflows. Human ergonomic/trackpad and broad file coverage remain pending regardless of native programmatic checks.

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

### 0.8.2 ORCA XYZ energy regression
Open an ORCA XYZ trajectory whose comments use `Coordinates from ORCA-job <name> E <value>`. Confirm each geometry has its Hartree energy and the energy plot includes all frames. The reported 12-frame file passed a full parser-to-frame comparison against independently extracted comment values. Release build: 26 standalone core regression cases and three migrated suites passed; XCTest is unavailable in CLT.

Packaged native energy-workflow smoke test passed: multi-XYZ energies, Abstract/source links, editing/undo and energy invalidation, packaged Matplotlib exports and plot sheet. Installed signed v0.8.2 in `/Users/nacho/Applications/ChemViewer.app`.

## GitHub Swift 6.1 compatibility fix
Actions run 39299377644 failed while type-checking `ManipulationToolbar.scopeIcon` on Xcode 16.4 / Swift 6.1.2 ARM64. Local Swift 6.3.3 had accepted the same Canvas expression. Extracted drawing into a typed GraphicsContext helper, separated trigonometric/CGFloat arithmetic, and replaced nested ternaries with a scope switch. Icon geometry and colors are unchanged. Local debug build passes; remote CI will verify the actual older toolchain.

Follow-up run 39306699269 passed Swift compilation/tests and then exposed a separate Matplotlib source-build failure in bundled FreeType. CI now explicitly selects Python 3.12 with setup-python and requires binary wheels for plotting dependencies. This avoids reliance on the runner default Python and native source compilation.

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

Free placement preserves camera framing until explicitly requested otherwise. Fit and Center / Front View now recalculate geometry bounds, so freely placed fragments can be centered/fitted afterward. The final packaged native test verifies projected coordinates before fit and centered coordinates after fit, plus workflow DOM-state retention across tab changes.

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

## CV-GUI-ATOM — periodic table and editable coordinate elements (0.9.3)

1. Build → Add Atom (Cmd-Shift-A): verify all 118 buttons and the f-block rows.
   Cancel must leave the document unchanged.
2. Choose Fe and click empty space: exactly one atom appears. Select Ru in
   Add Ru and click Fe: Fe remains and bonded Ru is added. Undo/Redo
   restores Fe/Ru, and the camera does not change.
3. Switch to Add bonded atom, choose Cl, click Ru: Ru stays and a bonded Cl is
   inserted at a finite covalent distance. Undo removes this edit. Right-click
   finishes and subsequent clicks return to selection.
4. Coord: type an invalid element; Apply and both copy buttons are disabled.
   Type ` pt ` (or atomic number 78), Apply: Pt replaces the element without
   moving any coordinate. Undo restores the original element and source energy.
5. Build → Fragment Library and + still open the preview gallery; placement,
   fit/zoom/orbit and edit controls remain functional.

Automated native gate: launch a separate dist app with fixture water.xyz and
`--atom-editing-smoke-test -ApplePersistenceIgnoreState YES`. It activates the
actual NSButton periodic cells, sends mouse events to the live Metal viewport,
and types into the actual Coordinates NSTextField before invoking the default
Apply action with Return.

## CV-GUI-DRAW-LABELS — persistent measurements and 2D builder (0.10.0)

1. Select two atoms, enable Show bond length, right-click. Select another pair,
   enable its label, right-click: both labels stay visible. Repeat for angle
   and dihedral. Drag each label independently; default rectangles should not
   conceal one another. Remove one using the Visible labels row; others remain.
2. Edit geometry: label values recompute. Append an unrelated atom: labels
   survive. Undo restores annotations with geometry. Switch Abstract/Image and
   verify pins remain. PNG and GIF can include every pinned label.
3. Draw (beside ChemRefine, Cmd-7): click a C start, drag to extend C, select O
   and drag the second C to O. The explicit graph is ethanol. Try move, erase,
   charges, bond orders, rings, Undo and Redo.
4. Generate 3D (or enable Auto 3D preview): verify formula C2H6O, nine explicit-H
   atoms and an interactive Metal 3D view. The original viewer document remains
   unchanged until Use 3D in Viewer. Applying and undoing restores the original.
5. Change O to N: automatic generation must give the current C2H7N result.
   Immediately cancel another generation: no orphan/stale result is applied.
6. Import chiral SMILES `N[C@@H](C)C(=O)O`, generate 3D, verify chirality remains.
   Draw periodic table must set the drawing element without arming the viewer's
   separate placement tool. Benzene ring → 3D must give C6H6.
7. Switch tabs and return: draft and preview remain. Save/open drawing JSON,
   Clean 2D, Copy SMILES/XYZ. Invalid valence produces a visible error and keeps
   the current viewer structure; stale previews cannot be accepted.

Native automated gate: `--drawing-labels-smoke-test` with an independently
launched dist app and fixture water.xyz. It exercises live mouse events, child
processes, GPU completion, per-label manipulation, GIF generation and tab state.
Manual saved-drawing dialog and general visual-fidelity checks remain separate.

## CV-GUI-RUNNER — centered captions and local ChemRefine execution (0.10.1)

1. Enable atom numbers/elements/element+number captions. Check labels are centered
   within spheres at rotated views, in PNG and in transparent GIF.
2. ChemRefine → Create or Open workflow. Check workflow must save the current form
   (including pending text debounce) and show blocking missing files/executables.
3. Create missing templates must preserve existing files. Choose ORCA selects
   an installed executable; Get ORCA opens the official installer instructions.
   A partial ORCA package and missing parallel MPI must be reported before jobs.
4. Install required backends must install only missing selected engine extras.
   Missing/gated model weights must block launching pipeline jobs.
5. Edit an existing step and add a new step with an unsaved template. Run must
   save the latest YAML first, then the new template, and execute both steps.
6. Observe the real log and result tree. Closing the editor server must not stop
   the detached calculation. Successful status requires cached survivor results,
   not merely an exited process. Failed/empty steps must not report success.
7. Reopen the workflow after restarting the app: monitor the saved run rather
   than rerunning it. Use the embedded Resume action for cache-aware recovery.

Native automated gate: `--workflow-runner-smoke-test` with water.xyz and
`-ChemViewerLastRunConfig ""` to isolate test startup from a user's saved run.
It tests actual glyph pixels, saved unsaved form/template content, backend
readiness, two real H2 PySCF steps, editor-server shutdown, native status and the
independent conventional HF/STO-3G (no density fitting) -1.1167593074 Eh oracle.
The test requires the isolated pyscf backend; it does not pretend ORCA is present.

## Remote connections — 0.10.7

- CV-REMOTE-001: File → Remote files & SLURM; save/select profiles; authenticate
  interactively in Terminal; check environment; browse folders; choose a known
  XYZ/output and open it in the native viewer. Verify exact original bytes and
  geometry, then refresh after a controlled remote change. Cancel an unavailable
  host and verify the window remains responsive. No passwords go into profiles.
- CV-REMOTE-002: Upload a dedicated input folder to a new remote directory; edit
  input.yaml and a template; explicitly save; reject saving after another writer
  changes the file. Use workflow selects its YAML. Preflight must reject local
  dispatch, missing scheduler commands, engine paths, input or template files.
- CV-REMOTE-003: With a real provisioned cluster workflow/header/allocation, Run
  requires confirmation; Resume uses existing results; Refresh/Auto shows lock,
  failures/survivors/cache/logs and exact source energies. Close/reopen and inspect
  the same config without launching a duplicate driver. This final real SLURM
  calculation acceptance is **not yet executed**; current live acceptance covers
  transport/native opening and negative preflight without any submitted jobs.

Automated flags: --remote-connection-smoke-test (native sheet/bundled helper,
no login) and --remote-live-smoke-test (opt-in staged synthetic fixture metadata
in Downloads/chemviewer-remote-evidence/live-fixture.json). Final synthetic
fixture was removed after validation; recreate it deliberately before rerunning.

## Persistent remote navigation — 0.10.8

CV-REMOTE-004: Authenticate once; navigate parent/child folders repeatedly. The
footer must retain the same channel while its request count increases. Return
to a recently visited folder: no network request. Create/change a controlled
fixture locally in loopback acceptance; Refresh folder must reveal it. A failed
folder request must not break later requests. Disconnect and Browse must create
a new helper without canceling detached calculations.

Automated --remote-session-smoke-test exercises native persistent streams and
cache/refresh/reconnect with a local synthetic helper; --remote-navigation-smoke-test
is opt-in read-only live timing using the saved authenticated connection. The
existing --remote-connection-smoke-test covers the native sheet.

## Document workspace — 0.10.9

CV-WORKSPACE-001: Connect/Browse once. Remote tree stays beside the viewer while
expanding folders/opening xyz,out,inp. Existing geometry/frequency lists remain.
Open multiple local files, select tabs, reopen an existing file: no duplicate
tab. Source-only ORCA template displays original text and a limitation message.
CV-WORKSPACE-002: Rotate/zoom/select and place labels in A; edit/undo in B. Repeated
switches preserve each file's state, stop inactive playback/workers, retain one
loaded Image renderer/mesh. Abstract/Draw previews use the correct document.
Close dirty geometry/drawing: cancel/discard guard. Save project then close.
Cmd-W closes one active document; last-close leaves an empty workspace.
CV-WORKSPACE-003: Remote input with an explicit XYZ companion opens the referenced
geometry in its own file tab; selecting the already-open XYZ activates its tab.
No silent energy assignment; no source files rewritten. Close releases loaded
data/undo and detached renderer/text resources.

Flags: --document-workspace-smoke-test (synthetic native model/render lifecycle),
--remote-tree-smoke-test (opt-in isolated live fixture metadata in Downloads).
Retain existing --smooth-smoke-test and --drawing-labels-smoke-test regressions.

## Explorer initialization — 0.10.10

CV-REMOTE-EXPLORER-001: Show the sidebar while a request is busy; after it ends,
folder contents must load without reopening settings. Change a connection:
previous-host contents clear, replacement folder loads. Reopen with a root but
missing nodes: reload. Directories and ordinary text files are initially visible.
Home and Parent navigate without another authentication prompt while the master
is valid. Empty folders and filtered-only files have explanatory messages.
Native regression flag: --remote-explorer-smoke-test (isolated loopback).

## Unified ChemRefine destination — 0.10.11

CV-SSH-WORKFLOW-001: Connect once, select ChemRefine. SSH/SLURM destination follows
new connection; explicit This Mac selection remains available. Open/New use a
remote picker, including parent/home navigation. Create from independent structure:
new remote folder, relative seed/templates, dispatch:slurm, no Mac ORCA/UMA paths.
CV-SSH-WORKFLOW-002: Remote editor file buttons browse cluster files; modify form
and template then Save. Native and embedded Run/Resume save drafts and share the
remote scheduler/file/dispatch gate. Change a synthetic workflow to local dispatch:
both must refuse without launch. Status refresh must not save drafts. No real
job is required for this acceptance; scheduler science is a separate gate.
CV-SSH-WORKFLOW-003: Switch This Mac/SSH and Image/ChemRefine without losing editor
state. Profile change/tunnel loss closes old editor and permits reopening. Close
editor releases only its own GUI/tunnel; user SSH master and detached jobs survive.
Settings sheet has profiles/authentication/environment controls, no submission
panel. Upload local inputs belongs to ChemRefine More menu.

--remote-workflow-smoke-test is opt-in live ORCD acceptance: creates only synthetic
inputs and rejects local dispatch, never submits SLURM jobs. Guarded cleanup uses
Downloads/chemviewer-remote-evidence/live-workflow-test.json (not committed).
--workflow-runner-smoke-test checks the retained local runtime/dashboard against
actual isolated H2/PySCF. --remote-connection-smoke-test captures simplified settings;
--remote-explorer-smoke-test retains busy/loading/identity regression coverage.

## Forward ownership and folder ordering — 0.10.12

CV-SSH-WORKFLOW-004: With an authenticated shared SSH connection, open the remote
editor. Keep a valid unsaved form edit for at least20seconds (past multiple
monitor polls); its draft and HTTP access must survive the forwarding setup
process exiting0. Close editor: exact loopback forward is canceled; the shared
SSH master and user jobs survive. Failed setup must report an error, not ready.
CV-REMOTE-ORDER-001: Choose Extension beside Show all files. Mixed-case extensions
group together, folders remain first and b2.out precedes b10.out. Switch Name,
then back; selection persists. Check both root and expanded children.
CV-REMOTE-ORDER-002: Double-click a rendered folder label to enter it. Parent/Home
return using the same helper/cache. Disclosure arrow still expands tree. An
ongoing request must not silently swallow a double-click navigation request.

--remote-explorer-smoke-test now locates the rendered synthetic folder label in
its own window and sends native double-click events, alongside ordering/cache/
persistence assertions. --remote-workflow-smoke-test now holds a valid unsaved
draft20seconds, probes HTTP, and checks closure. Prior0.10.11 startup acceptance
ended too early to catch the2-second false-disconnect monitor; that evidence did
not establish sustained editor stability. No actual cluster calculation submitted.

## BosTMC screening — 0.11.0

CV-BOSTMC-001: Select BosTMC, choose This Mac or an authenticated SSH profile,
choose a CSV and root containing spin folders. Optionally choose a source-host
index cache directory. Index CSV; show progress without freezing the window.
Close/reopen or switch tabs while indexing; an interrupted process must report
failure/retry rather than a ready partial index. Source CSV/XYZ must be unchanged.

CV-BOSTMC-002: Add metal exact Fe, gap range 1–2 eV, geometry and coordination-number
criteria against a known fixture. Apply and check AND semantics with independent
expected rows. Check missing/NaN exclusions, one-sided bounds, text filters,
array any/all/mean and unit labels. A reversed/invalid range must show an error.
Verify column choices, numeric ordering, previous/next pages and CSV export with
all original columns/precision. Edit the source CSV; reindex must reflect it.

CV-BOSTMC-003: Select a candidate, verify atom identities/coordinates and full raw
properties; inspect associated Psi4 source without confusing it with parsed
energies. Choose another XYZ if several are found. Open in viewer: charge and
multiplicity must follow the CSV. Open the same row twice: one document; open a
different spin row sharing refcode/XYZ: separate document with its own multiplicity.
Change filters or quickly select rows during transfer: late data must not replace
the current selection. Switch ordinary document tabs and confirm camera/edits.

Automated native fixture acceptance and synthetic real-SSH acceptance pass for
this release; actual BosTMC record checks and large production-catalog timing
remain pending the real source paths. Native test flag: `--bostmc-smoke-test`.

## BosTMC hybrid sources and graph controls — 0.11.1

CV-BOSTMC-004: Choose a local CSV with Structure/output files on SSH enabled.
Index and filter while SSH is disconnected: local descriptors/embedded XYZ and
graphs must work. Set remote root and connection, then Find SSH outputs; no remote
copy of the CSV is required. For filename-only CSV rows verify XYZ fetch from the
correct spin/refcode folder. Original all-local/remote-CSV modes must still work.

CV-BOSTMC-005: Menus show readable scalar names/units and category dropdowns; no
XYZ/MOL2 or full-molecule lists in filter menus. Move both range handles separately,
verify the typed limits and no query until Apply. Set exact one-sided/negative
limits and invalid/reversed values; validate expected records/errors. Export keeps
all original columns/strings. Geometry choices come from the catalog, not a fixed
list of assumed geometries.

CV-BOSTMC-006: Select a row and inspect Graphs. Histogram counts must sum to the
finite full-catalog population; selected-property line must match the CSV scalar.
Switch property, missing-value record, then source: no stale graph survives source
change. Orbital levels preserve separate α/β Eh values; dipole component signs and
D values match source. Properties retains source precision. Source CSV size/mtime
must remain unchanged. Native flag `--bostmc-local-smoke-test` exercises the actual
user-supplied catalog; `--bostmc-smoke-test` retains synthetic compatibility checks.

## SSH recovery — 0.11.2

CV-SSH-RECOVERY-001: With a stalled private master, select Authenticate in Terminal.
Confirm a new socket rather than reuse of the old one. Complete authentication,
then Browse. Repeated folders still use one helper. A failed/cancelled login must
leave the previous selected socket unchanged. Existing editor/master/job lifetimes
must be preserved; do not resubmit calculations to test recovery.

CV-SSH-RECOVERY-002: A completed MFA is not sufficient for browsing success: test
a trivial command, then the configured Python/listing. If both ordinary SSH and
SFTP stall, retain an explicit external-session blocker rather than claiming an
app regression fixed the remote service. Hermetic publication/failure tests and
native transport regression pass; actual live browsing is currently blocked.

## Packaged resources and downloaded-app isolation — 0.12.0

CV-PACKAGE-001: Run `python3 scripts/check-macos-package.py --archive
dist/ChemViewer-macos-arm64.zip` after packaging. It must resolve all resources
inside the relocated app and reject its temporary copy with remote_bridge.py
removed. This headless check is automated and is not a GUI pass.

CV-PACKAGE-002: Independently download the CI app artifact, verify its hash and
signature, extract away from the source tree, then run its `--smoke-test` on the
physical Mac. Verify launch, opening, Metal frames, source and image export.
Do not accept source-build fallback as proof that the distributed app works.
The first0.12.0 download failed before launch due to direct Bundle.module lookup;
only a passing post-fix downloaded artifact can close this regression.

For synthetic GUI flags after a deliberate crash, pass
`-ApplePersistenceIgnoreState YES` to that test process to leave existing saved
state untouched. Deliver an explicit `open -a /exact/test/ChemViewer.app` event
after starting the instance if no window appears. Do not use `open -F`, clear
saved user state or terminate a running user app. Capture stdout and stderr
together; several native assertions report to stderr. Canonicalize paths before
checking bundle containment because macOS aliases /tmp and /private/tmp.

## BOS-TMC coordinating atoms — 0.12.1

CV-BOSTMC-007: Confirm the tab/header read BOS-TMC. Index a controlled CSV with
coordination numbers 1,2,10,11 and missing values. Add Coordination number: options
must be numeric, and ascending/descending table sorting must keep missing values
last. Add Coordinating atoms under Coordination geometry. Open the dropdown:
all 118 elements are available; choose N/O, toggle Na on/off, verify the table
stays open and highlights selected elements. Done/Escape closes it. Apply must
require both N and O while allowing additional S; N-only and Na/O must fail.
Combine with metal and numeric criteria; export must retain original donor lists
and every source column. Clear selection requires a new choice before Apply.
No source CSV or previous index cache may be deleted or modified.

Run `--bostmc-smoke-test` for the controlled native workflow and retain the
existing `--atom-editing-smoke-test` for single-element placement/replacement.

## Vibration controls — 0.13.0

CV-VIB-001: Open Tests/fixtures/integrated-building/synthetic-modes.out, select
mode 8 (-250 cm⁻¹). Toggle Vectors in the dedicated row; arrows must be visibly
violet on the white background, including Paton style, and hide when toggled
off. Check all five display styles with sufficient display amplitude for arrows
to extend beyond atom spheres. Freeze must hold the current displacement and
Resume must continue without a phase jump; changing speed preserves phase.

CV-VIB-002: Set amplitude 0.5. Max + must give O x=0.1 and first H x=0.708;
Max − must give O x=-0.1 and first H x=0.808. Save displaced XYZ, reopen and
compare all coordinates with source + amplitude × signed printed vector. No
original energy may be attached. The source file/geometry and negative frequency
remain unchanged. Changing mode/frame/source resets the held phase. Save is
disabled during animation and unavailable without complete mode vectors.

Run --vibration-smoke-test for native button/renderer and numeric/export checks.
Also run --smoke-test, --document-workspace-smoke-test and the relocated-resource
negative control; downloaded CI app acceptance is separate from a local build.

## Appearance baseline — 0.13.1

CV-APPEARANCE-001: Compare the 0.12 reference and new app on the same Mac with
synthetic water, equal window sizes and fresh isolated preference domains.
Use --smoke-test --capture-window --render-evidence /path/to/owned/evidence.
Check white panels, compact File/Edit/Build/View menus, modern borderless Build
and Display pickers, result sidebar and status-bar background across all five
tabs. A gray frame and full-width stretched menus reproduce the rejected build.
Keep all new vibration controls and repeat --vibration-smoke-test.

CV-APPEARANCE-002: Confirm otool's LC_BUILD_VERSION SDK agrees with the selected
build SDK and packaged DTSDKName. Run the relocated archive gate; both wrong-SDK
and missing-helper negative controls must reject their disposable copies.
Download the exact-source CI archive separately, verify its digest and repeat
the appearance/vibration checks on the physical Mac; source-only evidence does
not establish the distributed app's appearance.

## Builder corrections — 0.13.2

CV-BUILD-014: Enter Fragment with zero/one/two atoms selected, then click or drag
an atom of a metal-bound ligand. Select its entire non-metal connected motif,
including H and both chelating donor ends. Metals and other ligands stay fixed.
For optional boundary isolation select fixed/moving atoms and use Build → Select
Bond Side; ring boundaries must refuse. Repeat direct dragging without a pair.
CV-BUILD-015: Select two atoms; Control-B removes their bond, Control-B restores
it. Double-click the middle of a visible bond to remove it. Undo/redo each action;
move atoms and save/reopen .cvproject: deleted bonds stay absent. Legacy projects
still load; XYZ reopening re-infers bonds because XYZ has no connectivity.
CV-BUILD-016: Choose N and click C: C stays, bonded N is added. Click H with F:
only H is replaced at its coordinates. Check undo and repeat atom placement.
Run --manipulation-smoke-test and --atom-editing-smoke-test on the physical Mac,
plus --vibration-smoke-test and general/document checks for regressions.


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

The file-open test refuses canonical bundles. Copy the built app into an owned
temporary directory, assign a fresh org.cleanroom.ChemViewer.FileOpenTest.<UUID>
bundle identifier, sign the copy and run only that test process. Require exactly
one running application with that identifier and verify its PID before file
opens or closing the isolated app's own key/main window. Never close a user
window or route test documents to the canonical installed bundle.

Run `python3 scripts/check-macos-file-open.py --app dist/ChemViewer.app` for
reproducible isolated acceptance. Repeat with the independently downloaded app.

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

Right-button drag rotates continuously about screen-relative axes, including
horizontal, vertical and diagonal movement. Incremental normalized quaternions
avoid Euler pole inversions. Shift-right-drag rolls; Option-right-drag retains
the explicit Fragment coordinate-rotation tool. Left-click selects atoms or
fragments; left-drag changes neither camera nor coordinates. Explicit builder
coordinate translation now uses Control-right-drag. Existing click placement
and bond double-click tools remain available.

The right toolbar contains X+/X−, Y+/Y− and Z+/Z− camera rotations (15° per
click, right-handed about the view axes), closer/further arrows, magnifier zoom
and Reset camera. The renderer is orthographic: closer/further changes apparent
scale without changing molecular coordinates. Reset restores the initial
orientation and fit, clears camera pan/zoom and centers the current molecule.
Selection is retained. Saved document cameras and GIF renderers retain the
accumulated orientation.

Native acceptance: `python3 scripts/check-macos-camera.py --app
 dist/ChemViewer.app --evidence /private/tmp/chemviewer-camera-evidence` (put
this command on one line). It creates a signed UUID-isolated app and exercises
32 direction/orientation combinations against an independent Rodrigues matrix,
inverse drags, projected non-inverted movement, left-drag isolation, six actual
native axis buttons, closer/further arrows, reset and saved/export camera.
`--test smooth`, `animation`, `fragment-placement`, `manipulation`,
`fragment-rotation`, `document-workspace`, `vibration` and `smoke` repeat related
regressions in isolated copies. Validation outcomes are recorded below after
execution; implementation alone does not establish acceptance.

CV-CAMERA-001: On an asymmetric structure, hold the right button and drag up,
down, left, right and all diagonals. Repeat after rotating through vertical;
motion remains relative to the screen. Left-click an atom and a fragment in
Fragment mode; left dragging changes neither viewing angle nor coordinates.
CV-CAMERA-002: Activate X+/X−, Y+/Y−, Z+/Z− on the right; opposite buttons undo
each other. Up/down arrows enlarge/shrink without editing coordinates. Rotate,
zoom and displace the camera, then Reset: original orientation, centered fit.
CV-CAMERA-003: Repeat tab switching and GIF export after compound rotations.
Verify saved viewing orientation. Control-right-drag under an explicit Atom/Fragment
tool moves only the chosen atoms with one Undo; Option-right-drag retains the
fragment rotation tool. Never run tests against a user's live document window.

User clarification: middle-button drag pans the camera in the pointer direction,
including over atoms and while editing mode is enabled. It never edits molecular
coordinates or selection. Coordinate translation uses Control-right-drag only
while the explicit Drag toggle is on; disabling Drag prevents coordinate edits.
Ordinary right-drag rotates, left-click selects and Option-right-drag rotates a
fragment only while Drag is enabled. The top-toolbar Drag toggle shows its state.
The native camera regression checks pan displacement in points and confirms that
panning preserves orientation, scale, geometry and selection; disabled dragging
is also checked. Validation above predates this clarification unless stated below.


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


CV-EDIT-017: Select two atoms and use Create bond/Remove bond; Generate bonds
adds close pairs while retaining other explicit bonds. With Drag enabled, move
an atom into contact, release and verify the new bond; disable Add new bonds and
repeat. Undo must restore both coordinates and connectivity in one action.
CV-EDIT-018: On synthetic-internal-coordinates.cvproject, select atoms 2,3
(one-based), enter 3 Å and Apply distance; atoms 3–5 move by +1 Å on Y, all other
atoms remain fixed. Select 1,2,3, enter 60° and Apply angle; compare every moving
coordinate to the tabulated oracle. Repeat symmetric movement, attached rings
and fixed-metal/whole-ligand movement. Boundary bonds inside rings must refuse.
CV-EDIT-019: Undo/redo numeric and bond edits, save/reopen a project, and verify
connectivity. Original source bytes stay unchanged. Retain the 0.13.10 camera,
selection and gated dragging acceptance.

Reproduce isolated native acceptance with:
```bash
python3 scripts/check-macos-camera.py --app dist/ChemViewer.app --test internal-coordinate --evidence /private/tmp/chemviewer-internal-coordinate-evidence
```

## Paste coordinates — 0.13.12

CV-PASTE-001: Open Edit → Paste Coordinates… / Command-Shift-V or the toolbar
clipboard icon. Paste Element X Y Z rows in Å and Render. Verify a new dirty tab,
correct atom identities/coordinates, bonds and visible molecule. Repeat with
a complete multi-frame XYZ including a blank comment line, then export XYZ.
CV-PASTE-002: Keep an edited document open. Submit invalid rows, unknown symbols,
NaN and truncated XYZ: error stays in the sheet, no tab created and original
coordinates/Undo remain. Cancel changes nothing. Render valid input and switch
back to confirm existing edits. Test normal Command-V in the text editor and
Paste from Clipboard; clipboard contents must not change.

Automated physical-Mac subset:
`python3 scripts/check-macos-camera.py --app dist/ChemViewer.app --test paste-coordinates --evidence /private/tmp/chemviewer-paste-evidence`.
This uses a UUID-isolated app and actual text/Render controls; broad manual
clipboard ergonomics and external-display coverage remain separate.

## Direct Coord-tab paste — 0.13.13

The Coord tab now always contains a multiline coordinate paste area, including
an empty workspace. Click it, press Command-V and Render; no Edit menu or dialog
is needed. Full XYZ or Element X Y Z rows in Å open a new unsaved document tab.
The existing row editor remains below the paste area in a resizable split.
Malformed input stays inline; original documents and edits remain available.
This supersedes the 0.13.12 Coord action that opened a dialog. The optional
Edit-menu and toolbar dialog remain available. Core parsing and units are unchanged.

CV-PASTE-003: With no file open, select Coord and paste directly into its text
area using Command-V, then Render. Repeat from a loaded edited document. No
sheet should open. Test invalid input inline; verify the existing table below
remains editable and original document edits/Undo survive the new rendered tab.
The UUID-isolated paste smoke now exercises empty and loaded Coord directly
and passed locally on 2026-11-16.


## Selected hydrogen visibility — 0.13.14

CV-HYDROGEN-001: Select a reaction H, then turn off Hydrogens using H or Display.
Only selected H atoms remain, with bonds, labels and displacement arrows. Select
several H atoms and a heavy atom; all selected H atoms stay visible. Deselect an
H: it disappears. Clear selection: all H atoms hide. Turn Hydrogens on: all return.
Hidden H atoms and their bonds must not be clickable; visible H atoms and bonds
remain clickable. Export PNG/GIF and verify the same visibility. Confirm source
coordinates and connectivity are unchanged.

Reproduce the isolated native subset:
`python3 scripts/check-macos-camera.py --app dist/ChemViewer.app --test hydrogen-visibility --evidence /private/tmp/chemviewer-hydrogen-0.13.14`.

## Viewport activation — 0.13.15

CV-FOCUS-001: Open water.xyz, rotate and select two atoms. Switch to another
app with Command-Tab, cover ChemViewer, then return. Right-drag must rotate,
scroll must zoom and selection must respond immediately. Repeat after minimize /
restore and a prolonged background period. Camera and selection must survive.
CV-FOCUS-002: Repeat with a playing normal mode and after switching document
tabs. Verify animation resumes drawing and geometry edits/Undo remain intact.
Run in a disposable copy; never close or modify the user's live calculations.

Automated subset: `python3 scripts/check-macos-camera.py --app
dist/ChemViewer.app --test viewport-activation --evidence
/private/tmp/chemviewer-focus-fixed` (one line). It checks completed GPU frames
following lifecycle notifications, preserved scientific/camera state, camera
response, continuous rendering and dismantled-renderer isolation. Notification
injection alone does not establish reproduction of the original intermittent
freeze or long-background/external-display acceptance.

## Reaction mechanism composer — 0.14.0

CV-MECHANISM-001. Open ChemRefine → Reaction mechanism. From BOS-TMC, index a
synthetic catalog with embedded XYZ, collect two catalyst records and try the
same preview twice. Return to the draft and verify both entries and charges.
Add two single-frame substrate XYZs and verify four combinations. Use the 3D
builder to capture an initial core and a selected product core. Check that
the metal's row is correctly numbered and source geometry and selection survive.

CV-MECHANISM-002. Add a stage and choose an optimized product from its
predecessor. Set the variant limit below the expected count and verify export is
refused. Restore the limit, create the workflow folder and confirm the editor
loads both stages. Verify ChemRefine expands and plans four variants with
isolated directories, appropriate CPU budgets, atom inventories and consistent
handoff. Validated planning requires no calculation submission.

Run the isolated native subset with `python3 scripts/check-macos-camera.py
--app dist/ChemViewer.app --test mechanism --evidence /private/tmp/cv-mechanism`
on one line.

CV-MECHANISM-003 (0.14.1). In a disposable app window, open ChemRefine and set
a long synthetic hostname in SSH settings. Close the settings sheet and verify
that Run on, This Mac, and SSH / SLURM read horizontally with distinct segments.
Verify that the hostname can shorten independently, the header buttons fit,
both destinations select their panes, and Reaction mechanism opens the draft.
Visual baseline overlap and repaired layout were reproduced at 1100 × 760.

CV-MECHANISM-004 (0.15.0). Open a reaction stage's Calculations section and
add one calculation in each branch. Expand a row and verify the engine menu,
engine-specific operation and write-in method. Edit a template or contextual
YAML setting, then review and export. Reopen in ChemRefine and confirm both
calculations in every branch plus the original stage settings. The isolated
mechanism harness checks the four native Add calculation controls, preview,
real WebKit round trip and fixture output used by the independent plan check.

CV-MECHANISM-005. Open Calculations in a fresh stage. Reactants and products
start empty. Add a row and check that Engine, Operation and Method are visible
with details collapsed. Switch groups and return to the row. Pick Single point,
enter HF def2-SVP and export. Confirm the generated ORCA template contains
that method and no optimization directive. Leave the second stage's endpoint
lists empty and check that ChemRefine accepts both stages.

CV-MECHANISM-006. Open a fresh composer. Confirm the YAML pane shows the first stage and allows copying. Add a stage and inspect the updated preview. Check that the form and preview share the available space when resizing. The native harness uses an isolated pasteboard and checks complete copied text against the exported file.

## CV-GUI-015 and GIF rotation — high-resolution export

1. Open a single asymmetric geometry. From the GIF toolbar control, confirm
   **Rotate current geometry** is selected. Choose an axis, frame count, and
   2048 × 2048. Save and verify the dimensions and smooth looping. Repeat with
   a different axis and confirm the direction changes.
2. Open the PNG settings from the camera toolbar control. Enter 4096 × 2305 and
   600 DPI, save, and inspect the dimensions and print density. Test the File
   menu entry from a non-image tab and check that invalid settings disable Save.
3. Repeat with captions or measurement labels and a non-default camera. Check
   overlay alignment, image composition, and that neither export edits the
   source structure. Exercise the existing trajectory and frequency options
   and cancel an active GIF export.

Physical Mac acceptance on 2026-11-24 opened both toolbar dialogs and saved
a 48-frame Z-axis GIF at 2048 × 2048, a 48-frame X-axis GIF at 1024 × 1024,
and a 4096 × 2305 PNG at 600 DPI from a synthetic asymmetric XYZ. Decoded
quarter turns were visually distinct for both axes. The PNG dialog disabled
Save at 4097 pixels and opened from File while on Coord. The native harnesses
covered frequency, trajectory, cancellation, measurement overlays, and camera
preservation.

## GIF zoom and consistent scale

Open two geometries with different extents. In both GIF exports choose
**Framing → Fixed scale**, the same width in ångströms and the same resolution.
Compare the apparent diameter of an atom of the same element and appearance
in both GIFs. Double the width and check that the atom appears half as wide.
Verify that an invalid width disables Save and that reopening the dialog
recalls the last exported width. Choose **Fit all frames** to fit an animation
automatically.

On 2026-11-24, the isolated native GUI initially showed **Fit all frames**,
blocked Save at zero width, saved a 48-frame rotation at 6 Å and 1024 × 1024,
and recalled the fixed scale and 6 Å width on reopening. The native GIF
pixel checks covered same-width and doubled-width comparisons.

## Copy 2D image from SMILES

Open **Draw**, enter `N[C@@H](C)C(=O)O` and choose **Load SMILES**. When the
2D structure appears, select **Copy 2D Image** and paste into an app that
accepts images. Compare atom labels and stereochemical bonds with the sketch.
Pan or zoom the drawing and copy again to verify that the whole structure
still fits. Clear the sketch and confirm the button is disabled.

On 2026-11-24, the physical Mac GUI showed Copy 2D Image enabled with the
six-atom chiral drawing and disabled before loading and after clearing.
The native harness used a private pasteboard and verified AppKit image
decoding and identical output after changing pan, zoom and selection.

## Direct geometry dragging (0.15.6)

For CV-DRAG-001, open `synthetic-internal-coordinates.cvproject`, choose
**Fragment**, switch to Front View and turn off **Add new bonds** for the
geometry check. Grab atom 3. The preview swings atoms 3–5 about atom 2 with
the attachment distance fixed at 2 Å. Release and verify one Undo restores
the frame. Holding atom 3, use 4/6 to twist about the bond, 7/9 to change its
length, and 2/8 for depth. Test a click, a held key with no pointer movement,
and Escape during a preview. Plain click and Control-right-drag still support
ligand selection and free motif translation.

For CV-DRAG-002, choose **Atom** and drag atom 3 alone. Choose **Molecule** and
drag from the same atom. Atoms 1–7 move rigidly and the disconnected He
remains fixed. Disable Drag, then repeat the gesture. Check that geometry
stays fixed and ordinary right-drag and middle-drag operate the camera.

Run `python3 scripts/check-macos-camera.py --app dist/ChemViewer.app --test
geometry-drag --evidence /private/tmp/cv-geometry-drag` on one line. It opens
the synthetic fixture in an isolated native window, checks preview versus
commit, compares Cartesian coordinates to an independent oracle and routes
held keypad and number-row events through the window.
