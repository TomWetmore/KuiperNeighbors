//
//  BeltAnalysis.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 25 December 2026.
//  Last changed on 25 December 2026.
//

import SwiftUI

//struct BeltAnalysis: View {
//    var body: some View {
//        Text(/*@START_MENU_TOKEN@*/"Hello, World!"/*@END_MENU_TOKEN@*/)
//    }
//}
//
//#Preview {
//    BeltAnalysis()
//}


/// Controls for performing analyses on the selected bodies.
struct BeltAnalysisView: View {

    let nearestNeighbors: () -> Void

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
}


func nearestNeighbors() {
    
}
