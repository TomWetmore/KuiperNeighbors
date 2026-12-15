//
//  main.swift
//  Expanding
//
//  Created by Thomas Wetmore on 2 December 2026.
//  Last changed on 13 December 2026.
//

import Foundation
import KuiperLib

printLog("Starting program.")

let path = "/Users/ttw4/Desktop/KuiperNeighbors/DistantFiles/distant13122026.txt"
var time = AstroTime.now()

var bodies: [AstroBody] = try getMPCBodiesFrom(path: path)
printLog("Read \(bodies.count) AstroBodies from \(path)")

// Filter out certain bodies.
var (minLength, maxLength, maxInclination) = (25.0, 65.0, degreesToRadians(90)) // For Kuiper belt
bodies = bodies.filter {
    $0.semimajorAxis >= minLength && $0.semimajorAxis <= maxLength &&
    $0.inclination <= maxInclination
}

// Iterate into the future.
var visits = 0
var lastNeighbors = [(object: AstroBody, distance: Double)]()

// Recompute posititions and neighbors in a loop at many increments of time. See how
// things have changed after each increment.

for _ in 1...100 {

    // Set the heliocentric coordinates of the bodies for the current time.
    bodies = bodies.map {
        var body = $0
        body.setHeliocentric(time: time)
        return body
    }
    
    // Create the balanced KD3Tree for the objects at their current positions.
    // A new tree is required for each iteration.
    guard let tree = balancedTree(objects: bodies) else {
        printLog("Could not create the balanced tree")
        exit(1)
    }

    // Get the nearest neighbors and distances with means and medians. These also
    // vary every time increment.
    let neighbors: [(object: AstroBody, distance: Double)] =
        tree.nearestNeighbors(objects: bodies)
    let (mean, median) = meanAndMedian(numbers: neighbors.map { $0.distance })

    // If this is the first iteration skip the delta calculations.
    if lastNeighbors.count != 0 {

        // Sanity check; all neighbor sets must have the same number of bodies.
        precondition(lastNeighbors.count == neighbors.count)

        // Array to hold the changes for the last increment.
        var changes = [(old: Double, new: Double, sep: Double)]()

        // Create an index to map bodies to their latest positions. We need to know where
        // all the bodies that were nearest neighbors last iteration are now.
        let bodiesByName = Dictionary(uniqueKeysWithValues: bodies.map { ($0.name, $0) })

        for (old, new) in zip(lastNeighbors, neighbors) {
            if old.object.name != new.object.name {

                // Find the distance between the previous nearest neighbor and the current one.
                let oldNeighbor = bodiesByName[old.object.name]!
                let separation = (oldNeighbor.position - new.object.position).length
                changes.append((old: old.distance, new: new.distance, sep: separation))
            }
        }
        print("epoch: \(time)\nmean: \(mean.format(8)); med: \(median.format(8)); visits: \(tree.visits); same: \(neighbors.count - changes.count)")
        //print(NeighborComparison(changes: changes))
        print()
    }

    time = time + 10.0 // One time increment later.
    lastNeighbors = neighbors

}

printLog("Program ended.")


struct NeighborComparison: CustomStringConvertible {

    var changes: [(old: Double, new: Double, sep: Double)] = []

    var description: String {
        let formattedChanges = changes.map { change in
            "    old: \(change.old.format(4)), new: \(change.new.format(4)), sep: \(change.sep.format(4))"
        }
        return "\(formattedChanges.joined(separator: "\n"))"
    }
}
