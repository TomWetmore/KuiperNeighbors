//
//  BeltBodies.swift
//  Visualizing
//
//  Created by Thomas Wetmore on 25 December 2026.
//  Last changed on 26 December 2026.
//

import Foundation
import KuiperLib

/// Array of AstroBodies available for display on the KuiperBeltWindow.
///
struct BeltBodies {

    let file: String  // Last component of the URL path
    let radius: CGFloat  // Radius of the display area in AU.
    let bodies: [AstroBody]  // The AstroBodies: reference semantics.
    private let initialTime: Date  // Initial time (when the proram started).

    private(set) var epoch = ""
    private(set) var points = [Vector]()  // Heliocentric coordinates: value semantics.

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

        // Find the furthest aphelion; use that distance to
        // fit the orbits so moving the slider never changes the scale.
        let distances = bodies.map {
            $0.semimajorAxis * (1 + $0.eccentricity)
        }
        guard let farthest = distances.max(), farthest.isFinite else {
            throw CocoaError(.fileReadCorruptFile)
        }
        // INFO -- SHOW THE FARTHEST APHELION -- REMOVE
        print("Farthest aphelion: \(farthest)")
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

        for body in bodies { // Reference semantics.

            // Get the heliocentric coordinates of an AstroBody.
            body.setHeliocentric(time: time)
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

