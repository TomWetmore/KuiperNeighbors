//
//  main.swift
//  Clustering
//
//  Created by Thomas Wetmore on 14 December 2026.
//  Last changed on 15 December 2026.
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

// Set the heliocentric coordinates of the bodies for the current time.
bodies = bodies.map {
    var body = $0
    body.setHeliocentric(time: time)
    return body
}

// Create the balanced KD3Tree for the objects at their current positions.
guard let tree = balancedTree(objects: bodies) else {
    printLog("Could not create the balanced tree")
    exit(1)
}

// Get the nearest neighbors to all the AstroBodies.
let neighbors = tree.nearestNeighbors(objects: bodies)

let neighbors2 = tree.kNearestNeighbors(objects: bodies, k: 2)

var edges = zip(bodies, neighbors).map { (body, neighbor) in
    Edge(start: body, end: neighbor.object, distance: neighbor.distance) }

var edges2 = zip(bodies, neighbors2).flatMap { (body, neighbors) in
    neighbors.map { neighbor in
        Edge(start: body, end: neighbor.object, distance: neighbor.distance)
    }
}




edges.sort { $0.distance < $1.distance }
edges2.sort { $0.distance < $1.distance }


kruskal(edges: edges)

kruskal(edges: edges2)

print("goodbye")
