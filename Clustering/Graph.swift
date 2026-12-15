//
//  Graph.swift
//  Clustering
//
//  Created by Thomas Wetmore on 14 December 2026.
//  Last changed on 14 December 2026.
//

import Foundation
import KuiperLib

struct Edge {

    let start: AstroBody
    let end: AstroBody
    let distance: Double
}




func someKruskalStuff() {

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
}


struct UnionFind {
    private var parent: [Int]
    private var size: [Int]

    init(count: Int) {
        parent = Array(0..<count)
        size = Array(repeating: 1, count: count)
    }

    /// Return the representative of the group containing index.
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
