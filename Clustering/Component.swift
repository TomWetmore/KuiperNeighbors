//
//  Component.swift
//  Clustering
//
//  Created by Thomas Wetmore on 15 December 2026.
//  Last changed on 15 December 2026.
//

import Foundation
import KuiperLib

/// Group of AstroBodies assembled for some purpose.
///
struct Component {

    let bodies: [AstroBody]

    var size: Int {
        bodies.count
    }
}

/// Return the Components found in a UnionFind object.
///
func getComponents(bodies: [AstroBody],
                   groups: inout UnionFind) -> [Component] {

    var bodiesByRoot: [Int: [AstroBody]] = [:]

    for index in bodies.indices {
        let root = groups.find(index)
        bodiesByRoot[root, default: []].append(bodies[index])
    }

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

        for i in 0 ..< size - 1 {
            for j in i + 1 ..< size {

                let distance =
                (bodies[i].position - bodies[j].position).length

                diameter = max(diameter, distance)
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


//for component in components where component.size < 100 {
//
//    guard let stats = component.distanceStatistics(),
//          let isolation = component.isolation(from: bodies)
//            else { continue }
//
//    printLog("""
//        Size: \(component.size) \
//        Diameter: \(stats.diameter.format(4)) \
//        Min: \(stats.minDistance.format(4)) \
//        Mean: \(stats.meanDistance.format(4)) \
//        MeanNND: \(stats.meanNND.format(4)) \
//        Isolation: \(isolation.format(4))
//        """)
//}
