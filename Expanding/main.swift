//
//  main.swift
//  Expanding
//
//  Created by Thomas Wetmore on 2 December 2026.
//  Last changed on 3 December 2026.
//  Copyright © 2026 Deadends Software. All rights reserved.
//

import Foundation

print("\(logTime()): Starting program.")

let path = "/Users/ttw4/Desktop/Development/Swift/KuiperNeighbors/Resources/distant25112026.txt"
var time = AstroTime.now()

var bodies: [AstroBody] = getMPCBodiesFrom(path: path)
print("\(logTime()): Read \(bodies.count) AstroBodies from \(path)")

// Filter out certain bodies.
var (minLength, maxLength, maxInclination) = (25.0, 65.0, degreesToRadians(90)) // For Kuiper belt
bodies = bodies.filter {
    $0.semimajorAxis >= minLength && $0.semimajorAxis <= maxLength &&
    $0.inclination <= maxInclination
}

// Iterate ahead.
var visits = 0
var lastNeighbors = [AstroBody]()
var lastDistances = [Double]()

for _ in 1...50 {

    // Set the heliocentric coordinates of the bodies for the current time.
    bodies = bodies.map {
        var body = $0
        body.setHeliocentric(time: time)
        return body
    }
    // Create the balanced KD3Tree for the objects at their current  positions.
    guard let tree = balancedTree(objects: bodies) else {
        print("Could not create the balanced tree")
        exit(1)
    }
    // Get the nearest neighbor distances with means and medians.
    var visits = 0
    var separation = 0.0
    let (neighbors, distances) = tree.nearestNeighbors(objects: bodies, visits: &visits)
    let (mean, median) = meanAndMedian(numbers: distances)

    if lastNeighbors.count != 0 {

        precondition(lastNeighbors.count == neighbors.count)

        var changes = [(old: Double, new: Double, sep: Double)]()
        let bodiesByID = Dictionary(uniqueKeysWithValues: bodies.map { ($0.id, $0) })

        for index in lastNeighbors.indices {
            if lastNeighbors[index] != neighbors[index] {

                let oldNeighbor = bodiesByID[lastNeighbors[index].id]!
                let newNeighbor = neighbors[index]
                separation = (oldNeighbor.position - newNeighbor.position).length

                changes.append((old: lastDistances[index], new: distances[index],
                                sep: separation))
            }
        }

        print("\(time); Mean=\(mean.format(10)); Median=\(median.format(10)); Visits=\(visits); Same=\(neighbors.count - changes.count)")
        print(NeighborComparison(changes: changes))
        print()
    }

    time = time + 1.0 // One time increment later.
    lastNeighbors = neighbors
    lastDistances = distances
}


struct NeighborComparison: CustomStringConvertible {

    var changes: [(old: Double, new: Double, sep: Double)] = []

    var description: String {
        let formattedChanges = changes.map { change in
            "(old: \(change.old.format(4)), new: \(change.new.format(4)), sep: \(change.sep.format(4)))"
        }
        return "(changes: \(formattedChanges.joined(separator: ", ")))"
    }
}
