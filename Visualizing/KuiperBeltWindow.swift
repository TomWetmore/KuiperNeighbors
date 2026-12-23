//
//  ContentView.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 17 December 2026.
//  Last changed on 21 December 2026.
//

/*
 - BeltBodies: Array of AstroBodies and their heliocentric coordinates.
 - BeltViewpoint: Transforms those positions into two-dimensional viewing coordinates.
 - BeltCanvas: Converts viewing coordinates into screen coordinates and draws them.
 */

import SwiftUI
import UniformTypeIdentifiers
import KuiperLib

struct KuiperBeltWindow: View {

    @State private var plot: BeltBodies?
    @State private var choosing = false
    @State private var problem = ""
    @State private var rings = true
    @State private var years = 0.0

    @State private var filter = BeltFilter()
    @State private var viewpoint = BeltViewpoint()


    var body: some View {

        VStack(spacing: 0) {

            // Top bar of the Window.
            HStack {
                Text("Kuiper Belt").font(.title2.bold())
                Text("Orthographic projection").foregroundStyle(.secondary)
                Spacer()
                Toggle("20 AU rings", isOn: $rings)
                Button("Open MPC file…") { choosing = true }
                    .keyboardShortcut("o")
            }
            .padding()

            // Middle part of the Window: the plot and controls.
            ZStack {
                Color(red: 0.025, green: 0.055, blue: 0.105)
                if let plot {
                    HStack(spacing: 0) {

                        // Left side of middle part shows the body plot.
                        BeltCanvas(plot: plot, rings: rings, filter: filter, viewpoint: viewpoint)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // Right side of the middle part shows the controls.
                        VStack(spacing: 0) {

                            BeltFilterView(filter: $filter)  // Orbital eleents filters
                            Divider()
                            BeltViewpointView(viewpoint: $viewpoint)  // Viewpoint conrols.
                            Spacer()

                        }
                        .frame(width: 300)
                        .background(.regularMaterial)
                    }
                } else {
                    Text("Open a Distant.txt catalog to plot the belt.")
                        .foregroundStyle(.white)
                }
            }

            // Bottom bar of the window.
            if let plot {
                HStack {
                    Text("−500")
                    Slider(value: $years, in: -500...500, step: 1)
                        .accessibilityLabel("Years from catalog opening")
                    Text("+500")
                    Text("\(Int(years)) yr")
                        .monospacedDigit()
                        .frame(width: 75, alignment: .trailing)
                    Button("Reset") { years = 0 }
                        .disabled(years == 0)
                }
                .padding([.horizontal, .top])

                HStack {
                    Text(plot.file)
                    Spacer()
                    Text("\(plot.bodies.filter { filter.includes($0) }.count) bodies")
                    Text(plot.epoch + " UTC")
                        .font(.system(.callout, design: .monospaced))
                }
                .font(.callout.monospacedDigit())
                .padding()
            }
        }
        .frame(minWidth: 620, idealWidth: 850, minHeight: 500, idealHeight: 800)
        .onChange(of: years) { _, offset in
            do {
                try plot?.update(years: offset)
            } catch {
                problem = String(describing: error)
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.plainText]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                plot = try BeltBodies(url: url)
                years = 0
            } catch {
                problem = String(describing: error)
            }
        }
        .alert("Could not plot catalog", isPresented: Binding(
            get: { !problem.isEmpty }, set: { if !$0 { problem = "" } }
        )) { Button("OK") { problem = "" } } message: { Text(problem) }
    }
}

/// Array of AstroBodies available for display on the KuiperBeltWindow.
///
struct BeltBodies {

    let file: String  // Last component of the URL path
    let radius: CGFloat  // Radius of the display area in AU.
    let bodies: [AstroBody]  // The AstroBodies.
    private let initialTime: Date  // Initial time (when the proram started).

    private(set) var epoch = ""
    private(set) var points = [Vector]()  // Heliocentric XYZ coordinates in AU.

    let plutoIndex: Int?  // Pluto's index in the Array of AstroBodies.

    /// Read the AstroBodies from the MPC file. Gather a couple stats. Compute and assign
    /// the starting heliocentric coordinates of the bodies.
    ///
    init(url: URL) throws {

        file = url.lastPathComponent
        initialTime = Date()
        bodies = try getMPCBodiesFrom(path: url.path)

        // Keep track of Pluto.
        plutoIndex = bodies.firstIndex {
            $0.name == "(134340) Pluto"
        }

        // Find the furthest aphelion. Use that distance to
        // fit the orbits so moving the slider never changes the scale.
        let distances = bodies.map {
            $0.semimajorAxis * (1 + $0.eccentricity)
        }
        guard let farthest = distances.max(), farthest.isFinite else {
            throw CocoaError(.fileReadCorruptFile)
        }
        //radius = max(20, ceil(farthest / 10) * 10)
        radius = 100  // TODO Temp fix for bad body.
        try update(years: 0)
    }

    /// Update the heliocentric coordintes of the AstroBodies for time passed in.
    ///
    mutating func update(years: Double) throws {

        // Calendar handles dates before the Modified Julian Date origin in 1858.
        let date = initialTime.addingTimeInterval(years * 365.25 * 86400)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let time = AstroTime(year: c.year!, month: c.month!, day: c.day!,
                             hour: c.hour!, minute: c.minute!, second: Double(c.second!))
        var positions = [Vector]()
        positions.reserveCapacity(bodies.count)

        for var body in bodies {
            // Compute and set the heliocentric coordinates of an AstroBody.
            body.setHeliocentric(time: time)

            // Get the 3D heliocentric Vector position of the body.
            let p = body.position
            guard p.x.isFinite, p.y.isFinite, p.z.isFinite else {
                throw CocoaError(.fileReadCorruptFile)
            }

            // Save the full heliocentric position in AU.
            positions.append(p)
        }
        epoch = time.description
        points = positions
    }
}

/// Canvas View for the Kuiper Belt.
///
struct BeltCanvas: View {

    let plot: BeltBodies // The data for the View, primarily body locations.
    let rings: Bool  // Whether the AU circles are drawn.
    let filter: BeltFilter  // Current OrbitalElementsFilter.
    let viewpoint: BeltViewpoint  // View port.

    var body: some View {
        Canvas { context, size in

            // Canvas center in view coordinates.
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            // Screen points per AU.
            let scale = 0.475 * min(size.width, size.height) / plot.radius

            // Convert XYZ AU coordinates to XY Canvas coordinates.
            func screen(_ p: Vector) -> CGPoint {
                let projected = viewpoint.project(p)

                return CGPoint(
                    x: center.x + scale * projected.x,
                    y: center.y - scale * projected.y
                )
            }

            // Bounding rectangle of circle with center p and radius r in view coordinates.
            func circle(_ p: CGPoint, _ r: CGFloat) -> CGRect {
                CGRect(x: p.x - r, y: p.y - r, width: 2*r, height: 2*r)
            }

            // Draw AU rings if they are selected.
            if rings {
                for au in stride(from: 20, through: Int(plot.radius), by: 20) {
                    let r = CGFloat(au) * scale
                    context.stroke(Path(ellipseIn: circle(center, r)),
                                   with: .color(.white.opacity(0.44)), lineWidth: 0.7)
                    context.draw(Text("\(au) AU").font(.caption).foregroundColor(.gray),
                                 at: CGPoint(x: center.x, y: center.y - r - 9))
                }
            }

            // Create and render a Path that holds all the bodies.
            var dots = Path()
            for (body, point) in zip(plot.bodies, plot.points) {
                guard filter.includes(body) else {
                    continue
                }
                dots.addEllipse(in: circle(screen(point), 1.1))
            }

            context.fill(dots, with: .color(Color(red: 0.62, green: 0.86, blue: 1)))
            context.fill(Path(ellipseIn: circle(center, 5)), with: .color(.yellow))

            // Draw Pluto in orange.
            if let index = plot.plutoIndex {
                let p = screen(plot.points[index])
                context.fill(Path(ellipseIn: circle(p, 2)), with: .color(.orange))
            }
        }
    }
}
