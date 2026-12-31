//
//  BodyTrajectory.swift
//  KuiperLib
//
//  Created by Thomas Wetmore on 31 December 2026.
//  Last changed on 31 December 2026.
//

import Foundation

/// BodyTrajectory provides KDPositioned. Therefore an [BodyTrajectory] can be used as
/// arguments to BruteForceDim
///
public struct BodyTrajectory: KDPositioned {

    let body: AstroBody
    let positions: [Vector]

    public let coordinates: [Double]

    public var name: String { body.name }

    public init(body: AstroBody, positions: [Vector]) {
        
        self.body = body
        self.positions = positions
        self.coordinates = positions.flatMap {
            [$0.x, $0.y, $0.z]
        }
    }
}

public func makeTrajectories(
    bodies: [AstroBody],
    times: [AstroTime]
) -> [BodyTrajectory] {

    precondition(!times.isEmpty)

    return bodies.map { body in

        var positions: [Vector] = []

        positions.reserveCapacity(times.count)

        for time in times {
            body.setHeliocentric(time: time)
            positions.append(body.position)
        }

        return BodyTrajectory(
            body: body,
            positions: positions
        )
    }
}

/// My "C-ification" of the previous function.
///
public func myMakeTrajectories(bodies: [AstroBody], times: [AstroTime]) -> [BodyTrajectory] {

    precondition(!times.isEmpty)

    var results: [BodyTrajectory] = []
    results.reserveCapacity(bodies.count)

    for body in bodies {

        var positions: [Vector] = []
        positions.reserveCapacity(times.count)

        for time in times {
            body.setHeliocentric(time: time)
            positions.append(body.position)
        }

        results.append(BodyTrajectory(body: body, positions: positions))
    }
    return results
}
