//
//  AstroGroup.swift
//  KuiperLib
//
//  Created by Thomas Wetmore on 15 December 2026.
//  Last changed on 27 December 2026.
//

import Foundation

/// Group of AstroBodies assembled for some reason.
///
public struct AstroGroup {

    let bodies: [AstroBody]

    public init(bodies: [AstroBody]) {
        self.bodies = bodies
    }

    /// Return the number of bodies in this Component.
    public var size: Int {
        bodies.count
    }
}

extension AstroGroup {

    /// Compute internal distance statistics in AU.
    ///
    public func distanceStatistics() -> (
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


extension AstroGroup {

    /// Shortest distance between a member and a nonmember.
    ///
    public func isolation(from allBodies: [AstroBody]) -> Double? {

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



