# Scientific validation

## Direct fragment dragging (0.15.6)

`Tests/fixtures/integrated-building/synthetic-internal-coordinates.cvproject`
(`599b7e371afad116969dab67aac491c6a2bba38c1dc91198d8454408236ebb5d`)
provides explicit bonds, unequal branches, a disconnected atom and Cartesian
oracles tabulated by independent complex-plane arithmetic. The swing regression
targets its 60-degree angle oracle and checks fixed atoms, unchanged bond lengths,
an antiparallel swing, coincident coordinates, tied branches and ring membership.
The native test also checks independent 90-degree torsion coordinates, a 0.25 Å
attachment-length increment, depth motion at fixed radius, and atom versus
connected-component translation.

## Rules

- Preserve values and units exactly at parse time.
- Never synthesize coordinates, energies, intensities, orbitals, or scan points.
- Treat IR intensity, Raman activity, oscillator strength, and rendered
  animation amplitude as distinct quantities.
- Retain imaginary frequencies as negative values.
- Compare scientific values before visual presentation or unit conversion.
- Require a regression test and a traceable fixture before marking a parser
  feature tested.

## Current validated case

Fixture: installed authorized ORCA water compound-job output.

| Quantity | Expected | Actual | Tolerance | Result |
|---|---:|---:|---:|---|
| Final atom count | 3 | 3 | exact | Pass |
| Final elements | O,H,H | O,H,H | exact | Pass |
| Final energy (Eh) | -76.360968646 | -76.360968646 | 1e-9 | Pass |
| Mode count | 9 | 9 | exact | Pass |
| Mode 6 (cm⁻¹) | 1606.12 | 1606.12 | 0.01 | Pass |
| Mode 7 (cm⁻¹) | 3678.02 | 3678.02 | 0.01 | Pass |
| Mode 8 (cm⁻¹) | 3777.72 | 3777.72 | 0.01 | Pass |
| Mode 6 IR value | 45.965085 | 45.965085 | 1e-6 | Pass |
| Mode 6 O-z vector | -0.070076 | -0.070076 | 1e-6 | Pass |

The observed ORCA table labels `45.965085` as `T**2`. The model retains that
source value for relative IR rendering; no physical-unit conversion is inferred
from the fixture.

Commands executed on the Windows evidence host include the ORCA oracle and a
static Mach-O artifact regression:

```text
py -3 -m unittest discover -s python_tests -v
```

All four portable test methods pass: the independent Python scientific oracle,
compound-job and geometry-energy regressions, and the static ARM/Intel Mach-O
inventory check. Swift tests exist for XYZ, ORCA
frequency/vector parsing, imaginary-mode classification, energy parsing, bond
inference, spectral broadening, compound-job section selection, positional
energy association, Cartesian translation, bond-length editing, and the
Windows distance/angle/dihedral convention, but remain
**not run** until a Swift/macOS toolchain is available. Visual agreement with
Windows ChemCraft also remains pending.

## Windows GUI measurement oracle

Clean-room fixtures were measured independently and in the Windows reference
GUI. The GUI displayed an O-H distance of `0.95720` Angstrom, an H-O-H angle
of `104.520` degrees, and a signed four-carbon dihedral of `116.565` degrees.
The pytest oracle reproduces these values at the displayed precision; all four
GUI harness tests pass. The values are stored in
`Tests/references/windows/gui-scientific-reference.json` and are Swift core
acceptance tests for ChemViewer.

## Planned validation set

1. ORCA 6 optimization, OptTS/frequency, NEB, IRC, relaxed scans, orbitals, and
   `.hess` isotope recomputation.
2. Gaussian optimization/frequency, formatted checkpoint, cube, TDDFT, NMR.
3. Multi-frame XYZ and large trajectory stress cases.
4. Q-Chem, NWChem, GAMESS, Molpro, ADF, VASP, and Quantum Espresso samples.
5. Cross-check of coordinates, energies, units, mode vectors, intensities,
   spectra contours, and exported structures against Windows ChemCraft.

## Local Mac results (2026-10-19)

The previously unrun core cases now pass via the Command Line Tools standalone runner, extended to 11 methods. Genuine XCTest remains unavailable locally. Native Swift parsing of the authorized CRLF water output now matches the independent Python oracle for all six three-atom geometries, source energy, nine modes, frequency and mode-vector checks. Regression coverage includes line endings, geometry binding, missing compound-job matrices/intensities, incomplete vectors and nonfinite coordinates. Details and tolerances are in `mac-validation-2026-10-19.md`.

## Rendering-only changes (0.2.0)

Eleven standalone core regression cases still pass. Styling leaves source coordinates, energies, frequencies and vectors unchanged. A packaged GPU test checks front oxygen/rear nitrogen occlusion with both atom orders. Large spheres is a graphical approximation and must not be used as a physical van der Waals surface. The new Abstract view reports only existing parsed properties. Details: `rendering-and-ui-2026-10-19.md`.

## 0.3.0 validation

Sixteen standalone Swift core cases and three Matplotlib tests passed. New independent oracles cover CODATA energy conversions, XYZ energy units/provenance/export, distinct SCF versus final energy, symmetric/fixed distance coordinates, and analytic 60° angle coordinates with preserved adjacent lengths. Packaged checks confirm edited geometries/export do not retain old calculated energies and Undo restores them. Figures retain input order and missing-data gaps. See `energy-and-editing-2026-10-19.md` for actual test commands, synthetic-fixture provenance and scope.

## 0.4.0 update

Nineteen standalone core cases pass, including analytic symmetric angle/rigid transform oracles and full thermochemistry corrections. Installed ORCA water H/G/temperature/frame mapping and final-electronic-energy sums passed separately. Mouse-handler tests validate rigid atom membership and one Undo per drag; corrected clipboard tests use a private named pasteboard. Primary source, fixture values, precision and the initial clipboard-test incident are documented in `thermochemistry-and-manipulation-2026-10-19.md`.

## 0.5.0 update

Measurement overlays reuse existing distance/angle/dihedral functions with visible positions and preserve source/editor coordinates. Packaged evidence verifies 1.54000 Å, 120.000°, and signed 116.565°, overlay toggles, PNG composition and unchanged coordinates during camera rotation. Local preview tests check exact pointer tracking, zero per-move document publications and one commit/Undo. Core algorithms remain unchanged; nineteen standalone cases pass. Performance details and limits are in `measurements-and-smooth-drag-2026-10-19.md`.

## 0.6.0 GIF scientific semantics

Trajectory GIFs use parsed coordinates in order with no interpolation. Frequency frames use p + A·d·sin(2πi/N); synthetic signed-mode extrema are checked against 1.32 and .48 Å for a .9 Å base, .7 displacement and .6 display amplitude. Display speed is explicitly illustrative. Camera copying and constant envelope fitting do not transform scientific coordinates. Independent ImageIO reopen validates GIF metadata, frame variation and size; all styles render on the native GPU. Details: paton-and-gif-2026-10-19.md.

## 0.6.1 — uniform shading by distance

At the user’s request, depth fog is disabled for both atoms and bonds. The shared native render path now sends zero fog weight, so farther objects retain the same element colors and surface gradient as nearer objects. This applies to the viewport, PNGs and GIFs. Paton palette, outlines and radial shading remain. Verify by rotating a deep structure and comparing near/far atoms of the same element. This supersedes the 0.6.0 depth-fog behavior.

0.6.2 measurement GIF regression: exported frequency lengths are checked at .9 Å equilibrium and 1.32 Å positive displacement. Synthetic perpendicular vectors independently establish a 1 Å length, 90° angle and |90°| dihedral. Encoded GIF guides are checked by teal-pixel detection. A 10 fps export at quarter speed must decode to .4 s/frame with unchanged frame count and sinusoidal coordinates. The camera/document, cancellation, palette and ordinary GIF checks remain enabled. Manual dialog readability across all resolutions remains a human acceptance item.

## 0.7.0 integrated builder validation

Original parser/editing/project regression suites now run inside the namespaced migrated code. New core cases independently check 1.52 Å ethane attachment, 8-atom composition, inserted indices and remapped groups, 90° rigid transforms, invalid projects/dummy exports and Gaussian coordinates. Spatial bond search is compared with the former all-pairs distance definition on a synthetic 120-atom fixture. Calculation energies/modes are invalidated by topology edits; Undo restores prior scientific state. Per-frame earlier modes are associated only with their preceding job geometry. See the migration document for coverage and limits.

## 0.8.0 — detected NEB reaction profiles and optional markers

The energy sheet now auto-selects a complete ORCA NEB/NEB-TS path-summary dataset, separate from Cartesian optimization history. It defaults to a reactant/refined-TS/product diagram; all images and ordinary PES lines are also selectable. Forward/reverse barriers use the explicit refined TS and printed relative energies, not the highest CI or rounded-Hartree subtraction. Structures are taken only from validated optional companion files. All scatter markers can be turned off. PDF/SVG/PNG/CSV/JSON exports include provenance. See docs/neb-reaction-profiles-2026-10-19.md for scientific semantics, implementation, tests and limitations.

## Native ORCA and UMA validation — 0.10.2 (2026-10-20)

Native ORCA 6.1.1 at
`/Users/nacho/Documents/software/orca_6_1_1_macosx_arm64_openmpi411/orca`
completed the independently generated neutral-singlet H2 single point at 0.74 A,
using serial conventional HF/STO-3G with TightSCF. The actual workflow bridge
launched ChemRefine's detached driver; ORCA printed `ORCA TERMINATED NORMALLY`,
and ChemRefine recorded one survivor, zero failures and completed pipeline.
Its steps.csv energy is -1.116759307204 Eh. Independent PySCF 2.14.0 conventional
RHF/STO-3G gives -1.1167593073964255 Eh; absolute difference 1.9243e-10 Eh.

The user approved each macOS component prompt (driver, bundled tools library,
startup, guess, leanscf and properties as encountered). No security controls or
quarantine attributes were modified. ORCA runs in its unpacked folder. Terminal
login-shell configuration sets ORCADIR/PATH; ChemViewer's chosen executable is
persisted. Both installed app copies are 0.10.2/build24; quit/reopen to refresh a
running session. Parallel ORCA/OpenMPI is not installed or tested by this work;
this validation uses one CPU. Other methods may invoke additional helpers that
macOS still asks the user to approve.

The existing Conda UMA environment (fairchem-core 2.23.0, torch 2.13.0, ASE 3.29.0)
was connected to the same pinned ChemRefine source; dependency check passes.
Existing Hugging Face authentication authorized `uma-s-1p2` (omol head, CPU).
H2 single point at 0.74 A: -1.1608742095228168 Eh, identical to independent
fairchem ASE inference (-31.58899624105755 eV converted with ASE's Hartree).
UMA LBFGS optimisation starting at 0.90 A converged to 0.7411425064135867 A and
-1.1608751163763043 Eh with max force about 0.0005093 eV/A (target 0.01).
Both actual ChemRefine runs have one survivor and zero failures. UMA and
HF/STO-3G are different models: their absolute energies are not compared as an
accuracy claim. The UMA workflow explicitly selects the user's existing Python
via options.backend_python; it does not replace fairchem/torch or install every
optional backend. Weights remain in the user's normal fairchem cache.

Reproducible synthetic inputs, templates, outputs, preserved failed attempts and
verification JSON: `~/Downloads/chemviewer-h2-orca-uma-20261020`. These and vendor
binaries/credentials are excluded from git. Local release checks: 26 Python
chemistry tests, 31 standalone core cases plus three migrated suites, signed
ARM64 build, and actual native two-step PySCF runner/editor gate all passed.
Logs: `/private/tmp/chemviewer-0102-{python,build,native}.log`. Genuine XCTest is
unavailable with the selected local Command Line Tools; CI uses full Xcode.

## ChemRefine dashboard acceptance — 0.10.3 (2026-10-20)

The embedded Run action was invoked through the actual editor launch function,
with its real native confirmation sheet accepted by the native test. Unsaved
6-31G -> STO-3G changes and a newly added second step/template were flushed
before launch. Both independent H2 conventional HF/STO-3G steps completed with
-1.1167593074 Eh, one survivor and zero failures. Actual bottom Resume, targeted
Rebuild cache and Rerun errors also passed through confirmations/native routing
and completed. The final recovery driver survived termination of its editor
server. Per-action target dispatch for all six actions is covered by Python
tests; Rebuild NMS requires a real NMS-configured workflow and is not claimed
scientifically exercised here.

The actual WK-rendered step table showed Step 1 and refine with their real
energies/status and units. Its kcal/mol display matched the independent core
CODATA conversion oracle; the original upstream progress table was also checked
for fresh successful-cache/survivor state after a fast run. A direct WK snapshot
was visually inspected at ~/Downloads/chemviewer-runner-evidence/workflow-dashboard.png.
A prior desktop capture showed the user's editor instead and is not visual
evidence of this feature.

Final local gates: 28 Python chemistry integration tests; 31 standalone core
cases plus three migrated suites; signed ARM64 release build; native action/
confirmation/editor-save/energy-table and unit-conversion acceptance. Genuine
XCTest is unavailable in the selected local Command Line Tools. Evidence:
/private/tmp/chemviewer-0103-python.log, chemviewer-0103-build.log,
chemviewer-0103-native-verified.log; synthetic real-pyscf-D85B504E under
~/Downloads/chemviewer-runner-evidence. No personal calculation was rerun.

## UMA Python settings validation — 0.10.4 (2026-10-20)

29 Python chemistry integration tests pass, including selected interpreter/folder
resolution, import-check dispatch and invalid paths. The actual installed UMA
environment passed the new checker: Python environment prefix was correct,
fairchem-core 2.23.0 and compatible ChemRefine imported, and ExtOpt server
packages were available. This import check does not claim a new UMA calculation.

Native acceptance passed persistent-setting/directory resolution, default-only
filling, preserved explicit overrides, non-FAIRChem/other-engine exclusion,
explicit replacement, actual visible per-step editing, pending-input flushing
and raw YAML insertion. The original live editor config and user preferences
were restored after synthetic checks. The same test then passed actual bottom
Run/Resume/targeted recovery, unsaved editor/template saving, a real two-step
PySCF H2 HF/STO-3G oracle (-1.1167593074 Eh), energy table/unit conversion and
detached recovery/editor-server survival. Core31 and three migrated suites,
strict signature and ARM64 release build pass. No personal calculation was run.
Evidence: /private/tmp/chemviewer-0104-python.log, chemviewer-0104-build.log,
chemviewer-0104-native-final.log; real-pyscf-CECAC37C under
~/Downloads/chemviewer-runner-evidence. No vendor binaries or model credentials
are part of the source release.

## Skeletal drawing — 0.10.5

Core33/three migrated suites and Python29 pass. Native mouse gestures verify
120-degree zigzag chains with 48-unit bond lengths, one Undo and C7H16 3D
generation. All 14 explicit ring templates passed native placement and RDKit
3D generation with independent expected formulas (including pyridine C5H5N,
pyrrole C4H5N, furan C4H4O and thiophene C4H4S). Existing native Draw, charged
atom editing, chirality, UFF/Metal preview and persistent label/PNG/GIF tests
also pass. Selected local CLT still lacks XCTest; genuine before/after attempts
were recorded, and the standalone adapter executed actual core assertions.
See skeletal-drawing-2026-10-20.md for exact scope and evidence.

## Draw automatic preview — 0.10.6

Native AUTO_DRAW_PREVIEW_PASS checks real RDKit automatic generation and actual
Metal scene updates: rapid edits produce hexane C6H14; ethanol-to-dimethyl-ether
changes retain C2H6O/9 atoms but update the displayed atom sequence and geometry
identity; an obsolete cancelled result cannot replace current geometry. An
intentionally over-valent fluorine is rejected and reported, then correction
automatically recovers. Clearing the graph immediately removes the old preview.
The existing 14-ring, chain/Undo, persistent labels/PNG/GIF, chirality, periodic
picker and 3D transfer tests pass too. Core33/three migrated suites, Python29
and signed ARM64 build pass. Evidence: /private/tmp/chemviewer-0106-native.log,
chemviewer-0106-python.log and chemviewer-0106-build.log. The user's original
unsaved failing drawing was unavailable; no specific invalid valence is inferred
for that session from the synthetic rejection test.

## Remote transport — 0.10.7

No parser, energy conversion or geometry algorithm changed. Remote transfers
must preserve source bytes/SHA-256; cached files go through the existing parser.
Thirteen hermetic tests cover quoting, environment-folder resolution, cached
refresh, changed-file edit refusal, upload isolation, missing-input/SLURM/local-
dispatch refusal, supported Run/Resume calls, actual CSV energy/name retention,
environment inspection and timed-out process cleanup. Mocked launch is explicitly
not a calculation or scheduler-success assertion. Native remote-sheet acceptance
checks persisted profiles, bundled authentication helper and invalid-host errors.
Core33 plus three migrated suites and all 42 Python chemistry/drawing/workflow/
remote cases pass; strict signed ARM64 packaging passes. Live ORCD evidence and
limits are in remote-connections-2026-10-20.md. No user calculations were rerun.

## Persistent remote transport — 0.10.8

All 45 Python regressions pass (16 remote). New cases exercise multiple requests
and error recovery in one actual helper process, and execute the exact generated
SSH shell command locally without sending stdin EOF. This catches passing the
serve flag to Bash rather than Python. Native REMOTE_SESSION_PASS verifies one
process for parent/child/error/read, exact XYZ bytes and basename in the native
cache, cache-only returns, explicit refresh after directory changes, and
disconnect/reconnect. The real native pipe test caught a length-buffered read
stall during development; release uses immediate POSIX pipe reads.

Packaged REMOTE_NAVIGATION_PASS on authenticated ORCD measured initial1282ms,
warm uncached11ms and cached0ms (integer timing), with identical remote helper PID
and exactly two network requests. It listed the saved starting directory only;
no jobs, chemistry calculations or remote file writes were performed. This is a
single live timing sample, not a universal performance bound. REMOTE_CONNECTION_PASS
checks the actual updated sheet; its window capture was inspected. Signed arm64
build, 33 standalone core cases and three migrated suites pass; local XCTest is
still unavailable under CLT. No scientific parser/model/conversion changed.

## ORCA inputs and document isolation — 0.10.9

Eight additional independent core cases cover Cartesian elements/indexing and
charge/spin;2Bohr→1.058354421806Å (1e-6Float tolerance); Fortran exponents; quoted
XYZ references; relative-file and explicit remote-cache mapping; source-only
templates/internal forms; rejection of nonfinite/unclosed/invalid-spin/ambiguous
units; and multiple input geometries without fabricated energies. Core41cases
pass through the explicit standalone adapter, plus3migrated suites. Before/after
swift test attempts still fail because local CLT lacks XCTest; these are not
reported as successful XCTest runs.45Python cases pass.

Native DOCUMENT_WORKSPACE_PASS covers50loaded switches with one renderer/mesh,
view/selection/label restoration, inactive timers, independent edit/undo/drawing
state, dirty-close refusal, actual Cmd-W dispatch, template Source, Abstract
restoration and closed-document data cleanup. Existing smooth-pointer/label/
PNG/GIF regression and full persistent-label/skeletal-drawing/auto-preview/chiral
import regressions pass. Live REMOTE_TREE_PASS verifies persistent root/child
listing and separate remote XYZ/input tabs with explicit companion retrieval,
exact0.74Å synthetic H2 and no inferred energies. No jobs were submitted; real
SLURM chemistry completion remains outside this validation. Detailed evidence:
document-workspace-2026-10-21.md.

## Remote explorer recovery — 0.10.10 (2026-10-21)

Diagnosed sidebar initialization occurring only onAppear while busy requests
skip loading, plus delayed settings-sheet invalidation and hidden non-molecular
files. A cancellable connection-identity task now waits for busy operations and
loads absent root contents. Profile invalidation lives in the model, independent
of the sheet. All files initially visible, Home/Parent navigation, explicit
loading/empty/filter states, and minimum folder-list height added. Manual
Browse/Refresh remains available after errors without indefinite retries.

Final signed arm64 build32 passes 41 standalone core cases and three migrated
suites (XCTest remains unavailable with this CLT toolchain). Remote Python16
passes. Native REMOTE_EXPLORER_PASS verifies busy mount/reload of missing root
nodes/empty child/connection changes/helper reuse with isolated local fixtures.
REMOTE_SESSION_PASS verifies persistent RPC/cache/recovery/refresh integrity.
Live read-only ORCD sidebar displays the saved folder's10entries/9directories;
window capture inspected. Timing1169ms first/10ms warm/0ms cached, same remote
helper for timing requests. No jobs submitted or personal calculations modified.

Evidence: /private/tmp/chemviewer-0110-final-build.log, *-python.log,
*-explorer-final.log, *-session-final.log and *-live.log; scoped window captures
in Downloads/chemviewer-remote-evidence/{explorer-loading-regression,live-explorer-0110}.png.
User AGENTS.md edits preserved/excluded. Quit/reopen needed for installed update.

## Unified SSH/ChemRefine validation — 0.10.11 (2026-10-21)

Signed arm64 build33:41 standalone core regression cases plus3 migrated suites
pass. Full XCTest remains unavailable with the selected CLT toolchain; core
code was not changed. Python48 passes, including exclusive remote creation,
loopback forwarding/quoting, GUI bootstrap/EOF-owned shutdown, all six launch
actions using supported mocked APIs, and non-SLURM/missing-resource rejection.

Native live REMOTE_WORKFLOW_PASS: an exclusive synthetic water workflow created
on ORCD opens inside ChemRefine with dispatch:slurm, relative paths and no Mac
ORCA injection; remote GUI browse sees its files; form/template drafts are saved
remotely. Native Run and intercepted embedded Resume reject dispatch:local
before submission. Remote native file-picker and GUI window captures inspected.
No actual SLURM job submitted; scientific remote execution remains unvalidated.
Exact synthetic remote folder removed after seed-hash/home/prefix checks and
verification its own GUI process exited. Existing login/calculations untouched.

Local WORKFLOW_RUNNER_PASS and DASHBOARD_ACTIONS_PASS retain actual detached
two-step ChemRefine/PySCF H2 execution, saved draft/template handling, Run/Resume/
targeted rebuild/rerun, recovery monitoring and energy table. HF/STO-3G reported
-1.1167593074Eh. UMA environment/per-step controls and centered labels regressions
pass. Simplified SSH settings REMOTE_CONNECTION_PASS and explorer recovery
REMOTE_EXPLORER_PASS also pass on this Mac.

Evidence: /private/tmp/chemviewer-0111-final-release-build.log, *-python-all.log,
*-remote-final.log, *-local-final.log, *-settings-final.log, *-explorer-final.log;
Downloads/chemviewer-remote-evidence/{remote-chemrefine-tab,remote-workflow-picker,
remote-browser}.png. Local calculation evidence path is recorded in local-final.
User AGENTS.md changes preserved and excluded from release commits.

## Multiplex forwarding fix and explorer controls — 0.10.12 (2026-10-21)

Reproduced the user's disconnect with healthy HTTP200 and live GUI process while
the multiplexed forwarding setup child had already exited0. The old2-second
monitor treated successful setup as failure. Explicit -O forward/-O cancel now
tracks master-owned bindings; only the foreground GUI child is monitored as a
persistent process. Readiness waits for successful control-command completion.
An independent live proof cancels the exact listener while the GUI child remains
alive and leaves the user's SSH master untouched. No connection safety settings
changed. The previous0.10.11 startup test ended before its monitor caught this;
that startup gate did not establish sustained stability.

Explorer now persists Name/Extension sorting, keeps folders first, groups mixed-
case extensions, naturally orders numeric names, and sorts recursive children.
Double-clicking labels enters a folder; disclosure arrows still expand the tree.
Root navigation can wait behind active RPC without opening a new SSH login.

Build34/0.10.12 signed arm64:41 standalone core assertions +3 migrated suites pass;
Python48 pass. XCTest unavailable with selected CLT (core not changed). Native
REMOTE_EXPLORER_PASS verifies ordering/persistence and a real double-click located
from rendered text in its own window, folder entry and cached return on one helper,
plus existing busy-load/identity/missing-node checks. Capture inspected. Initial
accessibility-based test could not locate SwiftUI's lazy label; replaced with
window-scoped Vision text location and actual AppKit mouse events.

Final live REMOTE_WORKFLOW_PASS holds a valid unsaved draft20seconds across monitor
polls, verifies draft and HTTP survival after setup exits, remote form/template
saving, remote picker, SLURM defaults/local-dispatch rejection and forwarding
closure. An initial test draft used an invalid space-containing step name; fixed
the synthetic draft to valid underscores, then the full test passed. No actual
SLURM jobs submitted. REMOTE_SESSION_PASS retains persistent RPC/cache/integrity.
Exact synthetic remote fixtures removed with home/prefix/seed-hash guards and
owned-GUI-exit verification; personal calculations/login unchanged.

Evidence: /private/tmp/chemviewer-0112-final-build.log, *-python.log,
*-explorer2.log, *-remote-final.log, *-session-final.log, *-forward-proof.log;
Downloads/chemviewer-remote-evidence/{explorer-loading-regression,
remote-chemrefine-tab,remote-workflow-picker}.png (not committed).
AGENTS.md user changes preserved/excluded. Quit/reopen installed app for update.

## BosTMC screening — 0.11.0 / build35 (2026-10-21)

The 18 new independent `python_tests.test_bostmc` cases plus 48 existing chemistry,
drawing, workflow and remote tests pass (66 total). Oracles cover quoted/multiline
CSV/BOM, all 43 supplied headers, duplicate-refcode spin rows, exact raw energy
strings, numeric AND filters, missing/nonfinite exclusions, array same-entry
bounds and structured bond/index separation, sorted pages, injection rejection,
source-change invalidation, malformed rows, inline XYZ, spin-directory file
lookup, background startup and a 1050-row streamed export. Array descriptors retain
their source encoding and units; nested tuple encodings containing mixed indices
and values require dataset-specific inspection before scientific use.

Native `--bostmc-smoke-test` passes on this Mac with synthetic FeN6 (seven atoms,
independent 2 Å coordinates), singlet/triplet CSV records and artificial energies.
It verifies exact energy text, combined filters, source text, independent/deduplicated
viewer documents, charge 2/spin 1 and spin 3 propagation, and unchanged input CSV.
Native document-workspace regression verifies 50 switches and unchanged view/edit
state. Persistent remote-session loopback verifies helper reuse and recovery.
The mandatory signed arm64 build passes 41 standalone core assertions plus 3
migrated suites; XCTest is unavailable in the installed Command Line Tools.
No core parser changed for this feature.

A real authenticated SSH test indexed an exclusively created synthetic catalog,
combined electronic/geometric criteria, preserved raw energy precision and spin
records, resolved the singlet XYZ/Psi4 files, SHA-verified selected geometry bytes,
and exported filtered CSV. Its final run verified cleanup of the exact synthetic
dataset and private index. No calculation or scheduler submission occurred.
Local evidence is under `/private/tmp/chemviewer-bostmc-*` and
`~/Downloads/chemviewer-bostmc-evidence/bostmc-native.png`; it is not shipped.

Limits: the actual BosTMC CSV/root paths are pending. No real catalyst descriptor
has been independently checked; production-scale timing/quota behavior and exact
array encodings remain unvalidated. Screening criteria select records, not proven
catalytic activity. Psi4 `.dat` is source inspection only.

## Local BosTMC actual-catalog validation — 0.11.1 / build36 (2026-10-22)

The user's explicitly provided `~/Documents/BosTMC/BOSTMC-complete.csv` contains
263,235 rows, 43 headers, complete embedded XYZ, and MOL2/per-atom lists (2.7 GB).
A streaming v2 import took 33.085s and produced 283.3 MB of SQLite data. Direct Python
backend measurements: first page 0.0037s; square-planar filter 0.1295s (72,751 matches);
gap 1–3 eV filter 0.1041s (47,618); first raw detail 0.0007s; gap histogram 0.0294s.
These are single-run backend timings on this Mac, not GUI/SSH latency promises.

An independent complete CSV scan verifies 263,235 rows and 8,042 combined square-
planar/gap 1–3 eV matches, all 43 raw fields at first/middle/last sampled IDs, first
36-atom XYZ with Ni x=-1.0222118919Å, and the first dipole vector norm against its
CSV magnitude. Native actual-catalog acceptance covers local filtering, category
choices/ranges, embedded preview without SSH, orbital descriptors, histogram count,
two slider-handle drags, and unchanged source size/mtime. Synthetic native catalog
regression retains exact coordinates/energies and independent charge/spin documents.

Python 71 tests pass (previous 66 plus 5 compact-index, statistics/histogram, UTF8/
multiline raw-offset/export, no-remote-CSV resolution and query-plan oracles).
Mandatory signed arm64 build retains 41 standalone core assertions plus 3 migrated
suites; selected CLT lacks XCTest and no core parser changed. Private evidence:
`/private/tmp/bostmc-local-performance.log`, `bostmc-local-independent.log`,
`bostmc-hybrid-python-final.log`, `bostmc-hybrid-actual-release3.log`,
`bostmc-hybrid-synthetic-release.log`, `bostmc-local-native.png`, and
`chemviewer-bostmc-hybrid-release36-final.log`. Actual CSV/data/captures are not shipped.

Graphs preserve CSV units and values; histogram population is the full catalog,
missing/nonfinite values are excluded, no cross-property normalization/activity
ranking is inferred. New actual remote BosTMC output lookup remains unvalidated
because the live SSH request timed out; synthetic resolver and persistent-session
regression cover the wire path. Source CSV must remain available for deferred cells.

One repeated synthetic slider drag was missed before explicit test-window
activation. The harness now activates/layouts its own window before delivery;
both handles passed in two consecutive native runs (release2/release3 logs).
No success is inferred from the earlier failed run. Local source/filter/graph
checks passed in that run as well. The final live SSH resolver check exceeded
20 seconds; local XYZ selection/filtering needs no SSH and remained functional.

## SSH timeout diagnosis / recovery — 0.11.2 / build37 (2026-10-22)

Independent read-only probes reproduced 8–10 s trivial-command timeouts through both
ChemViewer's private master and the user's configured master. Both masters answered
local -O check; debug logs reached mux session IDs without remote command output.
A nonmultiplexed connection reached the server and required keyboard-interactive
MFA, so a new interactive master was prepared. Its successful authentication marker
was published; nevertheless plain printf timed out 10 s and SFTP pwd timed out 12 s.
No ChemViewer helper, CSV, Python environment or calculation is needed to reproduce
these stalls. This local evidence does not establish a cluster-wide outage or
identify the exact remote service/filesystem cause. The longer plain printf probe also timed out after95 seconds; remote browsing
success remains unverified.

The product defect fixed here is explicit authentication reusing a stalled socket.
Python 73 tests pass: new oracles verify conditional/atomic active-socket publication,
failed-auth rollback, preservation of the old socket, matching future SSH arguments,
keepalive arguments and rejection of unsafe markers. Native REMOTE_SESSION_PASS
verifies persistent helper reuse, error recovery, cache refresh and exact XYZ bytes.
Mandatory signed arm64 build retains 41 standalone core checks plus 3 migrated suites;
XCTest is unavailable under selected CLT. Scientific parsers/calculations unchanged.
No remote jobs or user masters were stopped, and no run was resubmitted.

Private evidence: /private/tmp/chemviewer-ssh-probe-{custom,configured,independent}.log,
chemviewer-ssh-recovery-{live,python,native,build}.log and
chemviewer-ssh-session-startup-long.log. Credentials/keys are never stored by the
recovery mechanism. Official reference for keepalive/control semantics:
https://man.openbsd.org/ssh_config . ORCD escalation reference:
https://orcd-docs.mit.edu/accessing-orcd/ssh-troubleshooting/ .

## 0.12.0 — portability baseline (2026-10-23)

Real Swift6.1.3 XCTest on Linux arm64 (Docker official swift image) passes47cases (44core +3migrated suites);
three migrated parser/editing/state suites and six real executable tests pass on
Linux and Mac. The selected Mac CLT lacks XCTest; before/after genuine attempts
fail explicitly, while the standalone adapter passes44 core assertions. No
claim of local Mac XCTest success is made. Hosted Windows XCTest47 has also passed. Final all-platform gate results are
linked from [PR1](https://github.com/ignaciomigliaro/ChemViewer/pull/1).

The Python redistributable suite passes91tests with3explicit optional licensed-
corpus/artifact skips, including the coverage-gate self-tests. All seven
helper modules are measured (approximately83% combined line/branch coverage).
The previous full discovery depended unconditionally on a missing proprietary
water output: those two exact-corpus checks are now optional and a checked-in
synthetic negative-mode/energy/vector oracle is mandatory. No licensed fixture
is redistributed. Per-file floors retain lower legacy coverage honestly.

Portable export tests retain source units, missing optional values, separate IR/
Raman properties, negative frequency, source frame, full Double energy and source
text including Unicode/closing-script content. Water oracles verify0.95720Å
distance and two inferred bonds; exported XYZ round-trips frames/energy without
overwrite. Fragment math is checked against independent Cartesian dot/cross,
3D7-unit-length and signed-axis oracles, plus existing rigid-body invariance.

Five actual Chromium checks exercise canvas pixels, rotate/fit, click measurement,
resize, downloads, trajectory playback, negative-mode animation/equilibrium export,
text injection isolation, offline networking and source-only inputs. Synthetic
fixture screenshots in docs/images demonstrate the portable interface; they are
not reference-app captures or quantum predictions. Physical Windows/Linux desktop
interaction and full UI parity remain unexecuted. Native physical Mac smoke
results and final hosted CI evidence are recorded in CONVERSATION-HANDOFF.md.

Hosted Linux testing exposed a hard-coded /private/tmp SSH control path. It now
uses the host temporary directory on Linux while retaining the short canonical
Mac path for existing masters/socket limits. Hermetic tests check private
permissions and symlink refusal. Platform-specific ORCA/CUDA preflight branches
are now tested with explicit platform/file-probe mocks on both hosts; no engine
is executed. This preserves coverage floors instead of lowering them on Linux.

Hosted run[40004224822](https://github.com/ignaciomigliaro/ChemViewer/actions/runs/40004224822)
passes the complete Linux/Windows/Mac matrix, Python science/coverage and native
Mac packaging gates at candidate16a3702. Downloaded Mac portable artifact was
hash-verified and tested independently after relocation; all5browser cases pass
after explicit render synchronization in the picking harness. This adds no
physical Windows/Linux or full-interface parity claim. The final commit's own
required CI results are linked on PR1 before its version tag is published.

A separate native download test then exposed a release-blocking resource bug:
RemoteConnection and its smoke helpers called Bundle.module directly, whose
generated accessor searched the app root or the build machine's absolute path,
while packaged assets live in Contents/Resources. The signed CI app crashed
before its GUI opened. All native lookups now share the packaged resource
resolver, and a new headless relocated-archive/negative-helper gate prevents
local fallback from masking this defect. Earlier build/signature success is
not native runtime acceptance. Final physical downloaded-app retest is required.

Post-fix candidate6a3da93 passes the complete required hosted run
[40005895948](https://github.com/ignaciomigliaro/ChemViewer/actions/runs/40005895948),
including the native archive's contained-resource/missing-helper gate. Native
artifact12524422347 (SHA-2560e08496bb83ff5cabc3d2e575070994926b04a51b3fbf107010cbbbe5f903237)
was downloaded and independently passed native REMOTE_SESSION and BOSTMC workflows
on this physical Mac. Its general render smoke reached the shader-location
assertion but falsely rejected /tmp versus /private/tmp aliases. The assertion
now canonicalizes both paths and requires a directory boundary; final physical
render acceptance uses that correction, without relaxing resource containment.

## BOS-TMC coordination filters — 0.12.1 (2026-10-26)

Ten new independently authored catalog tests cover numeric 1–12 dropdown/table
ordering (including missing values and reverse order), required-element subset
matching, extra donors, exact N/Na and C/Cl distinction, duplicate donors, malformed
and absent data, singular header compatibility, combined criteria, raw CSV export,
retained old caches, indexed query plans and embedded remote-helper dispatch.
The full Python suite passes 104 cases with three optional proprietary-fixture
skips; BOS-TMC line/branch coverage is 92.6%, above the existing 91% floor.

Read-only acceptance on the supplied 263,235-record catalog compared the complete
indexed N/O result-ID set against an independent `csv` + `ast.literal_eval` scan:
83,923 N-and-O records and 6,079 when also requiring Fe. Numeric categories are
0 through 17 in numeric order. The source size and modification time did not
change. Index construction plus the independent scan took about 62 seconds on
the development Mac. These checks concern declared descriptor membership and do
not establish catalytic activity or a structural bond-assignment algorithm.

Native acceptance exercises all 118 periodic-table buttons, N/O selection and
Na toggle/removal, subset filtering with additional S donors, original property
filters, source precision, separate spin records and unchanged source CSV. Shared
single-element builder periodic-table acceptance is rerun separately. Physical
native results and hosted release checks are recorded in the continuation handoff.

## Vibration controls and displaced XYZ — 0.13.0 (2026-10-30)

Three new core regressions use independent arithmetic for signed displacements,
clock timing, freeze/resume, speed continuity, maxima and invalid data. For
source O=(1,2,3), vector=(0.2,-0.4,0.6), amplitude=0.5, the positive seed is
(1.1,1.8,3.3) and negative seed (0.9,2.2,2.7). XYZ round-trip preserves atom
identity/order/coordinates and drops source energy. Imaginary frequency, IR
intensity, Raman activity and original geometry are unchanged. Missing vectors,
invalid phase/amplitude, nonfinite values and arithmetic overflow are rejected.

The native fixture is the independently authored synthetic-modes.out already in
Tests/fixtures/integrated-building; it is a parser fixture, not a calculation.
For its mode 8, amplitude 0.5 gives O x=±0.1 and first H x=0.708/0.808. The
native harness checks actual buttons, Metal pixels for violet arrows in each
display style, clock propagation and exported numeric values. Physical Apple Silicon checks passed: native toggles, freeze/resume, both maxima,
source preservation and XYZ round trip. Violet sample counts (every second
pixel in each dimension) were Paton 5,005; Publication 4,013; Soft spheres 4,001;
Large spheres 204; Sticks 9,806. Large-sphere visibility uses display amplitude
1.5 so arrows extend past spheres; coordinate extrema use amplitude 0.5.
General Metal/source/XYZ, 50 document-switch and GIF regressions also pass.
All 107 Python cases pass with three optional proprietary-fixture skips and all
module coverage floors. Hosted coverage/XCTest gates remain pending. No physical
claim follows from CI.

## Appearance compatibility regression — 0.13.1 (2026-11-02)

No scientific or vibration algorithm changed. Isolated actual 0.12 and reported
0.13 apps ran the same synthetic-water --smoke-test/--capture-window sequence on
the same physical Mac. Captures under /private/tmp/chemviewer-appearance-qa show
that SDK26.5 produces the accepted white panels/compact menus, while the SDK13.0
mislabeled 0.13 build produces gray panels, stretched menus and legacy pickers.
The corrected source app reports SDK26.5, passes core47/three migrated suites,
general Metal/source/export and the five-style vibration-button/extrema checks.

The SDK metadata gate accepts the preserved real 0.12 executable and rejects
the installed reported 0.13 executable against the same expected SDK26.5. Archive
acceptance additionally patches a disposable copy's metadata to reproduce the
bad SDK and requires rejection; the shipped signed app is not patched. This is
a packaging/appearance check, not a scientific acceptance claim. Hosted and
independent downloaded-app results are retained in the release PR.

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

Metal boundaries are an explicit element policy (atomic numbers 3–4, 11–13,
19–31, 37–50, 55–84, 87–116), not oxidation-state or bond-order analysis.
Common metalloid ligand atoms remain traversable. Periodic-table references:
[RSC table](https://periodic-table.rsc.org/) and
[RSC polonium discussion](https://periodic-table.rsc.org/element/84/polonium).
No reference assets are redistributed. The synthetic fixture is a graph oracle,
not an equilibrium geometry or independently calculated energy.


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

Local validation (2026-11-13, physical arm64 Mac, macOS 27.2, Swift 6.4.2,
SDK 26.5): camera acceptance PASS; native smooth, manipulation, fragment
rotation/placement, document-workspace (50 switches), animation/GIF, vibration
and general smoke PASS. Build passed 51 standalone core regressions and three
migrated building suites. Signing/arm64, relocated archive, SDK provenance,
wrong-SDK and missing-resource negative controls PASS. Both conventional app
installations refreshed; the existing user process was left running.

Raw local evidence: /private/tmp/chemviewer-camera-0.13.10 and
/private/tmp/chemviewer-camera-build.log (ignored, not distributed). Full local
XCTest remains unavailable under Command Line Tools (missing XCTest module),
and SDK 27.2 cannot compile existing SwiftUI macros; the documented SDK 26.5
build was used without modifying system files. Optional OS window capture
failed with “could not create image from window”; Metal image acceptance passes.
Hosted checks and downloaded artifact acceptance are tracked in the release PR;
these local results do not imply either has passed.

User clarification: middle-button drag pans the camera in the pointer direction,
including over atoms and while editing mode is enabled. It never edits molecular
coordinates or selection. Coordinate translation uses Control-right-drag only
while the explicit Drag toggle is on; disabling Drag prevents coordinate edits.
Ordinary right-drag rotates, left-click selects and Option-right-drag rotates a
fragment only while Drag is enabled. The top-toolbar Drag toggle shows its state.
The native camera regression checks pan displacement in points and confirms that
panning preserves orientation, scale, geometry and selection; disabled dragging
is also checked. Validation above predates this clarification unless stated below.


Final clarified mapping acceptance (2026-11-13): local native camera, middle-pan
atom/background pointer displacement, disabled-coordinate-drag gate, manipulation,
smooth interaction, ligand selection/rigid drag, fragment rotation and 50-switch
document-workspace checks PASS. Pan retains orientation, zoom, selection and all
coordinates; Control-right coordinate translation remains gated by Drag.
Both installed executable SHA-256 values match the local release:
9b79ad5ff8f397a1e09dd4fb59601315c0f8118749ec9a15efa1e00af4bf0f30.
Local relocated package/SDK and both negative controls also PASS.

Hosted implementation commit 712ae9d passed all six platform/scientific jobs in
run 43456073106, including genuine native XCTest and the Windows/Linux/Mac
portable/browser/coverage checks. Its release gate caught the forgotten portable
CLI version declaration; that declaration is now 0.13.10 and the local docs gate,
CLI --version and all six CLI regressions PASS. Final revision gate outcomes are
recorded in PR23; no earlier failed aggregate is relabeled as passed.

Independently downloaded arm64 artifact 14053684779 (implementation 712ae9d),
SHA-256 d27f5baa24df9ecd6b2fa4963a7ae17c315c57fadce88cc54d8c8d26a2e13c25,
passed relocated-resource/SDK gates with negative controls and physical-native
camera/pan/disabled-drag, manipulation and general launch/open/Metal acceptance.
Evidence: /private/tmp/chemviewer-middle-pan-ci/evidence and
/private/tmp/chemviewer-middle-pan-0.13.10. The specialized ligand test's first
run timed out; its final retry passed. Optional OS full-window capture remains
unavailable; Metal captures pass. No full Chemcraft parity is claimed.


## Whole-fragment numeric edits and bond generation — 0.13.11

Original fixture: Tests/fixtures/integrated-building/synthetic-internal-coordinates.cvproject.
This is a branched synthetic graph in angstrom, not an optimized structure.
Tabulated Cartesian oracles use independent Python complex-plane rotations;
python_tests/test_internal_coordinates.py verifies target 3 Å / 60°, unchanged
fixed atoms and every within-fragment pair distance using scalar dot products.
Swift tests compare every coordinate (2e-6 Å), symmetric movement, 0/180° pole
recovery, isolated components, topology retention and ring/invalid-input refusal.
The existing original Fe-chelate/Ru-bridge fixture independently checks whole-ligand
translation and exact -90° Cartesian rotation with both metals fixed.

Bond tests cover manual orders, explicit missing close pairs, newly entering
contacts, explicit regeneration, idempotence, unchanged coordinates and invalid
cross-geometry comparisons. Native --internal-coordinate-smoke-test edits actual
number fields, activates native Apply/Create/Generate buttons, compares the
fixture oracle, tests gated Control-right-drag/new-contact toggle, Undo/Redo and
project persistence. Build runner currently passes 58 standalone core cases
and three migrated suites; the independent Python fixture oracle passes.
Full local XCTest remains unavailable under CLT. Native/hosted/download outcomes
must be recorded before declaring the release validated.


Local acceptance (2026-11-13, arm64 macOS27.2/Swift6.4.2, SDK26.5): final
--internal-coordinate-smoke-test PASS using actual number fields and native
Apply/Create/Generate buttons. Tests verify whole-branch coordinates against the
independent fixture oracle, one-step coordinate+bond Undo, Redo, auto-generation
on/off, source preservation and project connectivity persistence. Native ligand,
manipulation, fragment rotation, camera/pan/gate, smooth interaction, 50 document
switches and general opening/Metal checks also PASS. The fixed-topology ligand
smoke deliberately turns auto-generation off; automatic new contacts have their
own enabled/disabled acceptance. No source coordinate or unit conversion changed.

Final build passes 58 standalone core regressions and three migrated suites;
Python scalar oracle, guide/version checks, arm64/signature and relocated SDK /
resource checks with both negative controls PASS. Baseline and final full
swift test attempts remain unavailable under CLT (missing XCTest); genuine
hosted XCTest/coverage and downloaded-bundle acceptance are required next.
Both installed copies refreshed without closing the user process. Local binary
SHA-256: 8d3505f9757528a6170828116fd90abeaa43f1d02eb1dd66b779e990f536e4e0.
Evidence: /private/tmp/chemviewer-internal-coordinates-0.13.11 and
/private/tmp/chemviewer-fragment-edit-build.log. Hosted/downloaded/release
outcomes will be recorded in the release PR. No full Chemcraft parity is claimed.

## Paste coordinates — 0.13.12

Two core regressions exercise exact Cartesian vectors using binary-exact scalar
values (0, ±0.75, 0.5, −0.25), case/atomic-number normalization, CRLF, full XYZ
trajectory comments/energy retention, and refusal of malformed, unknown-element,
nonfinite, empty and corrupt-count input. No coordinate conversion is applied.
Native `--paste-coordinates-smoke-test` enters text in the real sheet and invokes
Render, checks invalid refusal, exact coordinates, source retention, dirty state,
original edited-tab preservation and live Metal PNG output. Execution outcomes
are recorded in the handoff; hosted XCTest is a separate gate.

Local validation (2026-11-16, arm64 macOS27.2/Swift6.4.2, SDK26.5): 60 standalone
core regressions and three migrated suites PASS; full swift test attempted and
blocked by missing XCTest under CLT (not a passing XCTest run). Signed arm64
build and relocated resource/SDK gates with both negative controls PASS.
Final UUID-isolated native paste acceptance PASS: real text editor/Render,
invalid refusal, exact scalar Cartesian oracle, original edited tab/Undo retained,
new dirty tab/source, live Metal projection and visually inspected PNG. Native
internal-coordinate regression also PASS. The initial test timed out because its
singleton window awaited a reopen event; the harness now sends that event only
to its owned UUID app. Test setup/control lookup failures were corrected before
the passing final run; they are not relabeled as passes.
Fixture: Tests/fixtures/pasted-coordinates.txt (synthetic, unoptimized); SHA-256
dd1fe89a85a24b7d46013bd269cc5a03a1b3c183d24051dc4bf55c52de97be75.
Evidence: /private/tmp/chemviewer-paste-evidence-validated and
/private/tmp/chemviewer-paste-internal-regression. Final local executable SHA-256:
6d51a6c12bf5f30994fce5233bcc1ab5f35eb5fdcc0717e941833bf66e7a4b15.
Hosted XCTest/coverage, independently downloaded artifact and broad manual
clipboard/external-display acceptance remain separate and pending.

Final packaged general launch/open/Metal/XYZ-export/Undo/five-tab/negative-mode
regression PASS. Both /Applications/ChemViewer.app and the existing
~/Applications/ChemViewer.app were refreshed with install-macos.sh --no-build;
running user work was not closed. Quit and reopen to use 0.13.12.

## Direct Coord-tab paste — 0.13.13

The Coord tab now always contains a multiline coordinate paste area, including
an empty workspace. Click it, press Command-V and Render; no Edit menu or dialog
is needed. Full XYZ or Element X Y Z rows in Å open a new unsaved document tab.
The existing row editor remains below the paste area in a resizable split.
Malformed input stays inline; original documents and edits remain available.
This supersedes the 0.13.12 Coord action that opened a dialog. The optional
Edit-menu and toolbar dialog remain available. Core parsing and units are unchanged.

0.13.13 local validation (2026-11-16, arm64 macOS27.2, Swift6.4.2/SDK26.5):
60 standalone core regressions and three migrated suites PASS. UUID-isolated
native acceptance PASS for direct paste in empty/loaded Coord tabs, no dialog,
inline invalid refusal, exact fixture coordinates, retained original edits/Undo,
new dirty tab/source and Metal PNG. General packaged opening/export/Undo/five-tab/
negative-mode regression and relocated resource/SDK checks with both negative
controls PASS. Evidence: /private/tmp/chemviewer-coord-direct-paste and
/private/tmp/chemviewer-coord-direct-general; fixture/hash unchanged from 0.13.12.
Both installed copies refreshed without closing user work; executable SHA-256:
166225b80f59dd44fabca84db07346815141624e28a865504fb349c09aad35fa.
Full XCTest remains unavailable under local CLT; hosted CI/downloaded artifact
and broad manual clipboard/external-display acceptance remain pending.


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

Local acceptance (2026-11-18, arm64 macOS27.2.1 / Swift6.4.2 / SDK26.5):
60 standalone core regressions and three migrated suites PASS. The isolated native
hydrogen-visibility test PASS, including actual mouse deselection, bond picking,
caption counts, two-stage GIF renderer retention and Metal export. Captured PNG
visually verified: O and the selected H/bond only. General packaged opening,
export, Undo, selection, source, five tabs, depth, negative-mode and animation
regression PASS. Relocated resource/SDK checks and both negative controls PASS.
Full swift test attempted: blocked by missing XCTest under CLT. Initial default
SDK27.2 build failed on its documented missing SwiftUIMacros; final compatible
SDK26.5 build passed. Hosted CI/downloaded artifact and broader manual acceptance
remain separate; no full Chemcraft parity claimed.
Evidence: /private/tmp/chemviewer-hydrogen-0.13.14,
/private/tmp/chemviewer-hydrogen-general-0.13.14,
/private/tmp/chemviewer-hydrogen-build.log. Executable SHA-256:
ec652228cf4431f28ad4405dd87eef6438f8f0b056865d39e02fbb67fb7f9d36.
Both installed app copies refreshed using install-macos.sh --no-build without
closing user work. Quit and reopen /Applications/ChemViewer.app to use 0.13.14.

## Viewport activation recovery — 0.13.15

This change affects AppKit/Metal lifecycle only. The native regression uses
original synthetic O/H/H Cartesian rows and checks exact atom and selection
preservation plus unchanged projection/camera across activation notifications.
Completed GPU frames, subsequent camera response and continued animated drawing
are separate assertions. The regression fails on the unpatched renderer at
NSApplicationDidBecomeActiveNotification. No parser, units, energies or
normal-mode mathematics changed. Original intermittent-freeze reproduction
remains unconfirmed; see CONVERSATION-HANDOFF.md for executed checks.

## Reaction mechanism planning — 0.14.0

The isolated Mac fixture uses original CuCl and CuBr XYZ records and two
independently specified NH₃ geometries, with first-H x coordinates of 0.28 and
0.30 Å. The fixture exercises synthetic coordination, dissociation and rebinding
for integration validation. It establishes no chemical pathway or barrier.

After the real WebKit editor round trip, ChemRefine's directory planner and a
separate ASE/Python oracle verified four unique variant output directories,
two CPU cores per worker, zero GPU budget, and eight ordered stage plans.
Initial assembly adds one Cu–N contact at a core distance of 2.10 Å. The two
product-core distances are 4.20 and 2.05 Å, with one bond edit per stage and
six conserved atoms per endpoint. Stage two keeps identifiers 1 and 2 from
the optimized metal-complex reference and allocates 7–10 for fresh ammonia.
No refinement or optimization was submitted during this check.

Run `scripts/check-mechanism-plan.py` with the chemistry environment's Python
and the `input.yaml` path saved in the native evidence directory's
`workflow-path.txt`. The ChemRefine CLI dry run also passed.

The 0.14.1 destination-header layout change passed the same linked mechanism
planning oracle with the synthetic four-variant fixture.

In 0.15.0, the same four-variant fixture includes independent two-step lists
in each first-stage branch. The oracle checks branch numbering, eight distinct
templates, PySCF HF/sto-3g options, an ORCA PBE/def2-SVP frequency template,
single-point scoring, and the configured guesser timeout, conformer count and
seed. The updated ChemRefine dry run passed through all eight stage plans.
No engine calculations were submitted.

For 0.15.1 the native fixture explicitly selects an ORCA single point with
HF def2-SVP on the first reactant and leaves both endpoint preparation lists
empty on the second stage. The independent plan check verifies the exact ORCA
input and both empty lists after the WebKit round trip. ChemRefine dry-run
planned all eight stages. These checks cover configuration and planning.

The 0.15.2 mechanism fixture compares the live clipboard contents with the
complete exported YAML before the ChemRefine editor opens it. The same test
also copies a fresh, incomplete draft with an empty reactant source list.
Export retains the existing schema, geometry and variant checks.

## High-resolution graphics export (0.15.3)

On the physical Apple Silicon Mac, the packaged animation harness checked
right-handed quarter turns against Cartesian basis vectors for all three axes,
excluded the duplicate endpoint, and compared source coordinates before and
after sampling. ImageIO decoded four changing 2048 × 2048 GIF frames with the
expected delay and infinite looping. The same harness checked frequency and
trajectory export, transparency, annotation guides, and cancellation.
The 4096 × 2305 PNG decoded with 600 DPI on both axes. A separate binary check
confirmed the IHDR dimensions and the pHYs chunk of 23622 pixels per meter in
both axes. The viewport state and source atoms matched before and after PNG
export. The smooth-interaction and general Metal harnesses also passed.

## Fixed GIF framing (0.15.4)

The native Metal animation harness decoded GIFs from a single-geometry
rotation and a trajectory with different spatial extents. At 256 × 256 and
a 6 Å frame width, the diameter of the same red oxygen atom agreed within
one pixel across the clips. The 12 Å rotation gave half the pixel diameter
within rasterization tolerance. All three diameters agreed within two
pixels with the sphere diameter of 0.57 Å multiplied by pixels per ångström.

## 2D clipboard image (0.15.5)

The native drawing harness imported chiral alanine
(`N[C@@H](C)C(=O)O`) and checked that the 2D graph carried a wedge or dash.
The copied 577 × 538 PNG and TIFF decoded at identical dimensions, and AppKit
read the single item as an image. The PNG contained drawing pixels on a
white background. A visual check confirmed the hashed bond and atom labels.
The output was identical after panning, zooming and selecting an atom.
Copy left the graph and revision intact, and an empty sketch preserved the
existing private pasteboard item. The native drawing and 3D preview
regressions also passed.
