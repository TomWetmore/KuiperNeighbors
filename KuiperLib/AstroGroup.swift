//
//  AstroGroup.swift
//  KuiperLib
//
//  Created by Thomas Wetmore on 15 December 2026.
//  Last changed on 29 December 2026.
//

import Foundation

/// Group of AstroBodies assembled for some reason.
///
public struct AstroGroup {

    public let bodies: [AstroBody]

    public init(bodies: [AstroBody]) {
        self.bodies = bodies
    }

    /// Return the number of bodies in this Component.
    public var size: Int {
        bodies.count
    }
}

public struct AstroGroupStatistics {
    
    public let diameter: Double
    public let minDistance: Double
    public let meanDistance: Double
    public let meanNND: Double

    public var description: String {
        var string = ""
        string += diameter.format(5)
        return string
    }
}

extension AstroGroup {

    /// Compute internal distance statistics in AU.
    ///
    public func distanceStatistics() -> AstroGroupStatistics? {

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

        return AstroGroupStatistics(
            diameter: diameter,
            minDistance: minDistance,
            meanDistance: totalDistance / Double(pairs),
            meanNND: nearest.reduce(0.0, +) / Double(size))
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



extension AstroGroup {

    public func hasSameMembers(as other: AstroGroup) -> Bool {

        guard size == other.size else { return false }

        return Set(bodies.map { ObjectIdentifier($0) }) ==
        Set(other.bodies.map { ObjectIdentifier($0) })
    }
}
