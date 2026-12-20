//
//  BeltFilter.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 19 December 2026.
//  Last changed on 19 December 2026.
//

import SwiftUI
import KuiperLib

struct BeltFilter {
    var minSemimajorAxis: Double = 5
    var maxSemimajorAxis: Double = 100

    var minEccentricity: Double = 0
    var maxEccentricity: Double = 1.01 // Catch low e hyperbolics

    var minInclination: Double = 0
    var maxInclination: Double = degreesToRadians(180)

    func includes(_ body: AstroBody) -> Bool {

        let a = body.semimajorAxis
        if a < minSemimajorAxis || a > maxSemimajorAxis { return false }

        let e = body.eccentricity
        if e < minEccentricity || e > maxEccentricity { return false }

        let i = body.inclination
        return i >= minInclination && i <= maxInclination
    }
}

struct BeltFilterView: View {

    @Binding var filter: BeltFilter

    var body: some View {
        VStack {

            BeltRangeView(
                heading: "Semimajor Axis (AU)",
                lowerBound: 0,
                upperBound: 150,
                minimum: $filter.minSemimajorAxis,
                maximum: $filter.maxSemimajorAxis
            )

            BeltRangeView(
                heading: "Eccentricity",
                lowerBound: 0,
                upperBound: 1.01,
                minimum: $filter.minEccentricity,
                maximum: $filter.maxEccentricity
            )

            BeltRangeView(
                heading: "Inclination",
                lowerBound: 0,
                upperBound: .pi,
                minimum: $filter.minInclination,
                maximum: $filter.maxInclination
            )

            Spacer()
        }
    }
}

struct BeltRangeView: View {

    let heading: String
    let lowerBound: Double
    let upperBound: Double

    @Binding var minimum: Double
    @Binding var maximum: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {

            Text(heading)
                .font(.headline)

            HStack {
                Text("Minimum")

                TextField("Minimum", value: $minimum, format: .number)
                    .frame(width: 65)

                Slider(value: $minimum, in: lowerBound...maximum)
            }

            HStack {
                Text("Maximum")

                TextField("Maximum", value: $maximum, format: .number)
                    .frame(width: 65)

                Slider(value: $maximum, in: minimum...upperBound)
            }
        }
        .padding()
    }
}


////////// TEST CODE

struct BeltFilterTestView: View {

    @State private var filter = BeltFilter()

    var body: some View {
        HStack {
            BeltFilterView(filter: $filter)
                .frame(width: 300)

            VStack(alignment: .leading) {
                Text("Current Filter Values")
                    .font(.headline)

                Text("Semimajor axis: \(filter.minSemimajorAxis) – \(filter.maxSemimajorAxis)")
                Text("Eccentricity: \(filter.minEccentricity) – \(filter.maxEccentricity)")
                Text("Inclination: \(filter.minInclination) – \(filter.maxInclination)")
            }
            .padding()
        }
    }
}


#Preview {
    BeltFilterTestView()
        .frame(width: 750, height: 450)
}
