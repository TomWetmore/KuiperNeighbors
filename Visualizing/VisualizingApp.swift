//
//  VisualizingApp.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 12/17/26.
//

import SwiftUI

@main
struct VisualizingApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}


/*
With Kuiper you'll have an opportunity to explore:
 - Canvas and GraphicsContext
 - GeometryReader
 - CGPoint, CGSize and CGRect
 - Coordinate transformations
 - Mouse interaction and gestures
 - Animation
 - Interactive scientific visualization
 And, of course, much of the SwiftUI experience you acquired with DeadEnds will come back to you.
 My suggested progression

 First milestone — Get something on the screen.
 - Add a macOS SwiftUI application target named Visualizing.
 - Link it to KuiperLib.
 - Read the MPC file.
 - Display the entire Kuiper Belt as points in an XY projection, with the Sun at the center.

 Second milestone — Explore components.
 - Move the generally useful clustering code into KuiperLib.
 - Provide a sidebar of components.
 - Display individual components, automatically centered and scaled.

 Third milestone — Explore geometry.
 - Rotation about arbitrary axes.
 - Magnification and translation.
 - Display of edges, distances and names.

 Fourth milestone — Bring in time.
 - A slider controlling the epoch.
 - Forward and backward animation.
 - Observation of the formation and dissolution of clusters.
 
 I would resist the temptation to design the whole application ahead of time. Your incremental approach has served you very well throughout this project.

 And I must admit that the prospect of watching 7,380 Kuiper Belt objects moving along their orbits, with their nearest-neighbor relationships changing before your eyes, is rather appealing!
 */
