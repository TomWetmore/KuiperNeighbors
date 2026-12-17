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
                Slider(value: $years, in: -500...500, step: 1)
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
    let points: [CGPoint]  // Still in AU
    let radius: CGFloat

    init(url: URL) throws {
        // The library reader assumes fixed columns and a valid century code.
        let text = try String(contentsOf: url, encoding: .utf8)
        for line in text.split(whereSeparator: { $0.isNewline }) {
            let bytes = line.utf8
            guard bytes.count >= 194, bytes.allSatisfy({ $0 < 128 }),
                  (73...75).contains(bytes[bytes.index(bytes.startIndex, offsetBy: 20)])
                    else { throw CocoaError(.fileReadCorruptFile) }
        }

        let time = AstroTime.now() + (-1000.0)
        let bodies = try getMPCBodiesFrom(path: url.path)
        var positions = [CGPoint]()
        var farthest = 0.0
        for var body in bodies {
            guard (25.0...65.0).contains(body.semimajorAxis),
                  body.inclination <= Double.pi / 2 else { continue }
            body.setHeliocentric(time: time)
            let p = body.position
            guard p.x.isFinite, p.y.isFinite else { throw CocoaError(.fileReadCorruptFile) }
            positions.append(CGPoint(x: p.x, y: p.y))
            farthest = max(farthest, hypot(p.x, p.y))
        }
        guard !positions.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
        file = url.lastPathComponent
        epoch = time.description
        points = positions
        radius = max(20, ceil(farthest / 10) * 10)
    }
}

struct BeltCanvas: View {
    let plot: BeltPlot
    let rings: Bool

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            // One scale for both axes keeps circles circular.
            let scale = 0.45 * min(size.width, size.height) / plot.radius

            func screen(_ p: CGPoint) -> CGPoint {
                CGPoint(x: center.x + scale * p.x, y: center.y - scale * p.y)
            }

            func circle(_ p: CGPoint, _ r: CGFloat) -> CGRect {
                CGRect(x: p.x - r, y: p.y - r, width: 2*r, height: 2*r)
            }

            if rings {
                for au in stride(from: 20, through: Int(plot.radius), by: 20) {
                    let r = CGFloat(au) * scale
                    context.stroke(Path(ellipseIn: circle(center, r)),
                                   with: .color(.white.opacity(0.22)), lineWidth: 0.7)
                    context.draw(Text("\(au) AU").font(.caption).foregroundColor(.gray),
                                 at: CGPoint(x: center.x, y: center.y - r - 9))
                }
            }

            var dots = Path()
            for p in plot.points {
                dots.addEllipse(in: circle(screen(p), 1.1))
            }
            context.fill(dots, with: .color(Color(red: 0.62, green: 0.86, blue: 1)))
            context.fill(Path(ellipseIn: circle(center, 5)), with: .color(.yellow))
        }
    }
}
