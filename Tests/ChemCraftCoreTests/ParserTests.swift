import XCTest
@testable import ChemCraftCore

final class ParserTests: XCTestCase {
    func testPastedCoordinatesPreserveCartesianValues() throws {
        let raw = "o\t0 0 0\r\nh 0.75 0.5 -0.25\r\n8 -1 2 3\r\n"
        let parsed = try PastedCoordinates.parse(raw)
        XCTAssertEqual(parsed.frames[0].atoms.map(\.element), ["O", "H", "O"])
        XCTAssertEqual(parsed.frames[0].atoms.map(\.position), [Vector3(0,0,0), Vector3(0.75,0.5,-0.25), Vector3(-1,2,3)])
        XCTAssertTrue(parsed.energyRecords.isEmpty)
        let trajectory = try PastedCoordinates.parse("1\nE=-1 Eh\nH 0 0 0\n1\n\nH 1 2 3\n")
        XCTAssertEqual(trajectory.frames.count, 2)
        XCTAssertEqual(trajectory.frames[0].energyHartree!, -1, accuracy: 1e-12)
        XCTAssertEqual(trajectory.frames[1].atoms[0].position, Vector3(1,2,3))
    }
    func testPastedCoordinatesRejectMalformedInput() {
        for text in ["", "C 0 0", "Qq 0 0 0", "H nan 0 0", "H inf 0 0", "H 0 0 0 extra", "2\ncomment\nH 0 0 0", "0\nempty\n", "999999999\ncomment\nH 0 0 0"] {
            do { _ = try PastedCoordinates.parse(text); XCTAssertTrue(false) }
            catch { /* Invalid paste must never create a partial document. */ }
        }
    }

    private func internalCoordinateFixture() throws -> (MoleculeFrame, [String: [[Double]]]) {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Tests/fixtures/integrated-building/synthetic-internal-coordinates.cvproject"))
        let project = try JSONDecoder().decode(BuildingProject.self, from: data)
        var frame = MoleculeFrame(id: 0, atoms: project.atoms)
        frame.explicitBonds = project.explicitBonds
        let object = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        return (frame, object["oracles"] as! [String: [[Double]]])
    }
    private func checkCartesianOracle(_ frame: MoleculeFrame, _ expected: [[Double]]) {
        XCTAssertEqual(frame.atoms.count, expected.count)
        for (i, atom) in frame.atoms.enumerated() {
            XCTAssertEqual(Double(atom.position.x), expected[i][0], accuracy: 2e-6)
            XCTAssertEqual(Double(atom.position.y), expected[i][1], accuracy: 2e-6)
            XCTAssertEqual(Double(atom.position.z), expected[i][2], accuracy: 2e-6)
        }
    }

    func testFragmentDraggingSwingsRigidlyAboutLargestBranch() throws {
        let (frame, oracle) = try internalCoordinateFixture()
        let group = try GeometryEditor.dragFragment(in: frame, seed: 2)
        XCTAssertEqual(group.atomIndices, [2, 3, 4])
        XCTAssertEqual(group.attachment?.fixed, 1)
        XCTAssertEqual(group.attachment?.moving, 2)
        let attachment = group.attachment!
        let moved = try GeometryEditor.swinging(in: frame, atomIndices: group.atomIndices, attachment: attachment,
                                                toward: Vector3(1, Float(sqrt(3.0)) - 2, 0))
        checkCartesianOracle(moved, oracle["angle60"]!)
        XCTAssertEqual(moved.bonds, frame.bonds)
        XCTAssertEqual(try GeometryEditor.swinging(in: frame, atomIndices: group.atomIndices, attachment: attachment, toward: Vector3(0, -2, 0)), frame)
        let opposite = try GeometryEditor.swinging(in: frame, atomIndices: group.atomIndices, attachment: attachment, toward: Vector3(0, -4, 0))
        XCTAssertEqual(opposite.atoms[2].position.y, -2, accuracy: 1e-5)
        XCTAssertEqual((opposite.atoms[4].position - opposite.atoms[2].position).length, sqrt(2), accuracy: 1e-5)
        var coincident = frame
        coincident.atoms[2].position = coincident.atoms[1].position
        XCTAssertTrue((try? GeometryEditor.swinging(in: coincident, atomIndices: group.atomIndices, attachment: attachment, toward: Vector3(1, 0, 0))) == nil)
    }

    func testFragmentDraggingHonorsRingCutsAndExplicitConnectivity() throws {
        var (frame, _) = try internalCoordinateFixture()
        let isolated = try GeometryEditor.dragFragment(in: frame, seed: 7)
        XCTAssertEqual(isolated.atomIndices, [7])
        XCTAssertTrue(isolated.attachment == nil)
        var tieFrame = frame
        tieFrame.explicitBonds!.removeAll { $0.first == 3 && $0.second == 4 }
        XCTAssertEqual(try GeometryEditor.dragFragment(in: tieFrame, seed: 1).attachment?.fixed, 0)
        frame.explicitBonds!.append(Bond(id: 6, first: 2, second: 4))
        XCTAssertEqual(try GeometryEditor.dragFragment(in: frame, seed: 2).atomIndices, [2, 3, 4])
        XCTAssertTrue((try? GeometryEditor.dragFragment(in: frame, seed: 3)) == nil)
        frame.explicitBonds!.removeAll { $0.first == 1 && $0.second == 2 }
        XCTAssertTrue((try? GeometryEditor.dragFragment(in: frame, seed: 2)) == nil)
        XCTAssertEqual(try GeometryEditor.connectedAtoms(in: frame, seed: 2), [2, 3, 4])
    }

    func testNumericDistanceMovesWholeBranchedFragments() throws {
        let (frame, oracle) = try internalCoordinateFixture()
        let moved = try GeometryEditor.settingDistance(in: frame, first: 1, second: 2, to: 3, movement: .secondFragment)
        checkCartesianOracle(moved, oracle["distance3"]!)
        XCTAssertEqual(moved.bonds, frame.bonds)
        let both = try GeometryEditor.settingDistance(in: frame, first: 1, second: 2, to: 3, movement: .bothFragments)
        checkCartesianOracle(both, oracle["distanceBoth3"]!)
        XCTAssertEqual(both.bonds, frame.bonds)
        // Disconnected groups can also be positioned without inventing a bond.
        let separated = try GeometryEditor.settingDistance(in: frame, first: 1, second: 7, to: 2, movement: .secondFragment)
        XCTAssertEqual(separated.atoms[0], frame.atoms[0])
        XCTAssertEqual(try GeometryEditor.distance(in: separated, firstAtomIndex: 1, secondAtomIndex: 7), 2, accuracy: 1e-5)
        XCTAssertEqual(separated.bonds, frame.bonds)
        XCTAssertTrue((try? GeometryEditor.settingDistance(in: frame, first: 1, second: 3, to: 2, movement: .secondFragment)) == nil)
    }

    func testNumericAnglesMoveRigidBranchesAgainstCartesianOracle() throws {
        let (frame, oracle) = try internalCoordinateFixture()
        let moved = try GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: 60, movement: .thirdFragment)
        checkCartesianOracle(moved, oracle["angle60"]!)
        let both = try GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: 60, movement: .bothFragments)
        checkCartesianOracle(both, oracle["angleBoth60"]!)
        XCTAssertEqual(moved.bonds, frame.bonds)
        XCTAssertEqual(both.bonds, frame.bonds)
        for angle: Float in [0, 180] {
            let straight = try GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: angle, movement: .thirdFragment)
            let bent = try GeometryEditor.settingAngle(in: straight, first: 0, vertex: 1, third: 2, toDegrees: 60, movement: .thirdFragment)
            XCTAssertEqual(try GeometryEditor.angleDegrees(in: bent, firstAtomIndex: 0, vertexAtomIndex: 1, thirdAtomIndex: 2), 60, accuracy: 1e-4)
            for i in [2,3,4] { for j in [2,3,4] {
                XCTAssertEqual((bent.atoms[i].position - bent.atoms[j].position).length, (frame.atoms[i].position - frame.atoms[j].position).length, accuracy: 1e-5)
            } }
        }
    }

    func testNumericEditsCarryAnAttachedRingWithoutDeformingIt() throws {
        var (frame, oracle) = try internalCoordinateFixture()
        frame.atoms[4].element = "C"
        frame.explicitBonds!.append(Bond(id: 6, first: 4, second: 2))
        // The ring is wholly on the moving side; the edited boundary is a bridge.
        let distance = try GeometryEditor.settingDistance(in: frame, first: 1, second: 2, to: 3, movement: .secondFragment)
        let angle = try GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: 60, movement: .thirdFragment)
        checkCartesianOracle(distance, oracle["distance3"]!)
        checkCartesianOracle(angle, oracle["angle60"]!)
        XCTAssertEqual(distance.bonds, frame.bonds); XCTAssertEqual(angle.bonds, frame.bonds)
    }

    func testWholeFragmentNumericEditsRefuseRingAndInvalidSelections() throws {
        var (frame, _) = try internalCoordinateFixture()
        frame.explicitBonds!.append(Bond(id: 6, first: 3, second: 0))
        let original = frame
        for movement in [GeometryEditor.DistanceMovement.secondFragment, .bothFragments] {
            XCTAssertTrue((try? GeometryEditor.settingDistance(in: frame, first: 1, second: 2, to: 3, movement: movement)) == nil)
        }
        for movement in [GeometryEditor.AngleMovement.thirdFragment, .bothFragments] {
            XCTAssertTrue((try? GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: 60, movement: movement)) == nil)
        }
        XCTAssertTrue((try? GeometryEditor.settingDistance(in: frame, first: 1, second: 1, to: 3, movement: .secondFragment)) == nil)
        XCTAssertTrue((try? GeometryEditor.settingDistance(in: frame, first: 1, second: 50, to: 3, movement: .secondFragment)) == nil)
        XCTAssertTrue((try? GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: .nan, movement: .thirdFragment)) == nil)
        XCTAssertEqual(frame, original)
    }

    func testNumericMetalLigandEditsMoveChelateAndStopAtEveryMetal() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Tests/fixtures/integrated-building/synthetic-ligand-motif.cvproject"))
        let project = try JSONDecoder().decode(BuildingProject.self, from: data)
        var frame = MoleculeFrame(id: 0, atoms: project.atoms); frame.explicitBonds = project.explicitBonds
        let moved = try GeometryEditor.settingDistance(in: frame, first: 0, second: 1, to: 3, movement: .secondFragment)
        let angled = try GeometryEditor.settingAngle(in: frame, first: 6, vertex: 0, third: 1, toDegrees: 90, movement: .thirdFragment)
        for i in frame.atoms.indices {
            let p = frame.atoms[i].position
            if (1...5).contains(i) {
                XCTAssertEqual(moved.atoms[i].position, p + Vector3(1,0,0))
                // Exact -90 degrees about Y, independent Cartesian oracle.
                XCTAssertEqual(angled.atoms[i].position.x, -p.z, accuracy: 1e-5)
                XCTAssertEqual(angled.atoms[i].position.y, p.y, accuracy: 1e-5)
                XCTAssertEqual(angled.atoms[i].position.z, p.x, accuracy: 1e-5)
            } else { XCTAssertEqual(moved.atoms[i], frame.atoms[i]); XCTAssertEqual(angled.atoms[i], frame.atoms[i]) }
        }
        XCTAssertEqual(moved.bonds, frame.bonds); XCTAssertEqual(angled.bonds, frame.bonds)
        // The two donor ends of one chelate cannot be moved as independent branches.
        XCTAssertTrue((try? GeometryEditor.settingAngle(in: frame, first: 4, vertex: 0, third: 1, toDegrees: 60, movement: .bothFragments)) == nil)
    }

    func testGenerateBondsKeepsManualBondsAndOrders() throws {
        var frame = MoleculeFrame(id: 0, atoms: [Atom(id: 0, element: "C", position: .zero), Atom(id: 1, element: "C", position: Vector3(1.4,0,0)), Atom(id: 2, element: "O", position: Vector3(0,5,0))])
        frame.explicitBonds = [Bond(id: 0, first: 0, second: 2, order: 2)]
        frame.energyHartree = -10
        let generated = try GeometryEditor.generatingBonds(in: frame)
        XCTAssertEqual(generated.bonds.count, 2)
        XCTAssertEqual(generated.bonds[0], frame.bonds[0])
        XCTAssertTrue(generated.bonds.contains { Set([$0.first,$0.second]) == Set([0,1]) })
        XCTAssertTrue(generated.energyHartree == nil)
        XCTAssertEqual(generated.atoms, frame.atoms)
        XCTAssertEqual(try GeometryEditor.generatingBonds(in: generated), generated)
        XCTAssertEqual(frame.energyHartree, -10)
    }

    func testDragRebondOnlyAddsNewContactsAndDoesNotRestoreDeletedClosePairs() throws {
        var original = MoleculeFrame(id: 0, atoms: [Atom(id: 0, element: "C", position: .zero), Atom(id: 1, element: "C", position: Vector3(4,0,0)), Atom(id: 2, element: "C", position: Vector3(0,1.4,0))])
        original.explicitBonds = [] // The already-close 0–2 pair was manually removed.
        var moved = original; moved.atoms[1].position = Vector3(1.4,0,0)
        let result = try GeometryEditor.generatingBonds(in: moved, newContactsSince: original)
        XCTAssertEqual(result.bonds.count, 1)
        XCTAssertEqual(Set([result.bonds[0].first,result.bonds[0].second]), Set([0,1]))
        XCTAssertEqual(try GeometryEditor.generatingBonds(in: moved, newContactsSince: original, movingAtomIndices: [1]), result)
        XCTAssertEqual(try GeometryEditor.generatingBonds(in: moved, newContactsSince: original, movingAtomIndices: [0,1]).bonds, [])
        XCTAssertEqual(try GeometryEditor.generatingBonds(in: moved, newContactsSince: original, movingAtomIndices: []).bonds, [])
        XCTAssertTrue((try? GeometryEditor.generatingBonds(in: moved, newContactsSince: original, movingAtomIndices: [-1])) == nil)
        let regenerated = try GeometryEditor.generatingBonds(in: result)
        XCTAssertEqual(regenerated.bonds.count, 2) // Explicit Generate intentionally redetects all close pairs.
        XCTAssertEqual(try GeometryEditor.generatingBonds(in: original, newContactsSince: original).bonds, [])
        var invalid = moved; invalid.atoms.removeLast()
        XCTAssertTrue((try? GeometryEditor.generatingBonds(in: invalid, newContactsSince: original)) == nil)
        invalid = moved; invalid.atoms[1].element = "O"
        XCTAssertTrue((try? GeometryEditor.generatingBonds(in: invalid, newContactsSince: original)) == nil)
        let empty = MoleculeFrame(id: 0, atoms: [])
        XCTAssertEqual(try GeometryEditor.generatingBonds(in: empty).bonds, [])
    }

    func testMetalCenteredMotifStopsAtOtherCenter() throws {
        // Independent synthetic two-center graph: two Li atoms, five CH3 groups each.
        var atoms = [Atom(id: 0, element: "Li", position: Vector3(-4,1,2)), Atom(id: 1, element: "Li", position: Vector3(6,1,2))]
        var bonds = [Bond(id: 0, first: 0, second: 1)]
        for center in 0...1 { for ligand in 0..<5 {
            let carbon = atoms.count
            atoms.append(Atom(id: carbon, element: "C", position: Vector3(Float(center)*20+Float(ligand)*3,5,0)))
            bonds.append(Bond(id: bonds.count, first: center, second: carbon))
            for offset in [Vector3(1,0,0),Vector3(0,1,0),Vector3(0,0,1)] {
                let h = atoms.count; atoms.append(Atom(id: h, element: "H", position: atoms[carbon].position + offset))
                bonds.append(Bond(id: bonds.count, first: carbon, second: h))
            }
        } }
        var frame = MoleculeFrame(id: 0, atoms: atoms); frame.explicitBonds = bonds
        XCTAssertEqual(try GeometryEditor.fragmentAtoms(in: frame, seed: 0), [0] + Array(2...21))
        XCTAssertEqual(try GeometryEditor.fragmentAtoms(in: frame, seed: 1), [1] + Array(22...41))
        XCTAssertEqual(try GeometryEditor.fragmentAtoms(in: frame, seed: 2), [2,3,4,5])
        XCTAssertEqual(try GeometryEditor.rotationMetalCenters(in: frame, atomIndices: [0] + Array(2...21)), [0])
        XCTAssertEqual(try GeometryEditor.rotationMetalCenters(in: frame, atomIndices: [2,3,4,5]), [0])
        XCTAssertTrue((try? GeometryEditor.fragmentAtoms(in: frame, seed: 42)) == nil)
        XCTAssertTrue((try? GeometryEditor.rotationMetalCenters(in: frame, atomIndices: [42])) == nil)
    }

    func testLargeLigandInferenceDoesNotStopAtDistantCandidateBudget() throws {
        // Synthetic 20×20×12 carbon lattice, not an equilibrium molecular geometry.
        // At 1.54 Å only the six axial neighbors meet the C–C cutoff; a far Cs
        // changes spatial cell size but must not change carbon connectivity.
        var atoms = [Atom(id: 0, element: "Cs", position: Vector3(-100, -100, -100))]
        for x in 0..<20 { for y in 0..<20 { for z in 0..<12 {
            atoms.append(Atom(id: atoms.count, element: "C", position: Vector3(Float(x)*1.54, Float(y)*1.54, Float(z)*1.54)))
        } } }
        var frame = MoleculeFrame(id: 0, atoms: atoms)
        frame.explicitBonds = BondBuilder.inferBonds(atoms: atoms)
        XCTAssertEqual(frame.bonds.count, 2*19*20*12 + 20*20*11)
        let ligand = try GeometryEditor.ligandAtoms(in: frame, seed: 1)
        XCTAssertEqual(ligand, Array(1...4800))
        let rotated = try GeometryEditor.rotating(in: frame, atomIndices: ligand, around: .zero, axis: Vector3(0,0,1), degrees: 90)
        XCTAssertEqual(rotated.atoms[0], atoms[0])
        for i in [1, 432, 2400, 4800] {
            XCTAssertEqual(rotated.atoms[i].position.x, -atoms[i].position.y, accuracy: 1e-4)
            XCTAssertEqual(rotated.atoms[i].position.y, atoms[i].position.x, accuracy: 1e-4)
            XCTAssertEqual(rotated.atoms[i].position.z, atoms[i].position.z)
        }
    }

    func testLigandSelectionStopsAtEveryMetalWithoutCuttingChelates() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Tests/fixtures/integrated-building/synthetic-ligand-motif.cvproject"))
        let project = try JSONDecoder().decode(BuildingProject.self, from: data)
        var frame = MoleculeFrame(id: 0, atoms: project.atoms)
        frame.explicitBonds = project.explicitBonds
        let original = frame
        XCTAssertEqual(try GeometryEditor.coordinatingMetals(in: frame, atomIndices: [1,2,3,4,5]), [0,8])
        XCTAssertEqual(try GeometryEditor.coordinatingMetals(in: frame, atomIndices: [6,7]), [0])
        XCTAssertEqual(try GeometryEditor.coordinatingMetals(in: frame, atomIndices: [9]), [8])
        XCTAssertEqual(try GeometryEditor.coordinatingMetals(in: frame, atomIndices: [10,11]), [])
        XCTAssertTrue((try? GeometryEditor.coordinatingMetals(in: frame, atomIndices: [12])) == nil)
        XCTAssertEqual(try GeometryEditor.connectedAtoms(in: frame, seed: 1), Array(0...9))
        XCTAssertEqual(try GeometryEditor.fragmentAtoms(in: frame, seed: 0), Array(0...7))
        XCTAssertEqual(try GeometryEditor.fragmentAtoms(in: frame, seed: 8), [1,2,3,4,5,8,9])
        for seed in 1...5 { XCTAssertEqual(try GeometryEditor.ligandAtoms(in: frame, seed: seed), [1, 2, 3, 4, 5]) }
        XCTAssertEqual(try GeometryEditor.ligandAtoms(in: frame, seed: 6), [6, 7])
        XCTAssertEqual(try GeometryEditor.ligandAtoms(in: frame, seed: 9), [9])
        XCTAssertEqual(try GeometryEditor.ligandAtoms(in: frame, seed: 10), [10, 11])
        XCTAssertEqual(try GeometryEditor.ligandAtoms(in: frame, seed: 0), [0])
        XCTAssertEqual(try GeometryEditor.ligandAtoms(in: frame, seed: 8), [8])
        XCTAssertTrue((try? GeometryEditor.ligandAtoms(in: frame, seed: 12)) == nil)
        XCTAssertEqual(frame, original)
        // Removing an internal ligand bond changes membership; metal bonds are never removed.
        frame = try GeometryEditor.togglingBond(in: frame, first: 2, second: 3)
        XCTAssertEqual(try GeometryEditor.ligandAtoms(in: frame, seed: 1), [1, 2])
        XCTAssertEqual(try GeometryEditor.ligandAtoms(in: frame, seed: 4), [3, 4, 5])
        for symbol in ["Li", "Be", "Na", "Mg", "Al", "K", "Ca", "Sc", "Fe", "Cu", "Zn", "Ga", "Rb", "Y", "Ru", "Cd", "In", "Sn", "Cs", "La", "Lu", "Pt", "Hg", "Bi", "Po", "Fr", "Ac", "U", "Lr", "Rf", "Cn", "Nh", "Lv", " fe ", "26"] { XCTAssertTrue(ElementTable.isMetal(symbol)) }
        for symbol in ["X", "H", "He", "B", "C", "N", "O", "F", "Ne", "Si", "P", "S", "Cl", "Ar", "Ge", "As", "Se", "Br", "Kr", "Sb", "Te", "I", "Xe", "At", "Rn", "Ts", "Og", "unknown"] { XCTAssertTrue(!ElementTable.isMetal(symbol)) }
    }

    func testEditedConnectivityAndProjectPersistence() throws {
        let atoms = [Atom(id: 0, element: "C", position: .zero), Atom(id: 1, element: "C", position: Vector3(1.4, 0, 0)), Atom(id: 2, element: "H", position: Vector3(2.4, 0, 0))]
        var frame = MoleculeFrame(id: 0, atoms: atoms)
        XCTAssertEqual(try GeometryEditor.fragment(in: frame, fixed: 0, moving: 1), [1, 2])
        frame = try GeometryEditor.togglingBond(in: frame, first: 1, second: 0)
        XCTAssertEqual(frame.bonds.count, 1)
        XCTAssertTrue((try? GeometryEditor.togglingBond(in: frame, first: 0, second: 0)) == nil)
        XCTAssertTrue((try? GeometryEditor.togglingBond(in: frame, first: 0, second: 3)) == nil)
        let restored = try GeometryEditor.togglingBond(in: frame, first: 0, second: 1)
        XCTAssertEqual(restored.bonds.count, 2)
        XCTAssertEqual(try GeometryEditor.connectedAtoms(in: frame, seed: 0), [0])
        frame = try GeometryEditor.translating(in: frame, atomIndices: [1, 2], by: Vector3(10, 0, 0))
        XCTAssertEqual(frame.bonds.count, 1)
        var project = try BuildingProject(atoms: frame.atoms)
        project.explicitBonds = frame.bonds
        let decoded = try JSONDecoder().decode(BuildingProject.self, from: JSONEncoder().encode(project))
        XCTAssertEqual(decoded.explicitBonds, frame.bonds)
        project.explicitBonds = []
        XCTAssertEqual(try JSONDecoder().decode(BuildingProject.self, from: JSONEncoder().encode(project)).explicitBonds, [])
        let invalid = "{\"atoms\":[],\"explicitBonds\":[[0,1]]}".data(using: .utf8)!
        XCTAssertTrue((try? JSONDecoder().decode(BuildingProject.self, from: invalid)) == nil)
        let legacy = try BuildingProject(atoms: atoms)
        XCTAssertEqual(try JSONDecoder().decode(BuildingProject.self, from: JSONEncoder().encode(legacy)).explicitBonds, nil)
    }

    func testVibrationPlaybackFreezeResumeAndSpeedContinuity() {
        var clock = VibrationPlayback(time: 10, speed: 0.5)
        XCTAssertEqual(clock.factor(at: 10.5), 1, accuracy: 1e-6)
        clock.setPlaying(false, at: 10.25)
        let held = Float(sqrt(0.5))
        XCTAssertEqual(clock.factor(at: 99), held, accuracy: 1e-6)
        clock.setSpeed(1, at: 99)
        XCTAssertEqual(clock.factor(at: 200), held, accuracy: 1e-6)
        clock.setPlaying(true, at: 200)
        XCTAssertEqual(clock.factor(at: 200), held, accuracy: 1e-6)
        XCTAssertEqual(clock.factor(at: 200.125), 1, accuracy: 1e-6)
        clock.setSpeed(0.5, at: 200.125)
        XCTAssertEqual(clock.factor(at: 200.625), 0, accuracy: 1e-6)
        clock.reset(at: 201)
        XCTAssertEqual(clock.factor(at: 201), 0)
        clock.freezeAtMaximum(negative: false, at: 300)
        XCTAssertTrue(!clock.isPlaying)
        XCTAssertEqual(clock.factor(at: 900), 1)
        clock.freezeAtMaximum(negative: true, at: 900)
        XCTAssertEqual(clock.factor(at: 1000), -1)
        clock.setPlaying(true, at: 1000)
        XCTAssertEqual(clock.factor(at: 1000), -1)
        clock.reset(at: 1001)
        XCTAssertEqual(clock.factor(at: 1001), 0)
    }

    func testDisplacedModeIndependentCartesianAndXYZOracles() throws {
        let original = MoleculeFrame(id: 7, atoms: [
            Atom(id: 11, element: "O", position: Vector3(1, 2, 3)),
            Atom(id: 12, element: "H", position: Vector3(-1, 0, 2))],
            comment: "energy_hartree=-75.0 | original", energyHartree: -75)
        let mode = VibrationalMode(index: 8, frequencyCM1: -250,
            infraredIntensity: 4.2, ramanActivity: 7.3,
            displacements: [Vector3(0.2, -0.4, 0.6), Vector3(-0.8, 0, 0.2)])
        let positive = try NormalModeGeometry.displaced(original, mode: mode, amplitude: 0.5, phase: 1)
        let negative = try NormalModeGeometry.displaced(original, mode: mode, amplitude: 0.5, phase: -1)
        for (actual, expected) in zip(positive.atoms.map(\.position), [Vector3(1.1, 1.8, 3.3), Vector3(-1.4, 0, 2.1)]) {
            XCTAssertEqual(actual.x, expected.x, accuracy: 1e-6)
            XCTAssertEqual(actual.y, expected.y, accuracy: 1e-6)
            XCTAssertEqual(actual.z, expected.z, accuracy: 1e-6)
        }
        XCTAssertEqual(negative.atoms[0].position.x, 0.9, accuracy: 1e-6)
        XCTAssertEqual(negative.atoms[0].position.y, 2.2, accuracy: 1e-6)
        XCTAssertEqual(negative.atoms[0].position.z, 2.7, accuracy: 1e-6)
        XCTAssertEqual(positive.atoms.map(\.id), [11, 12])
        XCTAssertEqual(positive.atoms.map(\.element), ["O", "H"])
        XCTAssertTrue(positive.energyHartree == nil)
        XCTAssertTrue(!positive.comment.contains("energy_hartree="))
        XCTAssertTrue(positive.comment.contains("frequency_cm-1=-250"))
        let parsed = try XYZParser.parse(text: XYZWriter.string(frame: positive))
        XCTAssertEqual(parsed.frames[0].atoms.map(\.position), positive.atoms.map(\.position))
        XCTAssertTrue(parsed.frames[0].energyHartree == nil)
        XCTAssertEqual(original.atoms[0].position, Vector3(1, 2, 3))
        XCTAssertEqual(original.energyHartree, -75)
        XCTAssertEqual(mode.frequencyCM1, -250)
        XCTAssertEqual(mode.infraredIntensity, 4.2)
        XCTAssertEqual(mode.ramanActivity, 7.3)
        let equilibrium = try NormalModeGeometry.displaced(original, mode: mode, amplitude: 1, phase: 0)
        XCTAssertEqual(equilibrium.atoms, original.atoms)
    }

    func testDisplacedModeRejectsIncompleteOrNonfiniteGeometry() {
        let atom = Atom(id: 0, element: "H", position: .zero)
        let frame = MoleculeFrame(id: 0, atoms: [atom])
        let mode = VibrationalMode(index: 1, frequencyCM1: -1, displacements: [Vector3(1, 0, 0)])
        var cases: [(MoleculeFrame, VibrationalMode, Float, Float)] = [
            (MoleculeFrame(id: 0, atoms: []), mode, 1, 1),
            (frame, VibrationalMode(index: 1, frequencyCM1: -1), 1, 1),
            (frame, mode, -1, 1), (frame, mode, .nan, 1), (frame, mode, 1, .infinity), (frame, mode, 1, 1.1)]
        var invalid = mode; invalid.displacements[0].x = .nan
        cases.append((frame, invalid, 1, 1))
        var invalidFrame = frame; invalidFrame.atoms[0].position.z = .infinity
        cases.append((invalidFrame, mode, 1, 1))
        invalid = mode; invalid.displacements[0].x = .greatestFiniteMagnitude
        cases.append((frame, invalid, 2, 1))
        for (f, m, a, p) in cases {
            var rejected = false
            do { _ = try NormalModeGeometry.displaced(f, mode: m, amplitude: a, phase: p) } catch { rejected = true }
            XCTAssertTrue(rejected)
        }
    }


    func testPortableVectorMathHasIndependentCartesianOracles() {
        let x = SIMD3<Double>(1, 0, 0), y = SIMD3<Double>(0, 1, 0)
        XCTAssertEqual(VectorMath.cross(x, y), SIMD3<Double>(0, 0, 1))
        XCTAssertEqual(VectorMath.cross(y, x), SIMD3<Double>(0, 0, -1))
        XCTAssertEqual(VectorMath.dot(SIMD3<Double>(2, -3, 4), SIMD3<Double>(-1, 5, 2)), -9)
        XCTAssertEqual(VectorMath.length(SIMD3<Double>(2, 3, 6)), 7, accuracy: 1e-14)
        XCTAssertEqual(VectorMath.distance(SIMD3<Double>(2, 3, 6), SIMD3<Double>(2, 3, -1)), 7, accuracy: 1e-14)
        XCTAssertEqual(VectorMath.normalize(SIMD3<Double>(0, -5, 0)), SIMD3<Double>(0, -1, 0))
    }

    func testPortableSerializationPreservesMissingDataAndSource() throws {
        let source = "2\n</script><script>alert('source')</script> μ\nH 0 0 0\nH 0 0 0.74\n"
        let parsed = try XYZParser.parse(text: source, title: "Hydrogen")
        let portable = PortableDocument(document: parsed, source: source)
        let object = try JSONSerialization.jsonObject(with: portable.json()) as! [String: Any]
        XCTAssertEqual(object["coordinateUnit"] as? String, "angstrom")
        XCTAssertEqual(object["energyUnit"] as? String, "hartree")
        XCTAssertEqual(object["source"] as? String, source)
        XCTAssertTrue(object["charge"] == nil)
        let frames = object["frames"] as! [[String: Any]]
        XCTAssertTrue(frames[0]["energyHartree"] == nil)
        XCTAssertEqual(frames[0]["bonds"] as? [[Int]], [[0, 1]])
        let html = try portable.html(template: "<script>__CHEMVIEWER_DATA__</script>")
        XCTAssertTrue(!html.contains("alert"))
        let encoded = html.replacingOccurrences(of: "<script>", with: "").replacingOccurrences(of: "</script>", with: "")
        XCTAssertEqual(Data(base64Encoded: encoded), try portable.json())
    }

    func testPortableModeKeepsNegativeFrequencyAndSeparateActivities() throws {
        let atom = Atom(id: 0, element: "H", position: .zero)
        let document = ParsedDocument(title: "Synthetic", sourceFormat: "test",
            frames: [MoleculeFrame(id: 0, atoms: [atom], energyHartree: -1.123456789012345)],
            vibrationalModes: [VibrationalMode(index: 7, frequencyCM1: -250.25,
                infraredIntensity: 2.5, ramanActivity: 8.75, displacements: [Vector3(0.1, -0.2, 0.3)])],
            vibrationalFrameIndex: 0, charge: -1, multiplicity: 2)
        let portable = PortableDocument(document: document, source: "synthetic")
        XCTAssertEqual(portable.modes[0].frequencyCM1, -250.25)
        XCTAssertEqual(portable.modes[0].infraredIntensity, 2.5)
        XCTAssertEqual(portable.modes[0].ramanActivity, 8.75)
        XCTAssertEqual(portable.frames[0].energyHartree, -1.123456789012345)
        XCTAssertEqual(portable.vibrationalFrameIndex, 0)
        XCTAssertEqual(portable.charge, -1)
        XCTAssertEqual(portable.multiplicity, 2)
    }
    func testORCAInputCartesianGeometryAndSpin() throws {
        let document = try ParserRegistry.parse(text: "! PBE def2-SVP\n* xyz -1 2\nFe 0 0 0\nH 0 0 1.5\n*\n", fileName: "metal.inp")
        XCTAssertEqual(document.sourceFormat, "ORCA input")
        XCTAssertEqual(document.charge, -1); XCTAssertEqual(document.multiplicity, 2)
        XCTAssertEqual(document.frames[0].atoms.map(\.element), ["Fe", "H"])
        XCTAssertEqual(document.frames[0].atoms.map(\.id), [0, 1])
        XCTAssertEqual(document.frames[0].atoms[1].position.z, 1.5, accuracy: 1e-6)
        XCTAssertTrue(document.energyRecords.isEmpty && document.frames[0].energyHartree == nil)
    }
    func testORCAInputBohrAndFortranNumbers() throws {
        for text in ["! Bohrs\n* xyz 0 1\nH 0 0 0\nH 0 0 2.0D0\n*\n", "%coords\n Units Bohrs\nend\n* xyz 0 1\nH 0 0 0\nH 0 0 2\n*\n"] {
            let document = try ParserRegistry.parse(text: text, fileName: "bohr.inp")
            XCTAssertEqual(document.frames[0].atoms[1].position.z, 1.058354421806, accuracy: 1e-6)
        }
    }
    func testORCAInputQuotedXYZCompanion() throws {
        let text = "! HF\n* xyzfile 1 2 \"geometry with spaces.xyz\" # source coordinates\n"
        XCTAssertEqual(ORCAInputParser.externalXYZReferences(in: text), ["geometry with spaces.xyz"])
        let document = try ORCAInputParser.parse(text: text, title: "external.inp", resolveXYZ: { name in
            XCTAssertEqual(name, "geometry with spaces.xyz")
            return "2\nE=-1.2345\nH 0 0 0\nH 0 0 0.74\n"
        })
        XCTAssertEqual(document.charge, 1); XCTAssertEqual(document.frames.count, 1)
        XCTAssertTrue(document.energyRecords.isEmpty && document.frames[0].energyHartree == nil)
        XCTAssertEqual(document.frames[0].atoms[1].position.z, 0.74, accuracy: 1e-6)
    }
    func testORCAInputTemplateAndUnsupportedInternalSource() throws {
        for text in ["! XTB2 Opt\n", "! HF\n* int 0 1\nH 0 0 0 0 0 0\nH 1 0 0 .74 0 0\n*\n"] {
            let document = try ParserRegistry.parse(text: text, fileName: "template.inp")
            XCTAssertEqual(document.sourceFormat, "ORCA input")
            XCTAssertTrue(document.frames.isEmpty && !document.warnings.isEmpty)
        }
    }
    func testORCAInputRejectsMalformedAndAmbiguousUnits() throws {
        for text in ["* xyz 0 0\nH 0 0 0\n*\n", "* xyz 0 1\nH nan 0 0\n*\n", "* xyz 0 1\nH 0 0 0\n", "! Bohrs\n* xyzfile 0 1 a.xyz\n"] {
            var refused = false
            do { _ = try ORCAInputParser.parse(text: text, title: "invalid.inp", resolveXYZ: { _ in "1\nfixture\nH 0 0 0\n" }) }
            catch { refused = true }
            XCTAssertTrue(refused)
        }
    }
    func testORCAInputRelativeFileResolution() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("ChemViewer-input-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("job.inp")
        try "! HF\n* xyzfile 0 1 \"input geometry.xyz\"\n".write(to: url, atomically: true, encoding: .utf8)
        try "2\nindependent H2 fixture\nH 0 0 0\nH 0 0 .74\n".write(to: folder.appendingPathComponent("input geometry.xyz"), atomically: true, encoding: .utf8)
        let document = try ParserRegistry.parse(url: url)
        XCTAssertEqual(document.frames[0].atoms.count, 2)
        XCTAssertEqual(document.frames[0].atoms[1].position.z, 0.74, accuracy: 1e-6)
    }
    func testORCAInputMappedRemoteCompanion() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("ChemViewer-cached-" + UUID().uuidString + ".xyz")
        defer { try? FileManager.default.removeItem(at: file) }
        try "1\nindependent Pt fixture\nPt 1 2 3\n".write(to: file, atomically: true, encoding: .utf8)
        let doc = try ParserRegistry.parse(text: "* xyzfile 0 1 ../../cluster-geometry.xyz\n", fileName: "remote.inp", externalXYZFiles: ["../../cluster-geometry.xyz":file])
        XCTAssertEqual(doc.frames[0].atoms[0].element, "Pt")
        XCTAssertEqual(doc.frames[0].atoms[0].position, Vector3(1,2,3))
    }
    func testORCAInputMultipleGeometriesHaveNoEnergies() throws {
        let doc = try ParserRegistry.parse(text: "* xyz 0 1\nH 0 0 0\nH 0 0 .74\n*\n$new_job\n* xyz 0 1\nH 0 0 0\nH 0 0 .80\n*\n", fileName: "compound.inp")
        XCTAssertEqual(doc.frames.count, 2)
        XCTAssertEqual(doc.frames[1].atoms[1].position.z, 0.8, accuracy: 1e-6)
        XCTAssertTrue(doc.energyRecords.isEmpty && doc.frames.allSatisfy { $0.energyHartree == nil })
    }

    func testMultiFrameXYZ() throws {
        let text = """
        2
        frame one
        H 0 0 0
        H 0 0 0.74
        2
        frame two
        1 0 0 0
        1 0 0 0.75
        """
        let document = try XYZParser.parse(text: text)
        XCTAssertEqual(document.frames.count, 2)
        XCTAssertEqual(document.frames[1].atoms[0].element, "H")
        XCTAssertEqual(document.frames[1].atoms[1].position.z, 0.75, accuracy: 1e-6)
    }

    func testXYZExportRoundTripIsDeterministic() throws {
        let frame = MoleculeFrame(id: 3, atoms: [
            Atom(id: 0, element: "O", position: Vector3(0, -0.0, 0)),
            Atom(id: 1, element: "H", position: Vector3(0.9572, 0, 0)),
            Atom(id: 2, element: "H", position: Vector3(-0.2399872, 0.9266272, 0))
        ], comment: "edited\ngeometry")

        let first = XYZWriter.string(frame: frame)
        let second = XYZWriter.string(frame: frame)
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.split(separator: "\n", omittingEmptySubsequences: false)[1], "edited geometry")

        let parsed = try XYZParser.parse(text: first)
        XCTAssertEqual(parsed.frames.count, 1)
        XCTAssertEqual(parsed.frames[0].atoms.map(\.element), ["O", "H", "H"])
        for index in frame.atoms.indices {
            XCTAssertEqual(parsed.frames[0].atoms[index].position.x, frame.atoms[index].position.x, accuracy: 1e-7)
            XCTAssertEqual(parsed.frames[0].atoms[index].position.y, frame.atoms[index].position.y, accuracy: 1e-7)
            XCTAssertEqual(parsed.frames[0].atoms[index].position.z, frame.atoms[index].position.z, accuracy: 1e-7)
        }
    }

    func testORCAFrequencyAndDisplacements() throws {
        let text = """
        CARTESIAN COORDINATES (ANGSTROEM)
        ---------------------------------
        O 0.0 0.0 0.0
        H 0.0 0.7 0.5
        H 0.0 -0.7 0.5

        FINAL SINGLE POINT ENERGY -76.123456
        VIBRATIONAL FREQUENCIES
        -----------------------
        0: 0.00 cm**-1
        6: 1606.12 cm**-1
        7: -42.50 cm**-1
        NORMAL MODES
        ------------
             0       6       7
        0 0.000 0.000 0.010
        1 0.000 0.010 0.000
        2 0.000 0.020 0.000
        3 0.000 0.000 0.000
        4 0.000 -0.300 0.000
        5 0.000 0.400 0.000
        6 0.000 0.000 0.000
        7 0.000 0.300 0.000
        8 0.000 0.400 0.000
        IR SPECTRUM
        -----------
        6: 1606.12 45.965085 ( 0.0 0.0 1.0)
        7: -42.50 2.5 ( 0.0 0.0 1.0)
        THERMOCHEMISTRY AT 298.15K
        """
        let document = try ORCAParser.parse(text: text)
        XCTAssertEqual(document.frames.count, 1)
        XCTAssertEqual(document.frames[0].energyHartree!, -76.123456, accuracy: 1e-9)
        XCTAssertEqual(document.vibrationalModes.count, 3)
        XCTAssertEqual(document.vibrationalModes[1].displacements.count, 3)
        XCTAssertEqual(document.vibrationalModes[1].infraredIntensity!, 45.965085, accuracy: 1e-9)
        XCTAssertTrue(document.vibrationalModes[2].isImaginary)
    }

    func testBondInference() {
        let atoms = [
            Atom(id: 0, element: "O", position: Vector3(0, 0, 0)),
            Atom(id: 1, element: "H", position: Vector3(0, 0, 0.96)),
            Atom(id: 2, element: "H", position: Vector3(5, 5, 5))
        ]
        let bonds = BondBuilder.inferBonds(atoms: atoms)
        XCTAssertEqual(bonds.count, 1)
        XCTAssertEqual(bonds[0].first, 0)
        XCTAssertEqual(bonds[0].second, 1)
    }

    func testBroadeningUsesHalfWidthAtHalfMaximum() {
        for shape in SpectralLineShape.allCases {
            let points = SpectrumBroadening.sample(
                lines: [SpectralLine(position: 1000, intensity: 8)],
                from: 1000,
                to: 1010,
                pointCount: 2,
                halfWidthAtHalfMaximum: 10,
                shape: shape
            )
            XCTAssertEqual(points[0].y, 8, accuracy: 1e-12)
            XCTAssertEqual(points[1].y, 4, accuracy: 1e-12)
        }
    }

    func testORCAUsesLastFrequencyJobAndAssociatesEnergiesByPosition() throws {
        let text = """
        CARTESIAN COORDINATES (ANGSTROEM)
        ---------------------------------
        H 0 0 0

        FINAL SINGLE POINT ENERGY -1.0
        VIBRATIONAL FREQUENCIES
        0: 100.0 cm**-1
        NORMAL MODES
             0
        0 0.1
        1 0.0
        2 0.0
        IR SPECTRUM
        0: 100.0 1.0
        THERMOCHEMISTRY
        CARTESIAN COORDINATES (ANGSTROEM)
        ---------------------------------
        H 0 0 1

        FINAL SINGLE POINT ENERGY -2.0
        VIBRATIONAL FREQUENCIES
        0: -25.0 cm**-1
        NORMAL MODES
             0
        0 0.0
        1 0.0
        2 0.2
        IR SPECTRUM
        0: -25.0 3.0
        THERMOCHEMISTRY
        """
        let document = try ORCAParser.parse(text: text)
        XCTAssertEqual(document.frames.count, 2)
        XCTAssertEqual(document.frames[0].energyHartree!, -1.0, accuracy: 1e-12)
        XCTAssertEqual(document.frames[1].energyHartree!, -2.0, accuracy: 1e-12)
        XCTAssertEqual(document.vibrationalModes.count, 1)
        XCTAssertEqual(document.vibrationalModes[0].frequencyCM1, -25.0, accuracy: 1e-12)
        XCTAssertEqual(document.vibrationalModes[0].infraredIntensity!, 3.0, accuracy: 1e-12)
        XCTAssertEqual(document.vibrationalModes[0].displacements[0].z, 0.2, accuracy: 1e-6)
    }

    func testGeometryEditingIsRigidAndReversibleByValue() throws {
        let frame = MoleculeFrame(id: 0, atoms: [
            Atom(id: 0, element: "C", position: Vector3(0, 0, 0)),
            Atom(id: 1, element: "H", position: Vector3(1, 0, 0)),
            Atom(id: 2, element: "H", position: Vector3(0, 1, 0))
        ])
        let stretched = try GeometryEditor.settingBondLength(
            in: frame, fixedAtomIndex: 0, movingAtomIndex: 1, to: 1.5
        )
        XCTAssertEqual(
            try GeometryEditor.distance(in: stretched, firstAtomIndex: 0, secondAtomIndex: 1),
            1.5,
            accuracy: 1e-6
        )
        XCTAssertEqual(stretched.atoms[2].position, frame.atoms[2].position)

        let translated = try GeometryEditor.translating(
            in: stretched, atomIndices: [1, 2], by: Vector3(0.2, -0.3, 0.4)
        )
        XCTAssertEqual(translated.atoms[0].position, frame.atoms[0].position)
        XCTAssertEqual(translated.atoms[1].position.x, 1.7, accuracy: 1e-6)
        XCTAssertEqual(translated.atoms[2].position.z, 0.4, accuracy: 1e-6)
    }

    func testWindowsReferenceDistanceAngleAndDihedralConventions() throws {
        let water = MoleculeFrame(id: 0, atoms: [
            Atom(id: 0, element: "O", position: Vector3(0, 0, 0)),
            Atom(id: 1, element: "H", position: Vector3(0.9572, 0, 0)),
            Atom(id: 2, element: "H", position: Vector3(-0.239987208, 0.926627207, 0))
        ])
        XCTAssertEqual(
            try GeometryEditor.distance(in: water, firstAtomIndex: 2, secondAtomIndex: 0),
            0.9572,
            accuracy: 1e-5
        )
        XCTAssertEqual(
            try GeometryEditor.angleDegrees(
                in: water, firstAtomIndex: 2, vertexAtomIndex: 0, thirdAtomIndex: 1
            ),
            104.520,
            accuracy: 1e-3
        )

        let chain = MoleculeFrame(id: 0, atoms: [
            Atom(id: 0, element: "C", position: Vector3(0, 0, 0)),
            Atom(id: 1, element: "C", position: Vector3(1.54, 0, 0)),
            Atom(id: 2, element: "C", position: Vector3(2.31, 1.3336791218, 0)),
            Atom(id: 3, element: "C", position: Vector3(3.08, 1.3336791218, 1.3336791218))
        ])
        XCTAssertEqual(
            try GeometryEditor.dihedralDegrees(
                in: chain,
                firstAtomIndex: 0,
                secondAtomIndex: 1,
                thirdAtomIndex: 2,
                fourthAtomIndex: 3
            ),
            116.565,
            accuracy: 1e-3
        )
    }
    func testWindowsAndClassicMacLineEndingsPreserveCompleteGeometriesAndVectors() throws {
        let xyz = "2\nhydrogen\nH 0 0 0\nH 0 0 0.74\n"
        let orca = """
        CARTESIAN COORDINATES (ANGSTROEM)
        ---------------------------------
        O 0 0 0
        H 0.9572 0 0
        H -0.239987208 0.926627207 0

        FINAL SINGLE POINT ENERGY -76.123456
        VIBRATIONAL FREQUENCIES
        6: -42.50 cm**-1
        NORMAL MODES
              6
        0 0.000
        1 0.010
        2 0.020
        3 0.000
        4 -0.300
        5 0.400
        6 0.000
        7 0.300
        8 0.400
        IR SPECTRUM
        6: -42.50 2.5
        THERMOCHEMISTRY
        """
        for newline in ["\n", "\r\n", "\r"] {
            let structure = try XYZParser.parse(text: xyz.replacingOccurrences(of: "\n", with: newline))
            XCTAssertEqual(structure.frames[0].atoms.count, 2)
            XCTAssertEqual(structure.frames[0].atoms[1].position.z, 0.74, accuracy: 1e-6)
            let output = try ORCAParser.parse(text: orca.replacingOccurrences(of: "\n", with: newline))
            XCTAssertEqual(output.frames[0].atoms.count, 3)
            XCTAssertEqual(output.vibrationalModes[0].displacements.count, 3)
            XCTAssertEqual(output.vibrationalModes[0].displacements[2].z, 0.4, accuracy: 1e-6)
            XCTAssertEqual(output.vibrationalModes[0].frequencyCM1, -42.5, accuracy: 1e-9)
        }
    }

    func testFrequencyGeometryIsNotALaterJobAndIncompleteVectorsAreNotInvented() throws {
        let prefix = """
        CARTESIAN COORDINATES (ANGSTROEM)
        ---------------------------------
        H 0 0 0

        VIBRATIONAL FREQUENCIES
        0: -25.0 cm**-1
        NORMAL MODES
             0
        0 0.1
        1 0.2
        2 0.3
        IR SPECTRUM
        0: -25.0 2.0
        """
        let later = """

        CARTESIAN COORDINATES (ANGSTROEM)
        ---------------------------------
        O 0 0 0
        H 0 0 1

        """
        let parsed = try ORCAParser.parse(text: prefix + "\n" + later)
        XCTAssertEqual(parsed.vibrationalFrameIndex, 0)
        XCTAssertEqual(parsed.frames.last!.atoms.count, 2)
        XCTAssertEqual(parsed.vibrationalModes[0].displacements.count, 1)
        XCTAssertEqual(parsed.vibrationalModes[0].displacements[0].z, 0.3, accuracy: 1e-6)
        let incomplete = try ORCAParser.parse(text: prefix.replacingOccurrences(of: "2 0.3", with: ""))
        XCTAssertTrue(incomplete.vibrationalModes[0].displacements.isEmpty)
        XCTAssertTrue(!incomplete.warnings.isEmpty)
    }

    func testMissingFinalModeMatrixDoesNotBorrowPreviousJobAndRejectsNaN() throws {
        let text = """
        CARTESIAN COORDINATES (ANGSTROEM)
        ----
        H 0 0 0

        VIBRATIONAL FREQUENCIES
        0: 100.0 cm**-1
        NORMAL MODES
             0
        0 0.1
        1 0.2
        2 0.3
        IR SPECTRUM
        0: 100.0 4.0
        CARTESIAN COORDINATES (ANGSTROEM)
        ----
        H 0 0 1

        VIBRATIONAL FREQUENCIES
        0: -99.0 cm**-1
        """
        let output = try ORCAParser.parse(text: text)
        XCTAssertEqual(output.vibrationalFrameIndex, 1)
        XCTAssertEqual(output.vibrationalModes[0].frequencyCM1, -99.0, accuracy: 1e-9)
        XCTAssertTrue(output.vibrationalModes[0].displacements.isEmpty)
        XCTAssertTrue(output.vibrationalModes[0].infraredIntensity == nil)
        var rejectedXYZ = false
        do { _ = try XYZParser.parse(text: "1\nbad\nH nan 0 0\n") } catch { rejectedXYZ = true }
        XCTAssertTrue(rejectedXYZ)
        var rejectedORCA = false
        do { _ = try ORCAParser.parse(text: "CARTESIAN COORDINATES (ANGSTROEM)\n----\nH nan 0 0\n") } catch { rejectedORCA = true }
        XCTAssertTrue(rejectedORCA)
    }

    func testXYZEnergyUnitsAndProvenance() throws {
        let comments = ["Energy=-76.125 Eh", "E=-2.7211386245981e1 eV", "energy_hartree=-1.5D+00", "-2.0", "temperature 298.15", "Energy=-1 banana"]
        let text = comments.map { "1\n\($0)\nH 0 0 0\n" }.joined()
        let doc = try XYZParser.parse(text: text)
        XCTAssertEqual(doc.energyRecords.count, 4)
        XCTAssertEqual(doc.frames[0].energyHartree!, -76.125, accuracy: 1e-10)
        XCTAssertEqual(doc.frames[1].energyHartree!, -1, accuracy: 1e-12)
        XCTAssertEqual(doc.frames[2].energyHartree!, -1.5, accuracy: 1e-12)
        XCTAssertTrue(doc.frames[3].energyHartree == nil)
        XCTAssertEqual(doc.energyRecords[3].hartree(assuming: .hartree)!, -2, accuracy: 1e-12)
        XCTAssertEqual(doc.energyRecords[0].sourceLine, 2)
        XCTAssertEqual(doc.energyRecords[1].sourceLine, 5)
        XCTAssertEqual(EnergyUnit.kilojoulePerMole.perHartree, 2625.4996394799, accuracy: 1e-8)
        XCTAssertEqual(EnergyUnit.kilocaloriePerMole.perHartree, 627.5094740631, accuracy: 1e-8)
    }

    func testFreeFragmentPlacement() throws {
        let fragment = BuildingProject.fragment(3)
        let empty = try BuildingProject(atoms: [])
        let point = Vector3(3, -2, 1)
        let first = try empty.placing(fragment, at: point)
        let centroid = first.atoms.reduce(Vector3.zero) { $0 + $1.position } * (1 / Float(first.atoms.count))
        XCTAssertEqual((centroid - point).length, 0, accuracy: 1e-5)
        XCTAssertEqual(first.atoms.count, fragment.count)
        XCTAssertEqual(first.atoms.map(\.element), fragment.map(\.element))
        let second = try first.placing(fragment, at: Vector3(-4, 2, 0))
        XCTAssertEqual(Array(second.atoms.prefix(fragment.count)), first.atoms)
        XCTAssertEqual(second.atoms.count, fragment.count * 2)
        let a = (fragment[0].position - fragment[1].position).length
        let b = (first.atoms[0].position - first.atoms[1].position).length
        XCTAssertEqual(a, b, accuracy: 1e-5)
        var rejected = false
        do { _ = try empty.placing(fragment, at: Vector3(.nan, 0, 0)) } catch { rejected = true }
        XCTAssertTrue(rejected)
    }

    func testBuilderClickAttachmentAndAnyElement() throws {
        let host = try BuildingProject(atoms: BuildingProject.fragment(1)) // methane
        let methyl = BuildingProject.fragment(3)
        let attached = try host.attachingAtAtom(methyl, hostAtom: 0, fragmentLeaving: 1)
        XCTAssertEqual(attached.atoms.filter { $0.element == "C" }.count, 2)
        XCTAssertEqual(attached.atoms.filter { $0.element == "H" }.count, 6)
        XCTAssertEqual(attached.atoms.count, 8)
        let carbons = attached.atoms.filter { $0.element == "C" }
        XCTAssertEqual((carbons[0].position - carbons[1].position).length, 1.52, accuracy: 0.01)
        XCTAssertTrue(attached.atoms.allSatisfy { $0.element != "X" })
        let fluorinated = try host.attachingAtom("F", hostAtom: 0)
        XCTAssertEqual(fluorinated.atoms.filter { $0.element == "H" }.count, 3)
        XCTAssertEqual(fluorinated.atoms.filter { $0.element == "F" }.count, 1)
        let hydrogen = try host.attachingAtom("H", hostAtom: 0)
        XCTAssertEqual(hydrogen.atoms.count, 5)
        let xenon = try host.attachingAtom("Xe", hostAtom: 0)
        XCTAssertEqual(xenon.atoms.last!.element, "Xe")
        var rejected = false
        do { _ = try host.attachingAtom("Invalid", hostAtom: 0) } catch { rejected = true }
        XCTAssertTrue(rejected)
        // An unsaturated single atom has no H/X; a new direction is generated.
        let bare = try BuildingProject(atoms: [Atom(id: 0, element: "Fe", position: .zero)])
        let metal = try bare.attachingAtAtom(methyl, hostAtom: 0, fragmentLeaving: 1)
        XCTAssertEqual(metal.atoms.count, 5)
        XCTAssertEqual(metal.atoms[0].position, .zero)
    }

    func testORCATrajectoryCommentEnergies() throws {
        // Independently generated ORCA-style comments, not personal calculation data.
        let comments = ["Coordinates from ORCA-job sample E -10.125",
                        "Coordinates from ORCA-job sample_path E -1.000D+01",
                        "Coordinates from ORCA-job sample E -9.875",
                        "generic comment E -10.0", "Coordinates from ORCA-job sample E nan"]
        let doc = try XYZParser.parse(text: comments.map { "1\n\($0)\nH 0 0 0\n" }.joined())
        XCTAssertEqual(doc.frames.count, 5)
        XCTAssertEqual(doc.energyRecords.count, 3)
        XCTAssertEqual(doc.frames[0].energyHartree!, -10.125, accuracy: 1e-12)
        XCTAssertEqual(doc.frames[1].energyHartree!, -10, accuracy: 1e-12)
        XCTAssertEqual(doc.frames[2].energyHartree!, -9.875, accuracy: 1e-12)
        XCTAssertEqual(doc.energyRecords.map(\.sourceLine), [2, 5, 8])
        XCTAssertEqual(doc.energyRecords.map(\.frameIndex), [0, 1, 2])
        XCTAssertTrue(doc.energyRecords.allSatisfy { $0.unit == .hartree })
        XCTAssertEqual(doc.energyRecords[0].sourceText, comments[0])
        XCTAssertTrue(doc.frames[3].energyHartree == nil && doc.frames[4].energyHartree == nil)
    }

    func testSCFAndFinalEnergyStayDistinct() throws {
        let text = """
        CARTESIAN COORDINATES (ANGSTROEM)
        ----
        H 0 0 0

        TOTAL SCF ENERGY
        ----------------
        Total Energy       : -1.123456789012 Eh -30.57 eV
        FINAL SINGLE POINT ENERGY -1.223456789012
        CARTESIAN COORDINATES (ANGSTROEM)
        ----
        H 1 0 0

        TOTAL SCF ENERGY
        Total Energy : -1.234567890123 Eh
        """
        let doc = try ORCAParser.parse(text: text)
        XCTAssertEqual(doc.energyRecords.count, 3)
        XCTAssertEqual(doc.energyRecords.map(\.kind), [.scf, .singlePoint, .scf])
        XCTAssertEqual(doc.energyRecords.map(\.frameIndex), [0, 0, 1])
        XCTAssertEqual(doc.frames[0].energyHartree!, -1.223456789012, accuracy: 1e-12)
        XCTAssertEqual(doc.frames[1].energyHartree!, -1.234567890123, accuracy: 1e-12)
        XCTAssertTrue(doc.energyRecords[0].sourceText.contains("-1.123456789012"))
    }

    func testDistanceModesPreserveFixedAtomOrMidpoint() throws {
        let frame = MoleculeFrame(id: 0, atoms: [
            Atom(id: 0, element: "H", position: Vector3(1, 2, 3)),
            Atom(id: 1, element: "H", position: Vector3(1, 2, 5)),
            Atom(id: 2, element: "O", position: Vector3(-1, -2, -3))
        ])
        let second = try GeometryEditor.settingDistance(in: frame, first: 0, second: 1, to: 3, movement: .secondAtom)
        XCTAssertEqual(second.atoms[0], frame.atoms[0])
        XCTAssertEqual(second.atoms[1].position, Vector3(1, 2, 6))
        let both = try GeometryEditor.settingDistance(in: frame, first: 0, second: 1, to: 1, movement: .bothAtoms)
        XCTAssertEqual(both.atoms[0].position, Vector3(1, 2, 3.5))
        XCTAssertEqual(both.atoms[1].position, Vector3(1, 2, 4.5))
        XCTAssertEqual(both.atoms[2], frame.atoms[2])
        XCTAssertEqual(try GeometryEditor.distance(in: both, firstAtomIndex: 0, secondAtomIndex: 1), 1, accuracy: 1e-6)
        var rejected = false
        do { _ = try GeometryEditor.settingDistance(in: frame, first: 0, second: 1, to: .infinity, movement: .bothAtoms) } catch { rejected = true }
        XCTAssertTrue(rejected)
    }

    func testAngleEditPreservesBothLengthsAndOtherAtoms() throws {
        let frame = MoleculeFrame(id: 0, atoms: [
            Atom(id: 0, element: "H", position: Vector3(3, 1, 1)),
            Atom(id: 1, element: "O", position: Vector3(1, 1, 1)),
            Atom(id: 2, element: "H", position: Vector3(1, 4, 1)),
            Atom(id: 3, element: "C", position: Vector3(4, 5, 6))
        ])
        let result = try GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: 60)
        // Independent analytic coordinate: B + 3(cos60, sin60, 0).
        XCTAssertEqual(result.atoms[2].position.x, 2.5, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[2].position.y, 3.598076211, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[2].position.z, 1, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[0], frame.atoms[0])
        XCTAssertEqual(result.atoms[1], frame.atoms[1])
        XCTAssertEqual(result.atoms[3], frame.atoms[3])
        XCTAssertEqual(try GeometryEditor.angleDegrees(in: result, firstAtomIndex: 0, vertexAtomIndex: 1, thirdAtomIndex: 2), 60, accuracy: 1e-4)
        XCTAssertEqual(try GeometryEditor.distance(in: result, firstAtomIndex: 1, secondAtomIndex: 2), 3, accuracy: 1e-6)
        var rejected = false
        do { _ = try GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: .nan) } catch { rejected = true }
        XCTAssertTrue(rejected)
        let collinear = try GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: 180)
        let bentAgain = try GeometryEditor.settingAngle(in: collinear, first: 0, vertex: 1, third: 2, toDegrees: 90)
        XCTAssertEqual(try GeometryEditor.angleDegrees(in: bentAgain, firstAtomIndex: 0, vertexAtomIndex: 1, thirdAtomIndex: 2), 90, accuracy: 1e-4)
    }

    func testXYZEnergyExportRetainsUnits() throws {
        let original = try XYZParser.parse(text: "1\nenergy=-27.211386245981 eV\nH 0 0 0\n").frames[0]
        let exported = XYZWriter.string(frame: original)
        let parsed = try XYZParser.parse(text: exported)
        XCTAssertEqual(parsed.frames[0].energyHartree!, -1, accuracy: 1e-12)
        XCTAssertTrue(exported.contains("energy_hartree=-1"))
        XCTAssertEqual(XYZWriter.string(frame: parsed.frames[0]), exported)
    }

    func testThermochemistrySumsUseFullCorrectionsAndPreserveTemperature() throws {
        let text = """
        CARTESIAN COORDINATES (ANGSTROEM)
        ----
        H 0 0 0

        FINAL SINGLE POINT ENERGY -10.05
        THERMOCHEMISTRY AT 298.15K
        Temperature ... 298.15 K
        Pressure ... 1.00 atm
        Electronic energy ... -10.0 Eh
        Zero point energy ... 0.15 Eh
        Thermal Enthalpy correction ... 0.00094421 Eh
        Total Enthalpy ... -9.8 Eh
        Final Gibbs free energy ... -9.9 Eh
        G-E(el) ... 0.1 Eh
        CARTESIAN COORDINATES (ANGSTROEM)
        ----
        H 1 0 0

        THERMOCHEMISTRY AT 600.00K
        Electronic energy ... -20.0 Eh
        Total Enthalpy ... -19.75 Eh
        Final Gibbs free enthalpy ... -19.9 Eh
        """
        let doc = try ORCAParser.parse(text: text)
        XCTAssertEqual(doc.thermochemistry.count, 2)
        let first = doc.thermochemistry[0], second = doc.thermochemistry[1]
        XCTAssertEqual(first.temperatureKelvin!, 298.15, accuracy: 1e-10)
        XCTAssertEqual(second.temperatureKelvin!, 600, accuracy: 1e-10)
        XCTAssertEqual(first.frameIndex, 0)
        XCTAssertEqual(second.frameIndex, 1)
        XCTAssertEqual(first.enthalpyCorrection!, 0.2, accuracy: 1e-12)
        XCTAssertEqual(first.gibbsCorrection!, 0.1, accuracy: 1e-12)
        XCTAssertEqual(first.summedEnthalpy(electronicEnergy: -10.05)!, -9.85, accuracy: 1e-12)
        XCTAssertEqual(first.summedGibbs(electronicEnergy: -10.05)!, -9.95, accuracy: 1e-12)
        XCTAssertEqual(second.gibbsCorrection!, 0.1, accuracy: 1e-12)
        let partial = try ORCAParser.parse(text: text.components(separatedBy: "Total Enthalpy")[0])
        XCTAssertTrue(partial.thermochemistry[0].enthalpy == nil)
        XCTAssertTrue(partial.thermochemistry[0].summedEnthalpy(electronicEnergy: -10) == nil)
    }

    func testSymmetricAngleRotatesBothEndsEqually() throws {
        let frame = MoleculeFrame(id: 0, atoms: [
            Atom(id: 0, element: "H", position: Vector3(2, 0, 0)),
            Atom(id: 1, element: "O", position: .zero),
            Atom(id: 2, element: "H", position: Vector3(0, 3, 0))
        ])
        let result = try GeometryEditor.settingAngle(in: frame, first: 0, vertex: 1, third: 2, toDegrees: 60, movement: .bothEnds)
        XCTAssertEqual(result.atoms[0].position.x, 1.931851653, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[0].position.y, 0.517638090, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[2].position.x, 0.776457135, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[2].position.y, 2.897777479, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[1], frame.atoms[1])
        XCTAssertEqual(try GeometryEditor.angleDegrees(in: result, firstAtomIndex: 0, vertexAtomIndex: 1, thirdAtomIndex: 2), 60, accuracy: 1e-4)
    }

    func testFragmentBoundaryAndRigidRotationKeepOtherAtomsFixed() throws {
        let frame = MoleculeFrame(id: 0, atoms: [
            Atom(id: 0, element: "C", position: .zero),
            Atom(id: 1, element: "C", position: Vector3(1.4, 0, 0)),
            Atom(id: 2, element: "C", position: Vector3(2.8, 0, 0)),
            Atom(id: 3, element: "O", position: Vector3(10, 0, 0))
        ])
        XCTAssertEqual(try GeometryEditor.connectedAtoms(in: frame, seed: 0), [0, 1, 2])
        let fragment = try GeometryEditor.fragment(in: frame, fixed: 0, moving: 1)
        XCTAssertEqual(fragment, [1, 2])
        let result = try GeometryEditor.rotating(in: frame, atomIndices: fragment, around: frame.atoms[1].position, axis: Vector3(0, 0, 1), degrees: 90)
        XCTAssertEqual(result.atoms[2].position.x, 1.4, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[2].position.y, 1.4, accuracy: 1e-6)
        XCTAssertEqual(result.atoms[0], frame.atoms[0])
        XCTAssertEqual(result.atoms[3], frame.atoms[3])
        XCTAssertEqual(try GeometryEditor.distance(in: result, firstAtomIndex: 1, secondAtomIndex: 2), 1.4, accuracy: 1e-6)
        let moved = try GeometryEditor.translating(in: frame, atomIndices: fragment, by: Vector3(0, 2, 0))
        XCTAssertEqual(moved.atoms[1].position.y, 2)
        XCTAssertEqual(moved.atoms[0], frame.atoms[0])
        var ring = frame
        ring.atoms[2].position = Vector3(0.7, 1.212435565, 0)
        var rejected = false
        do { _ = try GeometryEditor.fragment(in: ring, fixed: 0, moving: 1) } catch { rejected = true }
        XCTAssertTrue(rejected)
    }

    func testIntegratedFragmentAttachmentAndProjectCompatibility() throws {
        let methane = BuildingProject.fragment(1), methyl = BuildingProject.fragment(3)
        let project = try BuildingProject(atoms: methane, groups: [[0, 1, 2], [3, 4]], selection: [1], charge: -1, multiplicity: 2)
        let ethane = try project.attaching(methyl, hostLeaving: 1, fragmentLeaving: 1)
        XCTAssertEqual(ethane.atoms.count, 8)
        XCTAssertTrue(!ethane.atoms.contains { $0.element == "X" })
        XCTAssertEqual(ethane.selection, [4, 5, 6, 7])
        XCTAssertEqual(ethane.groups, [[0, 1], [2, 3], [4, 5, 6, 7]])
        let frame = MoleculeFrame(id: 0, atoms: ethane.atoms)
        XCTAssertEqual(try GeometryEditor.distance(in: frame, firstAtomIndex: 0, secondAtomIndex: 4), 1.52, accuracy: 0.00001)
        let decoded = try JSONDecoder().decode(BuildingProject.self, from: JSONEncoder().encode(ethane))
        XCTAssertEqual(decoded.atoms, ethane.atoms)
        XCTAssertEqual(decoded.groups, ethane.groups)
        XCTAssertEqual(decoded.selection, ethane.selection)
        XCTAssertTrue(try decoded.orcaGeometryText().contains("* xyz -1 2"))
        let legacy = "{\"atoms\":[{\"symbol\":\"O\",\"x\":0,\"y\":0,\"z\":0}],\"groups\":[[0]],\"selection\":[0],\"charge\":0,\"multiplicity\":1}"
        XCTAssertEqual(try JSONDecoder().decode(BuildingProject.self, from: Data(legacy.utf8)).atoms[0].element, "O")
    }
    func testIntegratedBuildingSelectionDeletionAndValidation() throws {
        XCTAssertEqual(try BuildingProject.selection("3,1-2,3", atomCount: 4), [2, 0, 1])
        let p = try BuildingProject(atoms: BuildingProject.fragment(1), groups: [[0, 1, 2], [3, 4]], selection: [1, 3])
        let deleted = try p.deleting([1, 4])
        XCTAssertEqual(deleted.groups, [[0, 1], [2]])
        XCTAssertEqual(deleted.selection, [2])
        var rejected = 0
        do { _ = try BuildingProject.selection("0,999", atomCount: 5) } catch { rejected += 1 }
        do { _ = try BuildingProject(atoms: p.atoms, groups: [[0, 0]]) } catch { rejected += 1 }
        do { _ = try BuildingProject(atoms: p.atoms, multiplicity: 0) } catch { rejected += 1 }
        do { _ = try BuildingProject(atoms: BuildingProject.fragment(3)).orcaGeometryText() } catch { rejected += 1 }
        XCTAssertEqual(rejected, 4)
        let transformed = try p.transformed(selection: [0, 1], translation: Vector3(2, 0, 0), axis: Vector3(0, 0, 1), degrees: 90, pivot: .zero)
        XCTAssertEqual(transformed.atoms[0].position.x, 2, accuracy: 0.00001)
        XCTAssertEqual(transformed.atoms[1].position.y, p.atoms[1].position.x, accuracy: 0.00001)
        XCTAssertEqual(transformed.atoms[2], p.atoms[2])
    }
    func testIntegratedGaussianGeometryReading() throws {
        let text = "Standard orientation:\n -----\n Center Atomic Atomic Coordinates (Angstroms)\n Number Number Type X Y Z\n -----\n 1 8 0 0.0 0.0 0.0\n 2 1 0 0.95 0.0 0.0\n -----\n"
        let parsed = try ParserRegistry.parse(text: text, fileName: "synthetic.log")
        XCTAssertEqual(parsed.sourceFormat, "Gaussian")
        XCTAssertEqual(parsed.frames[0].atoms.map(\.element), ["O", "H"])
        XCTAssertEqual(parsed.frames[0].atoms[1].position.x, 0.95, accuracy: 0.00001)
    }

    func testSpatialBondInferenceMatchesDistanceOracle() throws {
        let atoms = (0..<120).map { i in Atom(id: i, element: i % 3 == 0 ? "H" : "C", position: Vector3(Float(i % 7) * 0.9, Float((i / 7) % 5) * 1.1, Float(i / 35) * 1.3)) }
        var expected: [String] = []
        for i in atoms.indices { for j in atoms.indices where j > i {
            let distance = (atoms[i].position - atoms[j].position).length
            if distance > 0.1 && distance <= 1.22 * (ElementTable.covalentRadius(for: atoms[i].element) + ElementTable.covalentRadius(for: atoms[j].element)) { expected.append("\(i)-\(j)") }
        } }
        XCTAssertEqual(BondBuilder.inferBonds(atoms: atoms).map { "\($0.first)-\($0.second)" }, expected)
    }

    func testNEBTSFinalSummaryAndRefinedBarriers() throws {
        let lines = """
        PATH SUMMARY
        Image Dist.(Ang.) E(Eh) dE(kcal/mol) max RMS
        0 0.0 -10.00 0.00 0 0
        1 1.0 -9.80 125.50 0 0 <= CI
        2 2.0 -9.95 31.38 0 0

        THE TS OPTIMIZATION HAS CONVERGED
        PATH SUMMARY FOR NEB-TS
        All forces in Eh/Bohr.
        Image E(Eh) dE(kcal/mol) max RMS
        0 -10.00000 0.00 0 0
        1 -9.80000 125.50 0 0 <= CI
        TS -9.85000 94.13 0 0 <= TS
        2 -9.95000 31.38 0 0
        ----------
        """.components(separatedBy: "\n")
        let profile = ORCANEBParser.parse(lines: lines)!
        XCTAssertEqual(profile.images.count, 4)
        XCTAssertTrue(profile.isNEBTS && profile.tsConverged)
        XCTAssertEqual(profile.forwardBarrierKcal!, 94.13, accuracy: 1e-8)
        XCTAssertEqual(profile.reverseBarrierKcal!, 62.75, accuracy: 1e-8)
        XCTAssertEqual(profile.reactionEnergyKcal, 31.38, accuracy: 1e-8)
        XCTAssertEqual(profile.transitionState!.energyHartree, -9.85, accuracy: 1e-10)
        XCTAssertTrue(profile.images[1].isClimbingImage && !profile.images[1].isTransitionState)
        XCTAssertTrue(profile.sourceLine > 5)
        XCTAssertTrue(ORCANEBParser.parse(lines: lines + ["PATH SUMMARY FOR NEB-TS", "Image E(Eh) dE(kcal/mol)", "0 -10.0 0.0", "TS invalid 1.0"]) == nil)
    }
    func testNEBPlainSummaryUnitsAndMalformedRows() throws {
        let text = "PATH SUMMARY\nImage Dist.(Ang.) E(Eh) dE(kcal/mol)\n0 0.0 -10.0 0.0\n1 1.0 -9.9 62.75\n2 2.0 -10.1 -62.75\n\n"
        let result = ORCANEBParser.parse(lines: text.components(separatedBy: "\n"))!
        XCTAssertEqual(result.images.count, 3)
        XCTAssertTrue(result.transitionState == nil && result.forwardBarrierKcal == nil)
        XCTAssertEqual(result.product.imageIndex, 2)
        XCTAssertTrue(ORCANEBParser.parse(lines: ("Number of intermediate images .... 2\n" + text).components(separatedBy: "\n")) == nil)
        XCTAssertTrue(ORCANEBParser.parse(lines: text.replacingOccurrences(of: "2 2.0 -10.1 -62.75", with: "bad-coordinate-row").components(separatedBy: "\n")) == nil)
        XCTAssertTrue(ORCANEBParser.parse(lines: text.replacingOccurrences(of: "1 1.0 -9.9", with: "1 1.0 NaN").components(separatedBy: "\n")) == nil)
        XCTAssertTrue(ORCANEBParser.parse(lines: text.replacingOccurrences(of: "2 2.0", with: "3 2.0").components(separatedBy: "\n")) == nil)
    }

    func testElementReplacementPreservesGeometryAndProjectState() throws {
        let atoms = [Atom(id: 0, element: "Fe", position: Vector3(1.2, -3.4, 5.6)),
                     Atom(id: 1, element: "N", position: Vector3(2.7, -3.4, 5.6))]
        let project = try BuildingProject(atoms: atoms, groups: [[0, 1]], selection: [0], charge: 2, multiplicity: 3)
        for input in [" ru ", "44", "Pt", "Og", "X"] {
            let result = try project.replacingElement(at: 0, with: input)
            XCTAssertEqual(result.atoms[0].element, BuildingProject.validatedElement(input))
            XCTAssertEqual(result.atoms.map(\.position), atoms.map(\.position))
            XCTAssertEqual(result.atoms.map(\.id), [0, 1])
            XCTAssertEqual(result.atoms[1], atoms[1])
            XCTAssertEqual(result.groups, [[0, 1]])
            XCTAssertEqual(result.selection, [0])
            XCTAssertEqual(result.charge, 2)
            XCTAssertEqual(result.multiplicity, 3)
        }
        for input in ["", "  ", "Foo", "119", "-1"] {
            XCTAssertTrue(BuildingProject.validatedElement(input) == nil)
            var rejected = false
            do { _ = try project.replacingElement(at: 0, with: input) } catch { rejected = true }
            XCTAssertTrue(rejected)
        }
        var rejectedIndex = false
        do { _ = try project.replacingElement(at: 2, with: "Cu") } catch { rejectedIndex = true }
        XCTAssertTrue(rejectedIndex)
        XCTAssertEqual(project.atoms, atoms)
    }

    func testSketchConnectivityRingsAndDeletion() throws {
        var sketch = MolecularSketch()
        try sketch.addRing(size: 6, aromatic: true, x: 0, y: 0)
        XCTAssertEqual(sketch.atoms.count, 6)
        XCTAssertEqual(sketch.bonds.count, 6)
        XCTAssertEqual(sketch.bonds.filter { $0.order == 2 }.count, 3)
        for bond in sketch.bonds {
            let a = sketch.atoms.first { $0.id == bond.a }!, b = sketch.atoms.first { $0.id == bond.b }!
            XCTAssertEqual(hypot(a.x - b.x, a.y - b.y), 48, accuracy: 1e-9)
        }
        let original = sketch
        try sketch.addRing(size: 5, x: 0, y: 0, anchor: 0)
        XCTAssertEqual(sketch.atoms.count, 10)
        XCTAssertEqual(sketch.bonds.count, 11)
        XCTAssertEqual(sketch.atoms[0], original.atoms[0])
        sketch.removeAtom(0)
        try sketch.validate()
        XCTAssertTrue(!sketch.bonds.contains { $0.a == 0 || $0.b == 0 })
        let newID = try sketch.addAtom("ru", x: 10, y: 20)
        XCTAssertEqual(sketch.atoms.last?.element, "Ru")
        XCTAssertEqual(newID, 10)
        XCTAssertEqual(try JSONDecoder().decode(MolecularSketch.self, from: JSONEncoder().encode(sketch)), sketch)
    }
    func testSketchRejectsMalformedConnectivityWithoutMutating() throws {
        var sketch = MolecularSketch()
        let a = try sketch.addAtom("C", x: 0, y: 0), b = try sketch.addAtom("O", x: 48, y: 0)
        try sketch.connect(a, b, order: 2)
        try sketch.connect(a, b, order: 1)
        XCTAssertEqual(sketch.bonds.count, 1)
        let original = sketch
        for (first, second, order) in [(a, a, 1), (a, 999, 1), (a, b, 4)] {
            var rejected = false
            do { try sketch.connect(first, second, order: order) } catch { rejected = true }
            XCTAssertTrue(rejected)
            XCTAssertEqual(sketch, original)
        }
        var rejected = false
        do { _ = try sketch.addAtom("X", x: 0, y: 0) } catch { rejected = true }
        XCTAssertTrue(rejected)
        XCTAssertEqual(sketch, original)
    }

    func testZigzagSketchLayoutAndClickExtension() throws {
        var graph = MolecularSketch()
        let first = try graph.addAtom("C", x: 0, y: 0)
        _ = try graph.addZigzagChain(from: first, bonds: 6, axis: 0)
        XCTAssertEqual(graph.atoms.count, 7)
        for i in 1..<graph.atoms.count {
            let a = graph.atoms[i-1], b = graph.atoms[i]
            XCTAssertEqual(hypot(a.x-b.x, a.y-b.y), 48, accuracy: 1e-9)
        }
        for i in 1..<(graph.atoms.count-1) {
            let a = graph.atoms[i-1], b = graph.atoms[i], c = graph.atoms[i+1]
            let dot = (a.x-b.x)*(c.x-b.x)+(a.y-b.y)*(c.y-b.y)
            XCTAssertEqual(acos(dot / (48*48)) * 180 / .pi, 120, accuracy: 1e-8)
        }
        XCTAssertEqual(graph.atoms[2].y, 0, accuracy: 1e-9)
        let angle = try graph.suggestedBondAngle(from: graph.atoms.last!.id)
        let b = graph.atoms.last!, a = graph.atoms[graph.atoms.count-2]
        let ux = a.x-b.x, uy = a.y-b.y
        XCTAssertEqual((ux*cos(angle)+uy*sin(angle))/48, -0.5, accuracy: 1e-9)
    }
    func testNamedSketchRingTemplates() throws {
        for template in SketchRingTemplate.allCases {
            var graph = MolecularSketch()
            try graph.addRing(template: template, x: 0, y: 0)
            XCTAssertEqual(graph.atoms.map(\.element), template.elements)
            XCTAssertEqual(graph.bonds.map(\.order), template.bondOrders)
            XCTAssertEqual(graph.atoms.count, graph.bonds.count)
            try graph.validate()
        }
        var pyrrole = MolecularSketch()
        try pyrrole.addRing(template: .pyrrole, x: 0, y: 0)
        let nitrogen = pyrrole.atoms.first { $0.element == "N" }!.id
        XCTAssertEqual(pyrrole.bonds.filter { $0.a == nitrogen || $0.b == nitrogen }.map(\.order), [1,1])
    }

}
