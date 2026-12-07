# ChemViewer feature guide

ChemViewer is an independent molecular visualization and computational chemistry
application. The native Mac app has the broadest workflow support; the new
[portable viewer](portable-viewer.md) provides a shared-parser viewing subset on
Windows and Linux. Version 0.12.0 is preparation for 1.0, not a full-parity claim.

## Open and organize calculations

On Mac, open XYZ trajectories, supported ORCA outputs/Cartesian inputs, Gaussian
geometry outputs, or saved `.cvproject`/compatible `.mvproject` structures.
Drag files into the application or use File → Open. Each document has its own
geometry, view, selection and undo state. Reopening the same source activates its
tab. Cmd-W closes the active document, with a guard for unsaved edits.

The left Result Explorer selects geometries and their associated modes. Arrow
keys browse geometries. Image shows the molecule; Abstract shows parsed facts;
Source retains original text; Coord edits coordinates; Image/Abs combines views.
Cmd-1 through Cmd-5 select these modes. ChemRefine is Cmd-6; Draw is Cmd-7.

An ORCA input with `* xyz` loads charge, multiplicity and Cartesian geometry;
`* xyzfile` explicitly resolves its companion. Internal-coordinate or template
inputs without supported Cartesian data remain source-only. Missing energies
and unsupported properties are never filled with guesses.

[Document isolation and file behavior](document-workspace-2026-10-21.md).

## Molecular display and measurements

Hold the right mouse button to rotate horizontally, vertically or diagonally;
middle-drag pans in the pointer direction and scrolling zooms. Left-click selects
atoms. The right
rail offers X/Y/Z ±15° rotations, closer/further arrows, magnifier zoom and Reset
camera (original orientation, centered fit). The **Drag** toggle enables coordinate
editing. The **Atom**, **Fragment**, and **Molecule** buttons beside it choose the
scope and enable Drag together. Use **Drag** again to return to ordinary picking.
Middle-drag always pans, including over atoms and in Drag mode.
Choose a representation/appearance from Display or the toolbar.
The default Paton appearance uses the attributed xyzrender palette. Bonds are
initially inferred by distance. Select two atoms and press Control-B to create
or remove their bond, or double-click the middle of a visible bond to remove it.
Explicit edits override inference and support Undo/Redo. This is connectivity
editing, not a quantum bond-order analysis.

Click atoms in order. Two atoms expose a distance; three expose an angle; four
expose a signed dihedral. Right-click clears selection. Enable the measurement
label to annotate it. Persistent labels can coexist, move by dragging, and appear
in PNG/GIF exports. Visible labels lets you select/remove a label or hide all.
Distances are in Å, angles in degrees.

[Interaction and measurement evidence](measurements-and-smooth-drag-2026-10-19.md),
[persistent labels](drawing-and-labels-2026-10-20.md).

## Geometry editing and projects

Coord accepts element symbols or atomic numbers and Cartesian coordinates.
Apply commits the draft. Bond-length/angle controls support the movement choices
shown in their inspector. Atom/Fragment/Molecule manipulation supports translation
and rotation about a chosen pivot. Edits invalidate source energies for modified
geometries; Undo restores the prior geometry and associated provenance.

### Drag atoms, fragments, or connected molecules

- **Atom** moves the atom you grab with the left mouse button.
- **Fragment** swings the grabbed atom and its smaller branches rigidly around
  the attachment to the largest branch. The attachment bond keeps its length.
  Grab the atom at the base of the substituent. You can also select the fixed
  atom, then the moving atom, and use **Build → Select Bond Side** to choose the
  attachment yourself. A group attached through multiple bonds has no single
  swing axis.
- **Molecule** moves the entire connected component you grab.

While holding the left button on an atom, press **2 / 8** for depth. In
Fragment mode, **4 / 6** twist around the attachment bond and **7 / 9** change
its length. The number row and numeric keypad both work. **Twist ±** and
**Bond ±** also work after selecting the attachment atom. The degrees and
ångströms fields set the steps. Release to commit one Undo, or press Escape
while holding the atom to discard the coordinate preview.

In Fragment mode, click selects a whole ligand or metal motif for the
existing numeric rotations. Ligand traversal stops at metals, including for
chelating and bridging ligands. Control-right-drag translates that motif and
Option-right-drag rotates it. Existing bonds are preserved, and **Add new
bonds** controls whether newly close contacts gain bonds on release.

Use New Molecule, Build → Add Atom (Cmd-Shift-A), or the fragment gallery (Cmd-B).
Choose an element and click a heavy atom to add a bonded atom. Clicking H
replaces H in place. Choosing a metal and clicking an existing metal replaces
that metal at its coordinates while retaining bonds. Use Coord for other
explicit element changes.
Choose a fragment and click blank space to place it or a host atom to attach it;
right-click finishes. Cmd-Shift-B opens editing/cleanup controls. Save reusable
fragments from a selection. Dummy X sites describe attachment points and must be
removed or resolved before a calculation. Save a project to retain editable
structure state and connectivity edits; export XYZ or ORCA Cartesian geometry
for other programs. XYZ does not store bonds: reopening XYZ re-infers connectivity.

The optional local chemistry runtime supplies **Clean geometry** with Automatic,
UFF and GFN2-xTB methods. Automatic routes metal-containing structures directly
to GFN2-xTB, tries UFF for other molecules and falls back to GFN2-xTB if UFF
bond assignment or atom typing fails. Select GFN2-xTB explicitly to use it for an
organic molecule too. Run `bash scripts/setup-chemistry.sh` once to install/update
the local backend; cleanup itself works offline. Existing runtime installations
need this update for GFN2-xTB.

Check total charge and spin multiplicity before cleanup. Inconsistent electron
counts, overlapping atoms, dummy sites, unsupported elements and nonconvergence
leave coordinates unchanged with an actionable message. GFN2-xTB supports H–Rn;
heavier elements require a suitable configured QM workflow. The optimization is
nonperiodic and gas phase. UFF is molecular mechanics; GFN2-xTB is approximate
tight binding. Neither guarantees the correct spin state, coordination isomer,
global minimum or transition-metal electronic structure.

Keep selected atoms fixed works with both methods. Converged results retain
connectivity and selection and can be undone; original electronic energies are
cleared. The status names the method and energy units (UFF kcal/mol, GFN2-xTB eV).
GFN2-xTB convergence requires free-atom forces ≤0.05 eV/Å; unconverged results
are not applied. Use ChemRefine for a more suitable QM/ML method when needed.

[Builder setup and limits](building-and-local-workflows.md),
[integrated project behavior](moleculeview-integration-2026-10-19.md).

## Draw molecules and generate 3D structures

Draw provides bond, element, move, erase, formal-charge, SMILES and ring tools.
Chain draws a zigzag alkane as one undoable action. More rings offers 14 explicit
ring templates, including common heterocycles. Auto 3D preview uses local RDKit;
Generate 3D triggers it manually. Invalid valences show an error; correction can
retry. Use 3D in Viewer transfers a valid generated structure as an undoable edit.
A stale or failed preview cannot be transferred. Save drawing drafts as JSON.

To paste a 2D structure into another app, enter a SMILES string, choose
**Load SMILES**, then select **Copy 2D Image** above the drawing. The copied
image includes any edits to the sketch and has a white background.

[Drawing workflow](drawing-and-labels-2026-10-20.md),
[ring and skeletal tools](skeletal-drawing-2026-10-20.md).

## Vibrations and spectra

Select an ORCA normal mode to animate its associated source geometry. Optional
vectors show printed Cartesian displacements. Negative frequencies remain
negative and are marked imaginary; display amplitude and animation rate are
visual controls, not IR intensity or physical vibrational time.

![Violet normal-mode arrows on the white Paton background, using a synthetic fixture](images/vibration-vectors.png)

The vibration control row below the viewport includes **Vectors: on/off**,
**Freeze / Resume**, **Max +**, **Max −**, and **Save displaced XYZ…**. Vectors
are dark violet on white backgrounds. Freeze holds the current phase; Resume
continues from it. Max + and Max − stop at the two opposite extrema of the
selected mode. The sign of a normal-mode eigenvector is arbitrary, so inspect
both directions when preparing a new optimization from an imaginary mode.

Adjust **Amplitude** to choose the displacement scale. A maximum means the
extremum of the displayed sinusoid at that scale, not an optimized structure or
a guaranteed path to a minimum. While frozen, **Save displaced XYZ…** writes
`r_source + amplitude × signed_phase × printed_vector`. It preserves atom order,
leaves the source calculation unchanged, and omits the original energy because
it does not describe the displaced geometry. The normal **Export XYZ** action
continues to export the document geometry. XYZ does not store charge or spin;
set those explicitly in the follow-up calculation. Arrow lengths are magnified
fivefold for visibility and are not the exported coordinate displacement.

IR provides sticks and Gaussian/Lorentzian broadening for supported output tables.
IR source intensity and Raman activity are distinct quantities. Raman spectrum
conversion and full vibrational-format parity are not implemented. Source values
and their documented format units remain authoritative.

[Scientific validation and fixtures](scientific-validation.md).

## Energies, thermochemistry and reaction profiles

Abstract links parsed ORCA energy records to their source sections and displays
available E/H/G and electronic-plus-thermal sums. Choose the source unit explicitly
for unitless XYZ energy comments. Stored electronic energies remain in Hartree;
display conversions are explicit. Missing corrections do not become zero.

Energy landscape produces absolute/relative profiles, optional distance/angle
axes and structures, with vector PDF/SVG, high-resolution PNG, CSV and a reproducible
script. Install the plotting runtime using `bash scripts/setup-plotting.sh`.
ORCA NEB-TS has a bounded summary parser and reaction-profile view with printed
reactant/TS/product values and barriers. This does not imply complete IRC/PES/NEB
support across programs or justify subtracting energies from unlike methods.

[Energy and editing workflow](energy-and-editing-2026-10-19.md),
[thermochemistry](thermochemistry-and-manipulation-2026-10-19.md),
[NEB profiles](neb-reaction-profiles-2026-10-19.md).

## Export figures, structures and animations

Use the camera control or **File → Export Image as PNG** to set the width and
height (up to 4096 pixels each) and print density (up to 1200 DPI). The default
uses the viewport aspect ratio, a 2400-pixel long edge, and 300 DPI.

**File → Export Animation as GIF** exports a trajectory, a vibrational mode, or
a 360° turn of the current geometry around its molecular X, Y, or Z axis.
Choose the pixel resolution (up to 2048 × 2048), frame rate, playback speed,
and optional labels. For a rotation, set frames per turn. For a trajectory,
use forward/backward playback to reverse at each end. GIF transparency
uses binary alpha. Coordinate copy controls offer XYZ or coordinate text.

For comparable GIFs, choose **Framing → Fixed scale** and reuse the same
**Frame width (Å)** and pixel resolution. A smaller width zooms in. Increase
the width if the molecule is cropped. ChemViewer remembers the framing mode,
resolution, and last successfully exported fixed width.

[Appearance, animation and export limits](paton-and-gif-2026-10-19.md).

## ChemRefine local calculations

Install the optional runtime with `bash scripts/setup-chemistry.sh`. ChemRefine's
editor creates or opens `input.yaml`, saves form/template drafts, checks installed
engines and launches a detached workflow. Review resources, methods and paths
before running. Use Check workflow, Create missing templates and Install required
backends where appropriate. ORCA and model weights require their own authorized
installation; ChemViewer does not bundle them.

Run and Resume share the readiness/save checks. The dashboard reports saved
step status, engine, result count and reported energy, with explicit unit controls.
Retained results without a valid successful cache are marked previous. Resume
uses existing cache; targeted recovery actions are distinct from a fresh run.
UMA Python settings select the environment used by relevant MLIP steps and preserve
explicit per-step overrides. Closing an editor does not kill detached calculations.

[Execution guide](chemrefine-execution-2026-10-20.md),
[dashboard](chemrefine-dashboard-2026-10-20.md),
[UMA environment](uma-environment-settings-2026-10-20.md).

## SSH files and remote workflows

File → Remote files & SLURM manages connection profiles. Authenticate interactively
in Terminal. Browse uses a persistent helper/cache; Refresh re-reads remote contents.
The explorer supports parent/home, folder expansion, double-click navigation and
Name/Extension ordering. Opened scientific files pass through the same native
parser. Source hashes protect downloaded content and changed-file edits.

Select an authenticated SSH destination in ChemRefine to open/create remote
workflows. Relative files and `dispatch: slurm` are checked before submission.
Save drafts explicitly; status refresh does not save them. Existing detached jobs
and shared SSH masters survive editor closure. Passwords are not stored in profiles.

The 0.11.2 investigation reproduced trivial-command/SFTP stalls outside the app;
authentication alone is not evidence that the remote service is usable. Actual
cluster chemistry completion is still a separate acceptance gate.

[Remote setup](remote-connections-2026-10-20.md),
[shared destination](remote-connections-2026-10-20.md).

## BOS-TMC catalyst screening

![Native BOS-TMC panel showing synthetic FeN6 screening, a selected molecule and histogram](images/native-bostmc.png)

The native screenshot uses two independently authored synthetic spin records,
not production BOS-TMC data or a calculated catalyst ranking.

Choose **BOS-TMC**, then a local CSV or SSH source, a structure/output root and
optionally an index cache. A local downloaded catalog can filter and preview its
embedded XYZ without SSH; enable remote structure/output lookup only when needed.
Indexing is streamed into a compact SQLite cache and leaves the CSV unchanged.
Keep that CSV available: large raw fields are read from source offsets on demand.

In **Add property → Coordination geometry → Coordinating atoms**, open the
periodic-table dropdown and select the donor elements you require. Click elements
to toggle them, then **Done** and **Apply filters**. Selecting N and O matches
records whose declared `coordinating_atoms` list contains **both** elements;
additional donors such as S are allowed. N never matches Na. This is element
presence, not a request for a particular count of each element. Missing or invalid
donor lists do not match; no donors are inferred from the formula or XYZ.

![Coordinating-atom periodic table with N and O selected](images/bos-tmc-coordinating-atoms.png)

Coordination-number dropdown options and table sorting use numeric order
(0, 1, 2, …, 10, 11), preserving the original CSV values. Re-index the CSV once
for 0.12.1's donor-element index; existing caches and the source CSV are retained.

Apply combines criteria with AND semantics. Scalar ranges support one-sided
bounds; categories come from the catalog. Array any/all/mean have distinct meanings.
Missing/nonfinite numeric values are excluded from range queries. Columns, numeric
sorting, paging and CSV export retain raw source properties and precision.

Select a row to inspect full properties, histogram, α/β orbital descriptors and
dipole components. Histograms cover the finite full catalog, not just the visible
page. Select an associated XYZ when multiple choices exist. Open in Viewer carries
valid CSV charge/spin; separate spin records remain separate documents. Psi4 output
is source inspection, not a claim of complete Psi4 result parsing. Filtering
selects records; it does not establish catalytic activity.

[Screening implementation and acceptance](../README.md#bos-tmc-catalyst-screening--0110),
[local catalog and graph validation](scientific-validation.md#local-bostmc-actual-catalog-validation--0111--build36-2026-10-22).

## Supported scope and troubleshooting

Use [the platform matrix](portable-viewer.md#platform-acceptance-and-remaining-work)
and [feature status](feature-parity.md) for limitations. Cube/MO/density surfaces,
full Raman/TDDFT/NMR and comprehensive chemistry-program compatibility remain
unimplemented. Every new scientific parser needs a redistributable fixture and
independent numerical oracle.

A blank or failed renderer should report its error; collect build/runtime evidence
rather than treating a launched window as a pass. On Mac, build and install using
`bash scripts/install-macos.sh`; quit and reopen to use the updated installation.
Reproducible testing and release requirements are in [the release guide](release-process.md).


## Delete selected atoms — 0.13.3

In the molecule view, select atoms and press Delete (Backspace on a Mac keyboard)
or forward Delete. Only selected atoms are removed; Undo restores them. Text
editors and open sheets retain normal typing behavior. No selection is a no-op.
Native --manipulation-smoke-test checks both key codes, multi-atom removal, Undo,
empty selection and focused text editing. Release evidence is recorded in the PR.


To rotate a ligand, choose Fragment and click its atom, then use **Rotate motif**
X/Y/Z ± with the degree field. Choose **Coordinating metal** under Pivot to
rotate around the metal; the Metal picker chooses the center for bridging ligands.
Group center, attachment and world origin remain available. Rotation moves only
the selected motif, retains bonds and supports Undo.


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

Right-drag freely rotates the molecular view through full revolutions. Hold Shift
while right-dragging to roll around the viewing axis. Rotation preserves atom
selection and coordinates; a stationary right-click still finishes placement
and clears selection.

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
unselected atoms remain unchanged. For direct left-button fragment dragging in
0.15.6 and later, see [Drag atoms, fragments, or connected molecules](#drag-atoms-fragments-or-connected-molecules).
Native --fragment-rotation-smoke-test uses an original substituted hexagon with
an independent 90-degree Cartesian oracle, fixed remainder, actual mouse events,
unchanged camera, topology preservation, Undo and free rigid-rotation checks.
Physical/native and downloaded release evidence is tracked in the release PR.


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

## Paste a structure

Open the **Coord** tab, click the **Paste coordinates here (⌘V)** text area,
and paste your coordinates. Click **Render** to display the molecule in a new
unsaved document tab. This also works before opening any file.

Use complete XYZ text (atom count, comment line, then atom rows) or plain
`Element X Y Z` rows in Å. Full XYZ may contain multiple frames. Existing
per-atom coordinate fields remain below the paste area. Invalid input displays
an inline error. Save Project or Export XYZ keeps the result.


Select the reaction hydrogens you want to follow, then turn **Hydrogens** off
with the **H** button or Display menu. Selected H atoms and their bonds remain
visible; the other hydrogens hide. Deselect an H to hide it too, or turn Hydrogens
back on to show all. This also applies to exported images and animations (0.13.14).

## Build a reaction mechanism

1. Open **ChemRefine → Reaction mechanism…** and choose **Choose from BOS-TMC…**.
   Search or filter the catalog, preview a structure, and click **Add previewed
   catalyst** for each candidate. Choose **Back to mechanism** when your list is
   ready. You can also import catalyst XYZ files.
2. Add **Substrate alternatives** to each stage. Import multiple XYZ files at
   once or capture structures from the 3D builder. Add reactants that participate
   together under **Fixed reagents**. Enter molecular charges for XYZ sources
   and the total charge and spin multiplicity of each stage. Alternatives in a
   single list share an electronic state.
3. Add an optional **Initial coordination core** if separate sources need a
   starting arrangement. Under **Product definition**, add a reduced core,
   complete product XYZ, or complete product SMILES. For a core, click
   **Build in 3D…**, build or edit the geometry in Image, then capture the whole
   structure or select just the motif atoms and capture those. Choose the
   one-based metal anchor in the returned core. The core uses XYZ coordinates
   in Å and ChemRefine perceives connectivity from the geometry.
4. **Add stage** to reuse an earlier optimized product. Select the entire
   single product, the unique metal complex, or a molecule matching a SMILES
   selector. A selector occurrence starts at zero.
5. **Create input.yaml…** writes a new folder containing the YAML, XYZ inputs
   and starter templates and opens it in the local ChemRefine editor. **Check
   workflow** plans the chemistry and checks engines before submission.
   **Mechanism report…** opens ChemRefine's report after execution.

Two catalyst alternatives and three substrate alternatives produce six
independent mechanisms. Each follows the declared stages. New stages use IDPP path guessing. Enter the method for path scoring and TS
refinement, and review the electronic states and templates for your system. A predicted transition state requires vibrational
and IRC verification.

### Configure each calculation

In a stage, switch from **Structures** to **Calculations**. Add and reorder
calculations separately for reactant preparation, product preparation, path
scoring and TS refinement. Reactants and products start with empty preparation
lists. Select a group, then choose **Add calculation** when you need one. Each
row shows **Engine**, **Operation** and a write-in **Method** or **Model**.
**Geometry optimization** is written as `opt_sp` in ChemRefine YAML. Expand
**Calculation details** for the template, failure policy and advanced options. ChemRefine defines the
available engines and their operations. Path scoring uses single points.
For ORCA, the method field becomes the keywords in the generated input.
For engines with a method or model option, the field sets that option.

Use **Input template** for custom input text and **Calculation settings**
for settings such as engine options, sample filters and per-step SLURM
headers. The settings panels at the workflow, mechanism, stage, reactant,
product and guesser levels expose their matching YAML mappings. **Insert
setting** lists the keys from the installed ChemRefine schema. Values you
enter override the generated settings. Nested mappings merge, while lists
replace the generated list. You can set advanced values such as connectivity,
match hints, dissociation, per-variant overrides and external guesser commands.
The **input.yaml** pane shows the combined configuration as you edit, including
unfinished stages. Drag the divider to resize it. In a narrow window it appears
below the form. **Copy YAML** copies the displayed text, including partial
drafts. **Create input.yaml…** checks the workflow and writes the referenced XYZ
files and engine templates alongside it. ORCA method keywords live in those
templates.

For cluster use, transfer the workflow folder and configure SLURM dispatch
and templates on a host with a compatible ChemRefine runtime.

Upgrade an existing local chemistry environment with `bash scripts/setup-chemistry.sh`.
Use `CHEMVIEWER_CHEMREFINE_MAPPING=1` for automatic SMILES atom mapping, or set
`CHEMVIEWER_CHEMREFINE_CHECKOUT` to install a specific local ChemRefine checkout.
