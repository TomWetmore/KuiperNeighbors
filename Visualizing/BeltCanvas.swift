//
//  BeltCanvas.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 25 December 2026.
//  Last changed on 26 December 2026.
//

import SwiftUI
import KuiperLib

/// Canvas View for the Kuiper Belt. Displays the currently filtered bodies using an
/// orthographic projection at specific points in time.
///
struct BeltCanvas: View {

    let plot: BeltBodies // The data for the View, primarily body locations.
    let rings: Bool  // Whether AU circles are drawn.
    let filter: BeltFilter  // Current orbital elements filter.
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

