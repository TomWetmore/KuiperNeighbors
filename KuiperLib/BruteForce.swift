//
//  BruteForce.swift
//  KuiperNearestNeighbors
//
//  Created by Thomas Wetmore on 24 January 2025.
//  Last changed on 8 December 2026.
//

import Foundation

/// Find nearest neighbors and distances using the brute force n-squared algorithm. Used to
/// validate the KD3Tree algorithm. Requires bodies to have Positions.
///
public func bruteForce<Object: Positioned>(objects: [Object], visits: inout Int)
-> [(body: Object, distance: Double)] {

    var neighbors = [(body: Object, distance: Double)]()
    visits = 0  // Number of visits to find neighbors.

    for target in objects {

        var nearestDistance = Double.infinity
        var nearestBody: Object? = nil
        for candidate in objects {
            if target.name != candidate.name {
                visits += 1
                let distance = (target.position - candidate.position).length
                if distance < nearestDistance {
                    nearestBody = candidate
                    nearestDistance = distance
                }
            }
        }
        neighbors.append((body: nearestBody!, distance: nearestDistance))
    }
    return neighbors
}

/// Find nearest neighbors and distances using the brute force n-squared algorithm. Used to
/// validate the KD3Tree algorithm. Requires bodies to have Positions.
///
//public func bruteForce(points: [Point], visits: inout Int) -> [(body: Object)]
//(neighbors: [Point], distances: [Double]) {
//
//    var nearPoints = [Point]() // Nearest neighbors.
//    var distances = [Double]()  // Distances to neighbors.
//    visits = 0  // Number of visits to find neighbors.
//
//    for target in points {
//
//        var nearestDistance = Double.infinity
//        var nearestPoint: Point? = nil
//        for candidate in points {
//            if target != candidate {
//                visits += 1
//                let distance = (target - candidate).length
//                if distance < nearestDistance {
//                    nearestPoint = candidate
//                    nearestDistance = distance
//                }
//            }
//        }
//        nearPoints.append(nearestPoint!)
//        distances.append(nearestDistance)
//    }
//    return (nearPoints, distances)
//}


/// Find the k nearest neighbors and distances using the brute force n-squared
/// algorithm. This is the object version.
///
public func bruteForceKNearestNeighbors<Object: Positioned>(objects: [Object], k: Int,
                                                            visits: inout Int)
        -> [[(Object, Double)]] {

    var results: [[(Object, Double)]] = []
    visits = 0
            
    for target in objects {

        let queue = KD3QueueX<Object>(size: k)
        for candidate in objects {
            if target.name != candidate.name {
                visits += 1
                queue.insert(
                    object: candidate,
                    distance: (target.position - candidate.position).length
                )
            }
        }
        let neighbors = queue.elements.map { neighbor in
            (object: neighbor.object, distance: neighbor.distance)
        }
        results.append(neighbors)
    }
    return results
}

/// Ordered queue of objects and distances.
///
final class KD3QueueX<Object: Positioned>: CustomStringConvertible {

    /// An object and its distance from the target.
    struct Neighbor {

        let object: Object
        let distance: Double
    }

    /// Neighbors sorted from nearest to farthest.
    private(set) var elements: [Neighbor] = []

    /// Maximum number of neighbors to keep.
    private let maxSize: Int

    init(size: Int) {

        precondition(size >= 0, "Queue size must be nonnegative.")
        maxSize = size
    }

    /// True when the queue contains its maximum number of neighbors.
    var full: Bool {
        elements.count == maxSize
    }

    /// The farthest distance currently retained, or infinity until the queue is full.
    var maxDistance: Double {
        guard full else { return .infinity }
        return elements.last?.distance ?? .infinity
    }

    /// Return a string describing this queue.
    var description: String {
        let distances = elements.map { $0.distance.format(3) }
        return "[" + distances.joined(separator: ", ") + "]"
    }

    /// Insert a new Object in this queue if its distance is small enough or
    /// there is room.
    ///
    func insert(object: Object, distance: Double) {

        guard maxSize > 0 else { return }

        // Find the first element whose distance is not less than the new distance.
        var low = 0
        var high = elements.count
        while low < high {
            let mid = (low + high) / 2
            if elements[mid].distance < distance {
                low = mid + 1
            } else {
                high = mid
            }
        }

        // If full, discard a new element that belongs after every retained neighbor.
        if full && low == elements.count { return }

        elements.insert(Neighbor(object: object, distance: distance), at: low)
        if elements.count > maxSize {
            elements.removeLast()
        }
    }
}

