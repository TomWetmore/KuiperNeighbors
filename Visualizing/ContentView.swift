//
//  ContentView.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 17 December 2026.
//  Last changed on 17 December 2026.
//

import SwiftUI

import SwiftUI
import UniformTypeIdentifiers
import KuiperLib

struct ContentView: View {

    @State private var plot: BeltPlot?
    @State private var choosing = false
    @State private var problem = ""
    @State private var rings = true
    @State private var years = 0.0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Kuiper Belt").font(.title2.bold())
                Text("XY projection").foregroundStyle(.secondary)
                Spacer()
                Toggle("20 AU rings", isOn: $rings)
                Button("Open MPC file…") { choosing = true }
                    .keyboardShortcut("o")
                //Slider(value: $years, in: -500...500, step: 1)
            }
            .padding()

            ZStack {
                Color(red: 0.025, green: 0.055, blue: 0.105)
                if let plot {
                    BeltCanvas(plot: plot, rings: rings)
                } else {
                    Text("Open a Distant.txt catalog to plot the belt.")
                        .foregroundStyle(.white)
                }
            }

            if let plot {
                HStack {
                    Text(plot.file)
                    Spacer()
                    Text("\(plot.points.count) bodies")
                    Text(plot.epoch + " UTC")
                }
                .font(.callout.monospacedDigit())
                .padding()
            }
        }
        .frame(minWidth: 620, idealWidth: 850, minHeight: 500, idealHeight: 800)
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.plainText]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                plot = try BeltPlot(url: url)
            } catch {
                problem = String(describing: error)
            }
        }
        .alert("Could not load catalog", isPresented: Binding(
            get: { !problem.isEmpty }, set: { if !$0 { problem = "" } }
        )) { Button("OK") { problem = "" } } message: { Text(problem) }
    }
}

/// Compute positions once per file, independently of window resizing.
///
struct BeltPlot {
    
    let file: String
    let epoch: String
    let points: [CGPoint]  // Projected XY coordinates in AU.
    let radius: CGFloat

    init(url: URL) throws {

        let time = AstroTime.now()
        let bodies = try getMPCBodiesFrom(path: url.path)
        var positions = [CGPoint]()
        var farthest = 0.0  // Projected XY distance of the farthest body from the sun in AU.
        for var body in bodies {
            guard (25.0...65.0).contains(body.semimajorAxis),
                  body.inclination <= Double.pi / 2 else {
                continue
            }
            // Compute and set the heliocentric coordinates in AU.
            body.setHeliocentric(time: time)

            // Get the 3D heliocentric Vector position of the body.
            let p = body.position
            guard p.x.isFinite, p.y.isFinite else {
                throw CocoaError(.fileReadCorruptFile)
            }

            // Project the position onto the XY plane, keeping AU as the unit.
            positions.append(CGPoint(x: p.x, y: p.y))
            farthest = max(farthest, hypot(p.x, p.y))
        }
        guard !positions.isEmpty else {
            throw CocoaError(.fileReadCorruptFile)
        }

        file = url.lastPathComponent
        epoch = time.description
        points = positions
        // Round the plot radius up to a multiple of 10 AU,
        // with a minimum radius of 20 AU.
        radius = max(20, ceil(farthest / 10) * 10)
    }
}

/// Canvas View for the Kuiper Belt.
///
struct BeltCanvas: View {

    let plot: BeltPlot // The data for the View, primarily body locations.
    let rings: Bool  // Whether the AU circles should be drawn.

    var body: some View {
        Canvas { context, size in

            // The center of the Canvas in screen coordinates.
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            // Compute the number of screen points per AU.
            // Use the same scale for both axes to preserve the geometry.
            // Leave a 5 percent margin on either side of the shorter dimension.
            let scale = 0.45 * min(size.width, size.height) / plot.radius

            // Given the AU coordinates of a body, convert it to Canvas coordinates.
            func screen(_ p: CGPoint) -> CGPoint {
                CGPoint(x: center.x + scale * p.x, y: center.y - scale * p.y)
            }

            // Return the bounding rectangle of a circle with center p
            // and radius r expressed in Canvas coordinates.
            func circle(_ p: CGPoint, _ r: CGFloat) -> CGRect {
                CGRect(x: p.x - r, y: p.y - r, width: 2*r, height: 2*r)
            }

            // If AU rings are selected draw them around the center of the Canvas.
            if rings {
                for au in stride(from: 20, through: Int(plot.radius), by: 20) {
                    let r = CGFloat(au) * scale
                    context.stroke(Path(ellipseIn: circle(center, r)),
                                   with: .color(.white.opacity(0.22)), lineWidth: 0.7)
                    context.draw(Text("\(au) AU").font(.caption).foregroundColor(.gray),
                                 at: CGPoint(x: center.x, y: center.y - r - 9))
                }
            }

            // Create and render a path that holds all the bodies.
            var dots = Path()
            for p in plot.points {
                dots.addEllipse(in: circle(screen(p), 1.1))
            }
            context.fill(dots, with: .color(Color(red: 0.62, green: 0.86, blue: 1)))
            context.fill(Path(ellipseIn: circle(center, 5)), with: .color(.yellow))
        }
    }
}
