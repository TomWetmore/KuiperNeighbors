//
//  BeltAnalysis.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 25 December 2026.
//  Last changed on 27 December 2026.
//

import SwiftUI
import KuiperLib

/// Controls for performing analyses on the selected bodies.
/// 
struct BeltAnalysisView: View {

    @State private var result: AnalysisResult?

    let bodies: BeltBodies
    let filter: BeltFilter

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Analysis")
                .font(.headline)

            Button("Nearest Neighbors") {
                result = AnalysisResult(text: nearestNeighbors())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .sheet(item: $result) { analysis in
            VStack(alignment: .leading, spacing: 16) {
                Text("Analysis Results")
                    .font(.headline)

                ScrollView {
                    Text(analysis.text)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button("Close") {
                    result = nil
                }
            }
            .padding()
            .frame(minWidth: 400, minHeight: 250)
        }
    }

    /// Get the nearest neighbor statistics for the currently selected bodies in
    /// their current locations.
    ///
    func nearestNeighbors() -> String {

        var results = ""

        let filteredBodies = bodies.bodies.filter {
            filter.includes($0)
        }
        guard filteredBodies.count >= 2 else {
            return "Too few bodies to run nearest neighbors"
        }
        // Create a balanced KD3Tree for fast nearest neighbor finding.
        guard let tree = balancedTree(objects: filteredBodies) else {
            return "Could not create the balanced tree"
        }
        // Get the nearest neighbors and distances to the selected bodies.
        let neighbors = tree.nearestNeighbors(objects: filteredBodies)
        let (mean, median) = meanAndMedian(numbers: neighbors.map { $0.distance })

        results += "Bodies: \(filteredBodies.count)\n"
        results += "Neighbors: \(neighbors.count)\n"
        results += "Tree visits: \(tree.visits)\n"
        results += "Mean: \(mean.format(5)) AU\n"
        results += "Median: \(median.format(5)) AU\n"

        return results
    }
}


struct AnalysisResult: Identifiable {
    let id = UUID()
    let text: String
}
