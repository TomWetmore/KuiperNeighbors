//
//  BeltViewport.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 20 December 2026.
//  Last changed on 22 December 2026.
//

import SwiftUI
import KuiperLib

/// An orthographic viewing transformation for heliocentric coordinates.
///
struct BeltViewpoint {

    /// Viewing azimuth in radians (rotation around Z axis).
    var azimuth: Double = 0

    /// Viewing elevation in radians (rotation up from XY plane)
    var elevation: Double = 0

    /// Rotation matrix from heliocentric to viewing coordinates.
    private(set) var matrix = Matrix.identity

    /// Set the current orthographic viewpoint and create the rotation matrix.
    ///
    mutating func setViewpoint(azimuth: Double, elevation: Double) {

        self.azimuth = azimuth
        self.elevation = elevation
        matrix = Matrix.rotateX(angle: elevation) * Matrix.rotateZ(angle: azimuth)
    }

    /// Given heliocentric coordinates in AU, return their current two-dimensional
    /// orthographic projection in AU.
    ///
    func project(_ position: Vector) -> (x: Double, y: Double) {
        
        let transformed = matrix * position
        return (transformed.x, transformed.y)
    }
}

/// View for a two-slider, upper, and lower bound control.
///
struct BeltValueView: View {

    let heading: String
    let lowerBound: Double
    let upperBound: Double

    @Binding var value: Double

    var body: some View {

        VStack(alignment: .leading, spacing: 8) {

            Text(heading).font(.headline)
            HStack {
                TextField(heading, value: $value, format: .number).frame(width: 65)
                Slider(value: $value, in: lowerBound...upperBound)
            }
        }
        .padding()
    }
}

/// View holding the azimuth and elevataion controls.
///
struct BeltViewpointView: View {

    @Binding var viewpoint: BeltViewpoint

    private var azimuthBinding: Binding<Double> {
        Binding(
            get: {
                viewpoint.azimuth * 180 / .pi
            },
            set: { degrees in
                viewpoint.setViewpoint(
                    azimuth: degrees * .pi / 180,
                    elevation: viewpoint.elevation
                )
            }
        )
    }

    private var elevationBinding: Binding<Double> {
        Binding(
            get: {
                viewpoint.elevation * 180 / .pi
            },
            set: { degrees in
                viewpoint.setViewpoint(
                    azimuth: viewpoint.azimuth,
                    elevation: degrees * .pi / 180
                )
            }
        )
    }

    var body: some View {
        VStack {
            BeltValueView(
                heading: "Azimuth",
                lowerBound: 0, upperBound: 360,
                value: azimuthBinding
            )

            BeltValueView(
                heading: "Elevation",
                lowerBound: 0, upperBound: 90,
                value: elevationBinding
            )
        }
    }
}
