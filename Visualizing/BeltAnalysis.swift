//
//  BeltAnalysis.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 25 December 2026.
//  Last changed on 26 December 2026.
//

import SwiftUI
import KuiperLib

/// Controls for performing analyses on the selected bodies.
/// 
struct BeltAnalysisView: View {

    let bodies: BeltBodies
    let filter: BeltFilter

    var body: some View {

        VStack(alignment: .leading, spacing: 8) {

            Text("Analysis")
                .font(.headline)
            Button("Nearest Neighbors") {
                nearestNeighbors()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }

    /// Get the nearest neighbor statistics for the currently selected bodies in
    /// their current locations.
    ///
    func nearestNeighbors() {

        let filteredBodies = bodies.bodies.filter {
            filter.includes($0)
        }
        guard filteredBodies.count >= 2 else {
            print("Too few bodies to run nearest neighbors")
            return
        }
        // Create a balanced KD3Tree for fast nearest neighbor finding.
        guard let tree = balancedTree(objects: filteredBodies) else {
            print("Could not create the balanced tree")
            return
        }
        // Get the nearest neighbors and distances to the selected bodies.
        let neighbors = tree.nearestNeighbors(objects: filteredBodies)
        let (mean, median) = meanAndMedian(numbers: neighbors.map { $0.distance })

        print("Bodies: \(filteredBodies.count)")
        print("Tree visits: \(tree.visits)")
        print("Mean: \(mean) AU; median: \(median) AU")
    }
}
