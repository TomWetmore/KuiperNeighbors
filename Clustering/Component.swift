//
//  Component.swift
//  Clustering
//
//  Created by Thomas Wetmore on 15 December 2026.
//  Last changed on 16 December 2026.
//

import Foundation
import KuiperLib

/// Group of AstroBodies assembled for some reason.
///
struct Component {

    let bodies: [AstroBody]

    /// Return the number of bodies in this Component.
    var size: Int {
        bodies.count
    }
}

/// Return the Components found in a UnionFind object.
///
func getComponents(bodies: [AstroBody],
                   groups: inout UnionFind) -> [Component] {

    // Map from body indexes of the representative bodies to the arrays of bodies that have
    // those representatives. In other words the values in the map are going to be Arrays of
    // AstroBodies, one array for each Component.
    var bodiesByRoot: [Int: [AstroBody]] = [:]

    // Iterate the bodies via their Int indexes.
    for index in bodies.indices {

        // Get the representative index of the group the indexed body is in.
        let root = groups.find(index)
        // Add the indexed body to group map value it belongs to.
        bodiesByRoot[root, default: []].append(bodies[index])
    }

    // bodiesByRoot.values are the Arrays of AstroBodies that have been gathered together.
    // $0 is the arg to the Component initializer, which is an Array of AstroBodies.
    return bodiesByRoot.values.map {
        Component(bodies: $0)
    }.sorted {
        $0.size > $1.size
    }
}


extension Component {

    /// Compute internal distance statistics in AU.
    ///
    func distanceStatistics() -> (
        diameter: Double,
        minDistance: Double,
        meanDistance: Double,
        meanNND: Double
    )? {

        guard size > 1 else { return nil }

        var diameter = 0.0
        var minDistance = Double.infinity
        var totalDistance = 0.0
        var pairs = 0

        var nearest = Array(repeating: Double.infinity, count: size)

        // The use of i and j here considers each unique pair of bodies in the Component.
        for i in 0 ..< size - 1 {
            for j in i + 1 ..< size {

                // Distance between the two bodies.
                let distance =
                (bodies[i].position - bodies[j].position).length

                // Diameter is the max distance between any pair of objects.
                diameter = max(diameter, distance)

                // MinDistance is the minimum distance between any pair of objects.
                minDistance = min(minDistance, distance)

                totalDistance += distance
                pairs += 1

                nearest[i] = min(nearest[i], distance)
                nearest[j] = min(nearest[j], distance)
            }
        }

        return (
            diameter: diameter,
            minDistance: minDistance,
            meanDistance: totalDistance / Double(pairs),
            meanNND: nearest.reduce(0.0, +) / Double(size)
        )
    }
}


extension Component {

    /// Shortest distance between a member and a nonmember.
    ///
    func isolation(from allBodies: [AstroBody]) -> Double? {

        let names = Set(bodies.map { $0.name })

        let outsiders = allBodies.filter {
            !names.contains($0.name)
        }

        guard !outsiders.isEmpty else { return nil }

        var shortest = Double.infinity

        for member in bodies {
            for outsider in outsiders {

                let distance =
                (member.position - outsider.position).length

                shortest = min(shortest, distance)
            }
        }

        return shortest
    }
}



