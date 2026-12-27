//
//  KuiperBeltWindow.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 17 December 2026.
//  Last changed on 26 December 2026.
//

import SwiftUI
import UniformTypeIdentifiers
import KuiperLib

struct KuiperBeltWindow: View {

    @State private var beltBodies: BeltBodies?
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

            // Middle part of the Window: the BeltCanvas and control panel.
            ZStack {
                Color(red: 0.025, green: 0.055, blue: 0.105)
                if let beltBodies {
                    HStack(spacing: 0) {

                        // Left side of middle part shows the body plot.
                        BeltCanvas(plot: beltBodies, rings: rings, filter: filter, viewpoint: viewpoint)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // Right side of the middle part shows the controls.
                        VStack(spacing: 0) {

                            BeltFilterView(filter: $filter)  // Orbital eleents filters
                            Divider()
                            BeltViewpointView(viewpoint: $viewpoint)  // Viewpoint conrols.
                            Divider()

                            BeltAnalysisView(bodies: beltBodies, filter: filter)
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
            if let beltBodies {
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
                    Text(beltBodies.file)
                    Spacer()
                    Text("\(beltBodies.bodies.filter { filter.includes($0) }.count) bodies")
                    Text(beltBodies.epoch + " UTC")
                        .font(.system(.callout, design: .monospaced))
                }
                .font(.callout.monospacedDigit())
                .padding()
            }
        }
        .frame(minWidth: 620, idealWidth: 850, minHeight: 500, idealHeight: 800)
        .onChange(of: years) { _, offset in
            do {
                try beltBodies?.update(years: offset)
            } catch {
                problem = String(describing: error)
            }
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.plainText]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                beltBodies = try BeltBodies(url: url)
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


