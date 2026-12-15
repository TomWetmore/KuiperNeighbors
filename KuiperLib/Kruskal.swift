//
//  Kruskal.swift
//  KuiperLib
//
//  Created by Thomas Wetmore on 12/14/26.
//

import Foundation

// 1. Edge Representation
struct Edge: Comparable {
    let u: Int
    let v: Int
    let weight: Int

    static func < (lhs: Edge, rhs: Edge) -> Bool {
        return lhs.weight < rhs.weight
    }
}

// 2. Disjoint-Set (Union-Find) Data Structure
class DisjointSet {
    private var parent: [Int]
    private var rank: [Int]

    init(size: Int) {
        parent = Array(0..<size)
        rank = Array(repeating: 0, count: size)
    }

    // Find with path compression
    func find(_ x: Int) -> Int {
        if parent[x] != x {
            parent[x] = find(parent[x])
        }
        return parent[x]
    }

    // Union by rank; returns true if merged, false if already connected
    func union(_ x: Int, _ y: Int) -> Bool {
        let rootX = find(x)
        let rootY = find(y)

        if rootX == rootY { return false } // Cycle detected

        if rank[rootX] < rank[rootY] {
            parent[rootX] = rootY
        } else if rank[rootX] > rank[rootY] {
            parent[rootY] = rootX
        } else {
            parent[rootY] = rootX
            rank[rootX] += 1
        }
        return true
    }
}

// 3. Kruskal's Algorithm
func kruskalMST(vertices: Int, edges: [Edge]) -> (mst: [Edge], totalWeight: Int) {
    let sortedEdges = edges.sorted()
    let disjointSet = DisjointSet(size: vertices)

    var mst: [Edge] = []
    var totalWeight = 0

    for edge in sortedEdges {
        // Only add the edge if it doesn't form a cycle
        if disjointSet.union(edge.u, edge.v) {
            mst.append(edge)
            totalWeight += edge.weight

            // Stop early once we have V - 1 edges
            if mst.count == vertices - 1 {
                break
            }
        }
    }

    return (mst, totalWeight)
}

// MARK: - Example Usage
let edges = [
    Edge(u: 0, v: 1, weight: 4),
    Edge(u: 0, v: 2, weight: 4),
    Edge(u: 1, v: 2, weight: 2),
    Edge(u: 2, v: 3, weight: 3),
    Edge(u: 2, v: 5, weight: 2),
    Edge(u: 2, v: 4, weight: 4),
    Edge(u: 3, v: 4, weight: 3),
    Edge(u: 5, v: 4, weight: 3)
]

public func testKruskal() {
    let result = kruskalMST(vertices: 6, edges: edges)
    print("Total MST Weight: \(result.totalWeight)")
    for edge in result.mst {
        print("Edge: \(edge.u) - \(edge.v) (Weight: \(edge.weight))")
    }
}
