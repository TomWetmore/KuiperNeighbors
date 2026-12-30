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
            Button("Tight Groups") {
                result = AnalysisResult(text: closestGroups())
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

extension BeltAnalysisView {

    /// Find close groups of AstroBodies.
    ///
    func closestGroups() -> String {

        var result = ""
        let start = Date()

        // Filter the bodies based on the current element filter parameters.
        let filteredBodies = bodies.bodies.filter {
            filter.includes($0)
        }
        let filterTime = Date()
        guard filteredBodies.count >= 6 else {
            return "Too few bodies to find five nearest neighbors"
        }

        // Create a balanced KD3Tree from those bodies for fast nearest neighbor finding.
        guard let tree = balancedTree(objects: filteredBodies) else {
            return "Could not create the balanced tree"
        }
        let treeTime = Date()

        // Get the five nearest neighbors and distances for each body.
        let neighborSets = tree.kNearestNeighbors(objects: filteredBodies, k: 5)
        let searchTime = Date()


        // Create AstroGroups for each set of nearest neighbors.
        var groups = [AstroGroup]()

        for (body, set) in zip(filteredBodies, neighborSets) {
            
            var astroBodies = [AstroBody]()

            astroBodies.append(body)
            set.forEach { astroBodies.append($0.object) }

            groups.append(AstroGroup(bodies: astroBodies))
        }
        let groupTime = Date()

        // Eliminate groups with identical membership.
        var setOfSets = Set<Set<ObjectIdentifier>>()
        var uniqueGroups = [AstroGroup]()

        for group in groups {

            // Get group in set form.
            let members = Set(group.bodies.map { ObjectIdentifier($0) })

            // Insert membership and retain group if not previously encountered.
            if setOfSets.insert(members).inserted {
                uniqueGroups.append(group)
            }
        }
        let uniqueTime = Date()

        // Rank the groups based on distance properties
        var rankedGroups: [(group: AstroGroup, stats: AstroGroupStatistics)] = []
        for group in uniqueGroups {
            if let stats = group.distanceStatistics() {
                rankedGroups.append((group: group, stats: stats))
            }
        }
        // Sort them by diameter (other ways should be considered).
        rankedGroups.sort {
            $0.stats.diameter < $1.stats.diameter
        }
        let rankedTime = Date()

        // Show the results.
        result += "Original bodies: \(bodies.bodies.count)\n"
        result += "Filtered bodies: \(filteredBodies.count)\n"
        result += "Unique groups: \(uniqueGroups.count)\n"
        result += "Duplicates: \(groups.count - uniqueGroups.count)\n"

        result += "Filter bodies: \(filterTime.timeIntervalSince(start)) sec \n"
        result += "Tree construction: \(treeTime.timeIntervalSince(filterTime)) sec\n"
        result += "Neighbor searches: \(searchTime.timeIntervalSince(treeTime)) sec\n"
        result += "Group construction: \(groupTime.timeIntervalSince(searchTime)) sec\n"
        result += "Unique groups: \(uniqueTime.timeIntervalSince(groupTime)) sec\n"
        result += "Ranked groups: \(rankedTime.timeIntervalSince(uniqueTime)) sec\n"
        result += "Top ten: "

        // Show top ten by their ordering:
        for i in 0...9 {
            result += rankedGroups[i].stats.description + " "
        }
        return result
    }
}
