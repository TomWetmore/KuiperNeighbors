//
//  Graph.swift
//  Clustering
//
//  Created by Thomas Wetmore on 14 December 2026.
//  Last changed on 27 December 2026.
//

import Foundation
import KuiperLib

struct Edge {

    let start: AstroBody
    let end: AstroBody
    let distance: Double
}


/// Kruskal's algorithm.
///
/// The for edge in the edges loop is the core of Kruskal's algorithm. The edges are sorted by
/// distance as needed by the algorithm.
/// 
/// For each edge, groups.union(start, end) checks whether the endpoints are in separate components.
/// If they are, it merges the components and you keep the edge. If they’re already connected,
/// keeping the edge would create a cycle, so you skip it.
///
/// The code after that loop counts component sizes and prints the histogram. With your
/// current nearest-neighbor edge list, the algorithm computes a minimum spanning forest
/// of that graph. Kruskal can only use the edges you give it, so connections between those
/// 2,077 components would require additional candidate edges.


func kruskal(edges: [Edge]) {

    // Create a dictionary to look up bodies by name and returns Int index offset.
    let indexByName = Dictionary(uniqueKeysWithValues:
                                    bodies.enumerated().map { ($0.element.name, $0.offset) }
    )

    var groups = UnionFind(count: bodies.count)
    var forest: [Edge] = []
    var componentCount = bodies.count

    for edge in edges {
        let start = indexByName[edge.start.name]!
        let end = indexByName[edge.end.name]!

        if groups.union(start, end) {
            forest.append(edge)
            componentCount -= 1
        }
    }

    printLog("Kept \(forest.count) edges in \(componentCount) components.")

    var sizesByRoot: [Int: Int] = [:]

    for index in bodies.indices {
        let root = groups.find(index)
        sizesByRoot[root, default: 0] += 1
    }

    var componentsBySize: [Int: Int] = [:]

    for size in sizesByRoot.values {
        componentsBySize[size, default: 0] += 1
    }

    for (size, count) in componentsBySize.sorted(by: { $0.key < $1.key }) {
        printLog("\(count) components of size \(size)")
    }

    // OKAY, TIME TO GET STATISTICS.

    // 1. Get the Components
    let components = getComponents(bodies: bodies, groups: &groups)

    for component in components where component.size < 100 {

        guard let stats = component.distanceStatistics(),
              let isolation = component.isolation(from: bodies)
                else { continue }

        printLog("""
        Size: \(component.size) \
        Diameter: \(stats.diameter.format(4)) \
        Min: \(stats.minDistance.format(4)) \
        Mean: \(stats.meanDistance.format(4)) \
        MeanNND: \(stats.meanNND.format(4)) \
        Isolation: \(isolation.format(4))
        """)
    }
}

/// UnionFind tracks which bodies are connected as you process edges. Each body starts in
/// its own group, with its parent index pointing to itself.
///
/// find(i) follows parent indices until it reaches a root, the representative of the group.
/// It also points the entries it visited directly at that root, so future lookups take fewer
/// steps.
///
/// union(i, j) finds both roots. If they’re different, it attaches the smaller group’s root
/// to the larger group’s root and returns true. If they’re the same, it returns false because
/// the bodies are already connected.
///
/// In the Kruskal loop, true means keep the edge. For example, once A → B has joined A and B,
/// B → A finds the same root for both bodies and gets skipped. The parent indices track group
/// membership, while your forest array holds the actual edges.

struct UnionFind {

    private var parent: [Int]  // Array of integers from 0 to count - 1.
    private var size: [Int]  // Array of integers.

    /// Create a UnionFind.
    ///
    init(count: Int) {

        // Array where bodies point to their parents, initialized to all bodies pointing
        // to themselves.
        parent = Array(0..<count)  // Array of integers, 0 to count - 1.
        size = Array(repeating: 1, count: count)  // Array of count 1's
    }

    /// Return the representative of the group containing index.
    ///
    mutating func find(_ index: Int) -> Int {

        var root = index
        while parent[root] != root {
            root = parent[root]
        }

        // Point each visited member directly at the root.
        var current = index
        while current != root {
            let next = parent[current]
            parent[current] = root
            current = next
        }

        return root
    }

    /// Merge the two groups. Return true if they were separate.
    @discardableResult
    mutating func union(_ first: Int, _ second: Int) -> Bool {
        var firstRoot = find(first)
        var secondRoot = find(second)

        guard firstRoot != secondRoot else { return false }

        // Attach the smaller group to the larger one.
        if size[firstRoot] < size[secondRoot] {
            swap(&firstRoot, &secondRoot)
        }

        parent[secondRoot] = firstRoot
        size[firstRoot] += size[secondRoot]
        return true
    }
}

/// Return the Components found in a UnionFind object.
///
func getComponents(bodies: [AstroBody],
                   groups: inout UnionFind) -> [AstroGroup] {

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
        AstroGroup(bodies: $0)
    }.sorted {
        $0.size > $1.size
    }
}
