//
//  main.swift
//
//  Created by Thomas Wetmore on 21 August 2014.
//  Last changed on 31 December 2026.
//

import Foundation
import KuiperLib

print("================================================")
printLog("STARTING TEST")

// Get the test epoch.
let time: AstroTime = AstroTime.now()

// Get the AstroBodies from the MPC file.
let path = "/Users/ttw4/Desktop/KuiperNeighbors/DistantFiles/distant25112026.txt"
let allAstroBodies = try getAstroBodiesFromMPCFile(path, time: time)
var astroBodies = allAstroBodies

// Get a random subset of AstroBodies.
let sampleSize = allAstroBodies.count / 1
astroBodies = Array(allAstroBodies.shuffled().prefix(sampleSize))
printLog("astroBodies has \(astroBodies.count) bodies")

//testNearestNeighbors(bodies: astroBodies)

//testNDimensionalTrees(bodies: astroBodies)

testCoordinatesIncreasing(bodies: astroBodies)

func testNearestNeighbors(bodies: [AstroBody]) {

    // ONE: BRUTE FORCE.
    var visits = 0
    let bfNeighbors = bruteForce(objects: bodies, visits: &visits)
    printLog("BRUTE FORCE VISITS: \(visits)")
    let bfmm = meanAndMedian(numbers: bfNeighbors.map { $0.distance })
    printLog("mean: \(bfmm.average.format(4)); median: \(bfmm.median.format(4))")

    // TWO: KD3 TREE
    guard let kd3Tree: KD3Tree = balancedKD3Tree(objects: bodies) else {
        printLog("failed creating balancedKD3Tree")
        return
    }
    let kd3Density = kd3Tree.density()
    printLog("KD3 DENSITY: \(kd3Density)")
    let kd3Neighbors = kd3Tree.nearestNeighbors(objects: bodies)
    printLog("KD3 TREE VISITS: \(kd3Tree.visits)")
    let kd3mm = meanAndMedian(numbers: kd3Neighbors.map { $0.distance })
    printLog("mean: \(kd3mm.average.format(4)); median: \(kd3mm.median.format(4))")

    // THREE: KDN TREE.
    guard let kdnTree: KDNTree = balancedKDTree(objects: bodies) else {
        printLog("failed created balancedKNTree")
        return
    }
    let kdnDensity = kdnTree.density()
    printLog("KDN DENSITY: \(kdnDensity)")
    let kdnNeighbors = kdnTree.nearestNeighbors(objects: bodies)
    printLog("KDN TREE VISITS: \(kdnTree.visits)")
    let kdnmm = meanAndMedian(numbers: kdnNeighbors.map { $0.distance })
    printLog("mean: \(kdnmm.average.format(4)); median: \(kdnmm.median.format(4))")

    // FOUR: BRUTE FORCE DIM.
    visits = 0
    let bfDimNeighbors = bruteForceNDim(objects: bodies, visits: &visits)
    printLog("BRUTE FORCE DIM VISITS: \(visits)")
    let bfdimmm = meanAndMedian(numbers: bfDimNeighbors.map { $0.distance })
    printLog("mean: \(bfdimmm.average.format(4)); median: \(bfdimmm.median.format(4))")
}



func testNDimensionalTrees(bodies: [AstroBody]) {

    let now = AstroTime.now()
    let times: [AstroTime] = [now, now + 10, now + 20, now + 30]

    //let times = (0..<5).map { now + $0 * 10 }

    let trajectories = makeTrajectories(bodies: bodies, times: times)

    // ONE: BRUTE FORCE.
    var visits = 0

    let bfNeighbors = bruteForceNDim(
        objects: trajectories, visits: &visits)

    printLog("BRUTE FORCE VISITS: \(visits)")

    let bfmm = meanAndMedian(
        numbers: bfNeighbors.map { $0.distance })

    printLog("mean: \(bfmm.average.format(4)); median: \(bfmm.median.format(4))")

    // TWO: KDN TREE.

    guard let tree = balancedKDTree(objects: trajectories) else {
        printLog("Failed creating balancedKDTree")
        return
    }

    let kdNeighbors = tree.nearestNeighbors(objects: trajectories)

    printLog("KDN TREE VISITS: \(tree.visits)")

    let kdmm = meanAndMedian(
        numbers: kdNeighbors.map { $0.distance })

    printLog("mean: \(kdmm.average.format(4)); median: \(kdmm.median.format(4))")

    // THREE: VERIFY RESULTS.

    precondition(bfNeighbors.count == kdNeighbors.count)

    for i in bfNeighbors.indices {
        precondition(
            abs(bfNeighbors[i].distance - kdNeighbors[i].distance) < 1.0e-10
        )
    }

    printLog("ALL NEAREST NEIGHBOR DISTANCES AGREE")
}

func testCoordinatesIncreasing(bodies: [AstroBody]) {

    printLog("TEST COORDINATES INCREASING CALLED WITH \(bodies.count) BODIES")

    let now = AstroTime.now()
    var times: [AstroTime] = []
    var originalNeighbors: [String] = []
    var previousNeighbors: [String] = []

    for i in 0..<20 {

        times.append(now + Double(i*100))
        printLog("COORDINATES: \(3*times.count)")
        let trajectories = makeTrajectories(bodies: bodies, times: times)

        guard let tree = balancedKDTree(objects: trajectories) else {
            printLog("Failed creating balancedKDTree")
            return
        }

        let kdNeighbors = tree.nearestNeighbors(objects: trajectories)
        let currentNeighbors = kdNeighbors.map { $0.object.name }

        if i == 0 {
            originalNeighbors = currentNeighbors
        }

        let unchanged = zip(originalNeighbors, currentNeighbors)
            .filter { $0.0 == $0.1 }
            .count

        let percentage = 100.0 * Double(unchanged) / Double(bodies.count)

        printLog("ORIGINAL NEIGHBORS RETAINED: \(percentage.format(2))%")
        printLog("KDN TREE VISITS: \(tree.visits)")

        let kdmm = meanAndMedian(numbers: kdNeighbors.map { $0.distance })
        printLog("mean: \(kdmm.average.format(4)); median: \(kdmm.median.format(4))")
    }

}

////testKruskal()
//
//try testMain() // According to ChatGPT, I don't have to call a main function like this.
//
//func testMain() throws {
//    //testTwo(bodies: allAstroBodies)
//    testTwoNew(bodies: allAstroBodies)
//    exit(0)
//
//	// Show Pluto's current coordinates as a check on the setHeliocentric function.
//	if showPlutoXYZ {
//        showPluto(astroBodies)
//    }
//
//	// Print the list of Astrobodies and their Heliocentric coordinates.
//	if showBodiesAndPositions {
//        showBodiesWithPositions(time, astroBodies)
//    }
//
//	// Find difference between radius vectors and semimajor axes. This shows observation bias.
//	if getObservationBias {
//        observationBias(astroBodies)
//    }
//
//    // CREATE BALANCED AND UNBALANCED TREES AND SHOW THEIR DENSITIES.
//
//	// Create the balanced KD3Tree.
//    print("===================================================")
//    printLog("CREATING BALANCED TREE")
//	let balanced = createBalancedTree(astroBodies)
//
//	// Create the unbalanced KD3Tree based on the order in the MPC file.
//	let unbalanced = createUnbalancedTree(astroBodies)
//
//	// Choose tree to test.
//	let tree: KD3Tree = useBalancedTree ? balanced! : unbalanced!
//	let treeType = useBalancedTree ? "balanced" : "unbalanced"
//	print("\(logTime()): Using the \(treeType) tree.")
//
//	// Use Brute Force to get Nearest Objects and Distances.
//	print("===================================================")
//    printLog("FIND BRUTE FORCE NEAREST ASTROBODIES AND DISTANCES.")
//    print("===================================================")
//	var visits = 0
//	let bForceNeighbors = bruteForce(objects: astroBodies, visits: &visits)
//    var (mean, median) = meanAndMedian(numbers: bForceNeighbors.map { $0.distance })
//	print("\(logTime()): Brute force: mean = \(mean.format(9)); median = \(median.format(9)); visits = \(visits)")
//
//    // Use the KD3Tree to get NearestNeighbor Objects and Distances.
//    print("===================================================")
//    printLog("FIND KD3TREE NEAREST OBJECTS AND DISTANCES.")
//    print("===================================================")
//
//    visits = 0
//    let objNeighbors = tree.nearestNeighbors(objects: astroBodies)
//    if astroBodies.count != objNeighbors.count {
//        printLog("Failure: number of bodies != number of neighbors.")
//    }
//
//    if bForceNeighbors.elementsEqual(objNeighbors, by: { brute, tree in
//        brute.0.name == tree.0.name && brute.1 == tree.1
//    }) {
//        printLog("Success: all neighbors and distances match brute force.")
//    } else {
//        printLog("Failure: some neighbbors do not match brute force neighbors.")
//    }
//    let objDistances = objNeighbors.map { $0.distance }
//    (mean, median) = meanAndMedian(numbers: objDistances)
//    printLog("Object: mean = \(mean.format(9)); median = \(median.format(9)); visits = \(tree.visits)")
//
//    // Use brute force to get the nearest 8 Objects and Distances.
//    print("=======================================================")
//    printLog("FIND BRUTE FORCE K NEAREST OBJECTS AND DISTANCES")
//    print("=======================================================")
//
//    //let k = tree.count - 1
//    let k = 1
//
//    let bForce3Neighbors = bruteForceKNearestNeighbors(objects: astroBodies, k: k, visits: &visits)
//    printLog("Number of brute force visits: \(visits)")
//
//    // Use KD3Tree to find closest 8 object
//    print("=======================================================")
//    printLog("FIND KD3TREE K NEAREST OBJECTS AND DISTANCES")
//    print("=======================================================")
//    visits = 0
//    let obj3Neighbors = tree.kNearestNeighbors(objects: astroBodies, k: k)
//
//    let matches = bForce3Neighbors.elementsEqual(obj3Neighbors) { brute, kd in
//        brute.elementsEqual(kd) { expected, actual in
//            expected.0.name == actual.0.name &&
//            expected.1 == actual.1
//        }
//    }
//
//    if matches {
//        printLog("Success: all nearest neighbors and distances match brute force.")
//        printLog("for k: \(k) there are \(tree.visits) visits")
//    } else {
//        printLog("Failure: the KD3Tree and brute-force results differ.")
//    }
//
//
//    // USE BRUTE FORCE TO GET THE NEAREST NEIGHBOR POINTS.
//    print("===================================================")
//    print("\(logTime()): FIND BRUTE FORCE NEAREST POINTS AND DISTANCES.")
//    print("===================================================")
////    visits = 0
////    let points = astroBodies.map { $0.position }
////    let (bForcePoints, bForcePointDistances) = bruteForce(points: points, visits: &visits)
////    (mean, median) = meanAndMedian(numbers: bForcePointDistances)
////    print("\(logTime()): Brute force: mean = \(mean.format(9)); median = \(median.format(9)); visits = \(visits)")
////
////	// Find Nearest Neighbor Points and check that the Points are themselves.
////	print("===================================================")
////	print("\(logTime()): FIND KD3TREE NEAREST POINTS AND DISTANCES.")
////    print("===================================================")
////
////	visits = 0
////    let neighbors = tree.nearestNeighbors(points: points)
////    let pntNeighbors = neighbors.map { $0.object }
////    let pntDistances = neighbors.map { $0.distance }
////
////	if pntNeighbors == bodies {
////        print("\(logTime()): Sucess: all bodies are their own nearest neighbor.")
////    } else {
////        print("\(logTime()): Error: some bodies are not their own nearest neighbor.")
////    }
////	if pntDistances.allSatisfy({$0 == 0.0}) {
////        print("\(logTime()): Success: all point distances are 0.0")
////    } else {
////        print("\(logTime()): Error: some point distances are not 0.0")
////    }
////
////	// FIND BRUTE FORCE THREE CLOSEST OBJECTS.
////
////    let data: [[(object: AstroBody, distance: Double)]] =
////        bruteForceKNearestNeighbors(objects: bodies, k: 3)
////
////    data.forEach { neighbors in
////        let names = neighbors.map { $0.object.name }
////        print(names.joined(separator: ", "))
////    }
////
////    data.forEach { neighbors in
////        let entries = neighbors.map { neighbor in
////            "\(neighbor.object.name) (\(neighbor.distance.format(4)) AU)"
////        }
////        print(entries.joined(separator: ", "))
////    }
////
////    //// WHERE I AM
////
////	// Find the two nearest neighbors to each AstroBody by object and check that the first matches brute force.
////	print("===================================================")
////	print("\(logTime()): CHECKING NEAREST TWO NEIGHBORS BY OBJECT.")
////	visits = 0
////	var results = tree.kNearestNeighbors(objects: bodies, k: 2)!
////	var firstBodies = results.map { $0.0.first! }
////	if firstBodies == bForceBodies { print("\(logTime()): Success: all first neighbors match brute force neighbors.") }
////	else { print("\(logTime()): Failure: some first neighbors do not match brute force neighbors.") }
////	var firstDistances: [Double] = results.map { $0.1.first! }
////	if firstDistances == bForceDistances { print("\(logTime()): Success: all first distances match brute force distances.") }
////	else { print("\(logTime()): Failure: some first distances do not match brute force distances.") }
////	(mean, median) = meanAndMedian(numbers: firstDistances)
////	print("\(logTime()): Object: mean = \(mean.format(9)); median = \(median.format(9)); visits = \(visits)")
////
////	// Find the two nearest neighbors to each AstroBody by point and check that the first is itself
////    // and the second matches brute force.
////	print("===================================================")
////	print("\(logTime()): CHECKING NEAREST TWO NEIGHBORS BY POINT.")
////	visits = 0
////	results = tree.kNearestNeighbors(points: points, k: 2)!
////	firstBodies = results.map { $0.0.first!}
////	firstDistances = results.map {$0.1.first!}
////	// firstBodies should be the same as bodies.
////	if firstBodies == bodies { print("\(logTime()): Success: first neighbors are themselves.") }
////	else { print("\(logTime()): Failure: first neighbors are not themselves.") }
////
////	if firstDistances.allSatisfy({ $0 == 0 }) {
////		print("\(logTime()): Success: all firstDistances are zero.")
////	} else {
////		print("\(logTime()): Failure: not all firstDistances are zero.")
////	}
////	let secondBodies = results.compactMap { $0.0.count > 1 ? $0.0[1] : nil }
////	let secondDistances = results.compactMap { $0.1.count > 1 ? $0.1[1] : nil }
////	if (secondBodies == bForceBodies) { print("\(logTime()): Success all secondBodies match brute force bodies") }
////	else { print("\(logTime()): Failure: some secondBodies do not match brute force bodies") }
////	if (secondDistances == bForceDistances) { print("\(logTime()): Success: all secondDistances match brute force distances") }
////	else { print("\(logTime()): Failure: some secondDistances do not match brute force distances") }
////	(mean, median) = meanAndMedian(numbers: secondDistances)
////	print("\(logTime()): Object: mean = \(mean.format(9)); median = \(median.format(9)); visits = \(visits)")
////
////	// Generate the traces.
//////	print("===================================================")
//////	print("\(logTime()): RUN NEAREST NEIGHBOR TRACE.")
//////	var nearVisits = 0
//////	var farVisits = 0
//////	let (_, traceDistances) = tree.nearestNeighborTrace(points: points, nearVisits: &nearVisits, farVisits: &farVisits)
//////	(mean, median) = meanAndMedian(numbers: traceDistances)
//////	print("\(logTime()): Number of comparisons: \(nearVisits + farVisits) (near: \(nearVisits), far: \(farVisits)).")
//////	print("\(logTime()): Trace: mean = \(mean.format(9)); median = \(median.format(9))")
////
////	//--------------------------- CLEAN UP BELOW ----------------------------
////	// Sort the distances and remove duplicates.
////	let distances = bForceDistances.sorted() {$0 < $1}
////	var newDistances = [Double]()
////	var check = 0.0
////	var num = 0
////	var den = 0
////	for d in distances {
////		den += 1
////		if d != check {
////			newDistances.append(d)
////			check = d
////			num += 1
////		}
////	}
////	print("\(logTime()): num/den = \(num)/\(den) = \((Double(num)/Double(den)).format(4))")
////
////	// Show the nearest distances.
////	if showNearestDistances {
////		print("\(logTime()): Nearest distances (au), sorted closest to furthest:")
////		print("\(logTime()): There are \(newDistances.count) unique distances")
////		newDistances.forEach {
////			print("\(logTime()): \($0.format(3)), ", terminator: "")
////		}
////		print("")
////		print("\(logTime()): Before sort: \(distances.count); after sort: \(newDistances.count)")
////	}
////
////	// Show the median distance.
////	print("\(logTime()): Median distance: \(newDistances[newDistances.count/2].format(9)) au.")
////
////	// Show the periods. The orbital periods of plutinos cluster around 247.3 years (1.5 × Neptune's
////	// orbital period), varying by at most a few years from this value.
////	if showPeriods {
////		var periods = [Double]()
////		for body in bodies {
////			periods.append(body.period)
////		}
////		periods.sort() { $0 < $1 }
////		for period in periods {
////			print("\(logTime()): \(period.format(3)), ", terminator: "")
////		}
////		// Put each period into a map from year to number.
////		var yearMap = [Int : Int]()
////		for period in periods {
////			let year = Int(period)
////			if let count = yearMap[year] {
////				yearMap[year] = count + 1
////			} else {
////				yearMap[year] = 1
////			}
////		}
////		var years = [Int]()
////		for year in yearMap.keys {
////			years.append(year)
////		}
////		years.sort() { $0 < $1 }
////		for year in 1...100000 {
////			if yearMap[year] != nil {
////				print("\(logTime()): \(year)\t\(yearMap[year]!)")
////			}
////		}
////	}
////	// Plot semimajor axes.
////	if plotSemimajorAxes {
////		var map = [Int : Int]()
////		// Put semimajor axis counts into buckets one tenth of an AU in size.
////		for body in bodies {
////			let key = Int(body.semimajorAxis*10)
////			if let count = map[key] {
////				map[key] = count + 1
////			} else {
////				map[key] = 1
////			}
////		}
////		for size in 200...800 {  // Show bucket sizes from 20 to 80 AU.
////			if let count = map[size] {
////				print("\(logTime()): \(size)\t\(count)")
////			}
////		}
////	}
////
////	if showTreeDensities {
////		print("\(logTime()): Starting to compute density of tree.")
////		let densities = tree.density()
////		for density in densities {
////			print("\(density)")
////		}
////		print("\(logTime()): Done computing density.")
////	}
//}
//
///// Test the anomaly functions, going back and forth.
/////
//func testAnomaly () {
//
//	var M = 0.618830048239492  // mean anomaly.
//	let e = 0.2474562  // eccentricity.
//	var E = meanToEccentricAnomaly(meanAnomaly: M, eccentricity: e)  // eccentric anomaly.
//	let T = eccentricToTrueAnomaly(eccentricAnomaly: E, eccentricity: e)  // true anomaly.
//	print("M = \(M)  E = \(E)  T = \(T)");
//	E = trueToEccentricAnomaly(trueAnomaly: T, eccentricity: e)  // eccentric anomaly.
//	M = eccentricToMeanAnomaly(eccentricAnomaly: E, eccentricity: e)  // mean anomaly.
//	print("T = \(T)  E = \(E)  M = \(M)");
//}
//
///// Test the AstroTime functions.
/////
//func testTime () {
//
//	let today = AstroTime.now()
//	print("\(today)")
//	let julian = today.toJulian()
//	print("julian: \(julian)")
//	let newToday = AstroTime(julian: julian)
//	print("\(newToday)")
//	var testTime = AstroTime.validTime(year: 2010, month: 10, day: 10, hour: 10, minute: 10, second: 10)
//	print("\(String(describing: testTime))")
//	testTime = AstroTime.validTime(year: 2010, month: 10, day: 10, hour: 25, minute: 10, second: 10)
//	print("\(String(describing: testTime))")
//	testTime = AstroTime.validTime(year: 2010, month: "August", day: 10)
//	print("\(String(describing: testTime))")
//	testTime = AstroTime.validTime(year: 2010, month: "AAUGUUS", day: 10)
//	print("\(String(describing: testTime))")
//}
//
///// Test the Matrix class.
/////
//func testMatrix() {
//
//	var test = Matrix.identity * Matrix.identity
//	print(test)
//	test = Matrix.identity * Matrix.identity.transpose()
//	print(Matrix.identity.transpose())
//	print(test)
//}
//
//// Random Number filtering function.
//func randomFilter(fraction: Double) -> Bool {
//	let randomNumber = Double.random(in: 0.0 ... 1.0)
//	return randomNumber < fraction
//}
//
//
//fileprivate func showBodiesWithPositions(_ time: AstroTime, _ bodies: [AstroBody]) {
//	print("\n\(logTime()): Bodies processed with positions and distances at time \(time):")
//	for body in bodies {
//        print("\(logTime()): \(body.name) at \(body.position), distance \(body.position.length.format(2))",
//			  terminator:"")
//		print(", semimajor axis \(body.semimajorAxis.format(2))")
//	}
//}
//
///// Show the Position of Pluto. This is a sanity check on the setHeliocentric function.
/////
//fileprivate func showPluto(_ bodies: [AstroBody]) {
//
//    var sawPluto = false
//	bodies.forEach {
//		if $0.name == "(134340) Pluto" {  // Search for Pluto's 'designation string'.
//			let p = $0.position
//			printLog("Pluto's position: x=\(p.x.format(4)),y=\(p.y.format(4)),z=\(p.z.format(4))")
//            sawPluto = true
//		}
//	}
//    if !sawPluto {
//        printLog("Pluto is not among the AstroBodies")
//    }
//}
//
///// Randomly filter out a percentage of the AstroBodies.
/////
//fileprivate func randomFilter(_ bodies: inout [AstroBody]) {
//	printLog("Run randomizing filter.")
//	bodies = bodies.filter { _ in
//		randomFilter(fraction: randomFilterFraction)
//	}
//	printLog("There are \(bodies.count) randomized bodies.")
//}
//
//fileprivate func observationBias(_ bodies: [AstroBody]) {
//	var lengthDiff = 0.0
//	bodies.forEach {
//		lengthDiff += $0.semimajorAxis - $0.position.length
//	}
//	print("\(logTime()): Value of lengthDiff is \(lengthDiff.format(3)).")
//	print("\(logTime()): Average observation bias is \((lengthDiff/Double(bodies.count)).format(3)).")
//}
//
//func printLog(_ message: String) {
//
//    print("\(logTime()): \(message)")
//}
//
//private func testTwo(bodies: [AstroBody]) {
//
//    printLog("Starting K Test")
//    var ktreeVisits = [Int]()
//    var k1treeVisits = [Int]()
//
//    var visits = 0
//    let clock = ContinuousClock()
//    var nnTime: Duration = .zero
//    var knTime: Duration = .zero
//
//    var errors = 0
//
//    for _ in 1...1000 {
//
//        let bodies = bodies.filter { _ in
//            randomFilter(fraction: 0.02)
//        }
//
//        let tree: KD3Tree = balancedKD3Tree(objects: bodies)!
//
//        let nnStart = clock.now
//        let kDTreeData = tree.nearestNeighbors(objects: bodies)
//        nnTime += nnStart.duration(to: clock.now)
//
//        let knStart = clock.now
//        let kNTreeData = tree.kNearestNeighbors(objects: bodies, k: 1).map { $0[0] }
//        knTime += knStart.duration(to: clock.now)
//
//        //print("KTree count: \(kDTreeData.count) : K1TRee count: \(kNTreeData.count)")
//
//        if (!compareNeighbors(bruteNeighbors: kDTreeData, treeNeighbors: kNTreeData)) {
//            errors += 1
//        }
//
//    }
//    print("nnTime: \(nnTime) : knTime: \(knTime)")
//    if errors == 0 {
//        print("THEY ALL PASSED")
//    } else {
//        print("THEY DIDN'T ALL PASS -- LOOKS LIKE YOU HAVE WORK TO DO")
//    }
//
//}
//
//
//func test(bodies: [AstroBody]) {
//
//    printLog("STARTING TEST")
//    var bForceVisits = [Int]()
//    var kDTreeVisits = [Int]()
//
//    var visits = 0
//    let clock = ContinuousClock()
//    var bForceTime: Duration = .zero
//    var kTreeTime: Duration = .zero
//    var buildTime: Duration = .zero
//    var randomTime: Duration = .zero
//
//    var errors = 0
//
//    for _ in 1...1000 {  // Run this test a number of times.
//
//        let randomStart = clock.now
//        let bodies = bodies.filter { _ in
//            randomFilter(fraction: 0.02)
//        }
//        randomTime += randomStart.duration(to: clock.now)
//
//        visits = 0
//        let bForceStart = clock.now
//        let bForceData = bruteForce(objects: bodies, visits: &visits)
//        bForceTime += bForceStart.duration(to: clock.now)
//        bForceVisits.append(visits)
//
//        let treeStart = clock.now
//        let tree: KD3Tree = balancedKD3Tree(objects: bodies)!
//        buildTime += treeStart.duration(to: clock.now)
//        let kTreeStart = clock.now
//        let kDTreeData = tree.nearestNeighbors(objects: bodies)
//        kTreeTime += kTreeStart.duration(to: clock.now)
//        kDTreeVisits.append(tree.visits)
//
//        if (!compareNeighbors(bruteNeighbors: bForceData, treeNeighbors: kDTreeData)) {
//            errors += 1
//        }
//    }
//
//    print("ForceTime: \(bForceTime) : KDTreeTime: \(kTreeTime) : TreeBuildTime: \(buildTime) : random: \(randomTime)")
//    if errors == 0 {
//        print("THEY ALL PASSED")
//    } else {
//        print("THEY DIDN'T ALL PASS -- LOOKS LIKE YOU HAVE WORK TO DO")
//    }
//
//    printLog("END OF TEST")
//}
//
//typealias Neighbors = [(object: AstroBody, distance: Double)]
//
//private func compareNeighbors(bruteNeighbors: Neighbors, treeNeighbors: Neighbors) -> Bool
//{
//    guard bruteNeighbors.count == treeNeighbors.count else {
//        print("brute: \(bruteNeighbors.count) : tree: \(treeNeighbors.count)")
//        return false
//    }
//
//    for index in bruteNeighbors.indices {
//        let expected = bruteNeighbors[index]
//        let actual = treeNeighbors[index]
//        if expected.object.name != actual.object.name || expected.distance != actual.distance {
//            print("YIKES")
//            return false
//        }
//
//    }
//    return true
//}
//
//private func testTwoNew(bodies: [AstroBody]) {
//
//    printLog("Starting K Test")
//
//    var nnTime: Duration = .zero
//    var knTime: Duration = .zero
//    var nnVisits = 0
//    var knVisits = 0
//    var errors = 0
//
//    for _ in 1...1000 {
//
//        let bodies = bodies.filter { _ in
//            randomFilter(fraction: 0.02)
//        }
//
//        let tree: KD3Tree = balancedKD3Tree(objects: bodies)!
//
//        let (nn, nnElapsed) = timed {
//            tree.nearestNeighbors(objects: bodies)
//        }
//        nnTime += nnElapsed
//        nnVisits += tree.visits
//
//        let (knn, knnElapsed) = timed {
//            tree.kNearestNeighbors(objects: bodies, k: 1).map { $0[0]}
//        }
//        knTime += knnElapsed
//        knVisits += tree.visits
//
//        if (!compareNeighbors(bruteNeighbors: nn, treeNeighbors: knn)) {
//            errors += 1
//        }
//
//    }
//    print("nnTime: \(nnTime) : knTime: \(knTime)")
//    print("nnVisits: \(nnVisits) : knVisits: \(knVisits)")
//    if errors == 0 {
//        print("THEY ALL PASSED")
//    } else {
//        print("THEY DIDN'T ALL PASS -- LOOKS LIKE YOU HAVE WORK TO DO")
//    }
//}
//
///// Try out the new n-dimensional KDTree.
/////
//func testThree() {
//    print("STARTING KNTREE TEST")
//
//}
//
///*
//
// var trialPassed = true
// for index in sample.indices {
// let expected = brute[index]
// let actual = kd[index]
//
// if expected.object.name != actual.object.name ||
// expected.distance != actual.distance {
// trialPassed = false
// printLog("Trial \(trial), target \(sample[index].name): "
// + "brute force found \(expected.object.name) at \(expected.distance) AU, "
// + "KD-tree found \(actual.object.name) at \(actual.distance) AU.")
// }
// }
//
// if trialPassed {
// passed += 1
// } else {
// failed += 1
// }
// }
//
// printLog("Trials: \(passed) passed, \(failed) failed, \(skipped) skipped.")
// printLog("Total visits: brute force \(totalBruteVisits), KD-tree \(totalTreeVisits).")
// }
// */
