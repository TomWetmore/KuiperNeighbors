//
//  AstroBody.swift
//
//  Created by Thomas Wetmore on 21 August 2014.
//  Last changed on 22 November 2026.
//

import Darwin // For math functions.

///  Heliocentric gravitational constant in years and AU.
let hgc_year_au = heliocentricGravitationalConstant*pow(secondsPerYear, 2.0)/pow(astronomicalUnit, 3.0);

/// AstroBodies represent objects in the Solar System that orbit the sun. They can be used in
/// different contexts, so not all properties need be set in all applications.
///
public struct AstroBody: CustomStringConvertible, Positioned, Equatable, Hashable {

    public private(set) var id: Int

    // Intrisic properties.
    public private(set) var name: String             // Name of body. Must be unique.
    public private(set) var mass = 0.0               // Mass of body in kilograms, if used.
    public private(set) var radius = 0.0             // Radius of body in meters, if used.

    // Position and velocity Vectors.
    public private(set) var position = Vector.zero   // Heliocentric position in AU.
    public private(set) var velocity = Vector.zero   // Heliocentric velocity in AU/year.

    // Orbital elements.
    public private(set) var semimajorAxis = 0.0      // Semi-major axis in AU.
    public private(set) var eccentricity = 0.0       // Orbital eccentricity; dimensionless.
    public private(set) var inclination = 0.0        // Inclination from ecliptic in radians.
    public private(set) var longAscendingNode = 0.0  // Longitude of ascending node in radians.
    public private(set) var argPeriapsis = 0.0       // Argument of periapsis in radians.
    public private(set) var longPeriapsis = 0.0      // Longitude of periapsis in radians.
    public private(set) var epoch = AstroTime.now()  // Date and time of trueAnomalyAtEpoch.
    public private(set) var trueAnomalyAtEpoch = 0.0 // True anomaly in radians.

	public static func == (lhs: AstroBody, rhs: AstroBody) -> Bool {
		return lhs.name == rhs.name
	}

    /// Mean anomaly at epoch in radians; requires trueAnomalyAtEpoch and eccentricity.
    public var meanAnomalyAtEpoch: Double {
		trueToMeanAnomaly(trueAnomaly: trueAnomalyAtEpoch, eccentricity: eccentricity)
    }

    /// Argument of latitude in radians; requires trueAnamalyAtEpoch and argPeriapsis.
    public var argLatitude: Double {
        trueAnomalyAtEpoch + argPeriapsis
    }

    /// True longitude in radians; requires trueAnomaly, argPeriapsis, and longAscendingNode.
	public func trueLongitude(trueAnomaly: Double) -> Double {
        trueAnomaly + argPeriapsis + longAscendingNode
    }

    /// Apoapsis distance in AU; requires eccentricity and semimajorAxis.
    public var apoapsis: Double {
        (1 + eccentricity)*semimajorAxis
    }

    /// Periapsis distance in AU; requires eccentricity and semimajorAxis.
    public var periapsis: Double {
        (1 - eccentricity)*semimajorAxis
    }

    /// Semilatus rectum in AU; requires eccentricity and semimajorAxis.
	public var semilatusRectum: Double {
        (1 - eccentricity*eccentricity)*semimajorAxis
    }

    /// Orbital period in years; requires semimajorAxis, and hgc_year_au.
    public var period: Double {
        twoPi*sqrt(semimajorAxis*semimajorAxis*semimajorAxis/hgc_year_au)
    }

    /// Description of body.
    public var description: String {

        var buffer: String = ""
        buffer += "\(name)"
        buffer += " (\(id))"
        buffer += " smax:\(semimajorAxis.format(3))"
        buffer += " eccn:\(eccentricity.format(3))"
        buffer += " incl:\(inclination.format(3))"
        buffer += " anod:\(longAscendingNode.format(3))"
        buffer += " aper:\(argPeriapsis.format(3))"
        return buffer
    }

    /// Init AstroBody with intrinsic properties.
    ///
    init (name: String, mass: Double, radius: Double) {

        self.id = AstroBody.nextID
        self.name = name
        self.mass = mass
        self.radius = radius
    }

    /// Assumes AstroBodies have unique names.
    public func hash (into hasher: inout Hasher) {
        hasher.combine(name)
    }

    /// Set the orbital elements for this AstroBody.
    ///
	mutating func setElements(semimajorAxis: Double,
							  eccentricity: Double,
							  inclination: Double,
							  longAscendingNode: Double,
							  argPeriapsis: Double,
							  epoch: AstroTime,
							  trueAnomalyAtEpoch: Double) {

		self.semimajorAxis = semimajorAxis
		self.eccentricity = eccentricity
		self.inclination = inclination
		self.longAscendingNode = longAscendingNode
		self.argPeriapsis = argPeriapsis
		self.epoch = epoch
		self.trueAnomalyAtEpoch = trueAnomalyAtEpoch
	}

    /// Set the heliocentric coordinates of this body for a specific time. The orbital elements
	/// must be valid.
    ///
    public mutating func oldSetHeliocentric (time: AstroTime) {

        let a = semimajorAxis
        let e = eccentricity

        // Get time since epoch in years.
        let differenceInYears: Double = (time - epoch)/daysPerYear

        // Get mean anomaly since last periapsis passage.
        var meanAnomaly = meanAnomalyAtEpoch + twoPi*differenceInYears/period
        meanAnomaly = fmod(meanAnomaly, twoPi)
        if meanAnomaly < 0.0 {
            meanAnomaly += twoPi
        }

        // Get eccentric anomaly from mean anomaly.
        let eccentricAnomaly = meanToEccentricAnomaly(meanAnomaly: meanAnomaly, eccentricity: e)

        // Get perifocal coordinates.
        let p = a*(cos(eccentricAnomaly) - e)
        let q = a*sqrt(1.0 - e*e)*sin(eccentricAnomaly)

        // Get heliocentric coordinates.
        position = periToEclipticMatrix() * Vector(x: p, y: q, z: 0.0)
    }

    /// Return the rotation Matrix that converts an AstroBody's perifocal (pq) coordinates
	/// to heliocentric (ijk) coordinates. The body must have longAscendingNode, argPeriapsis,
    /// and inclination.
    ///
    func periToEclipticMatrix () -> Matrix {

        let cosAnod = cos(longAscendingNode)
        let sinAnod = sin(longAscendingNode)
        let cosAper = cos(argPeriapsis)
        let sinAper = sin(argPeriapsis)
        let cosIncl = cos(inclination)
        let sinIncl = sin(inclination)
        
        // Elements of the rotation matrix.
        let r11 = cosAnod*cosAper - sinAnod*sinAper*cosIncl
        let r12 = -cosAnod*sinAper - sinAnod*cosAper*cosIncl
        let r13 = sinAnod*sinIncl
        let r21 = sinAnod*cosAper + cosAnod*sinAper*cosIncl
        let r22 = -sinAnod*sinAper + cosAnod*cosAper*cosIncl
        let r23 = -cosAnod*sinIncl
        let r31 = sinAper*sinIncl
        let r32 = cosAper*sinIncl
        let r33 = cosIncl

        // Rows of the rotation matrix.
        let row0 = Vector(r11, r12, r13)
        let row1 = Vector(r21, r22, r23)
        let row2 = Vector(r31, r32, r33)
        return Matrix(top: row0, mid: row1, bot: row2)
    }
}

/// Convert mean anomaly to true anomaly.
///
func meanToTrueAnomaly (meanAnomaly: Double, eccentricity: Double) -> Double {
	eccentricToTrueAnomaly(
		eccentricAnomaly: meanToEccentricAnomaly(meanAnomaly: meanAnomaly, eccentricity: eccentricity),
		eccentricity: eccentricity)
}

/// Convert mean anomaly to eccentric anomaly by solving Kepler's equation. This function stops
/// after 50 iterations if the anomaly hasn't converged.
///
func oldMeanToEccentricAnomaly (meanAnomaly: Double, eccentricity: Double) -> Double {

    let error = 0.00000000000001
    let maxCount = 50
    var estimate0 = 0.0
    var estimate1 = meanAnomaly
    var count = 0

    repeat {
        estimate0 = estimate1
        estimate1 = estimate0 + (meanAnomaly - estimate0
                              + eccentricity*sin(estimate0))/(1.0 - eccentricity*cos(estimate0))
        count += 1
    } while fabs(estimate1 - estimate0) > error && count < maxCount
    if keplerComplain && count >= maxCount {
        print("Exceeded maxCount in meanToEccetricAnomaly")
    }
    if showEccentricAnomalyCount {
        print("eccentric anomaly count = \(count)")
    }
    return estimate1
}

/// Convert eccentric anomaly to true anomaly.
///
func eccentricToTrueAnomaly(eccentricAnomaly: Double, eccentricity: Double) -> Double {
    2.0*atan2(sin(eccentricAnomaly/2.0)*sqrt(1.0 + eccentricity),
                     cos(eccentricAnomaly/2.0)*sqrt(1.0 - eccentricity));
}

/// Convert true anomaly to mean anomaly.
///
func oldTrueToMeanAnomaly(trueAnomaly: Double, eccentricity: Double) -> Double {
	eccentricToMeanAnomaly(eccentricAnomaly: trueToEccentricAnomaly(trueAnomaly: trueAnomaly,
																	eccentricity: eccentricity),
						   eccentricity: eccentricity)
}

/// Convert true anomaly to eccentric anomaly.
///
func oldTrueToEccentricAnomaly(trueAnomaly: Double, eccentricity: Double) -> Double {
    atan2(sqrt(1.0 - eccentricity*eccentricity)*sin(trueAnomaly),
                 eccentricity + cos(trueAnomaly));
}

/// Convert eccentric anomaly to mean anomaly.
///
func oldEccentricToMeanAnomaly(eccentricAnomaly: Double, eccentricity: Double) -> Double {
    eccentricAnomaly - eccentricity*sin(eccentricAnomaly);
}

/// Unique ID generator for AstroBodies.
///
extension AstroBody {

    static var id = 0

    static var nextID: Int {

        id += 1
        return id
    }
}


//// LOTS TO REARRANGE !!!!!!!!!!!!


/// Gravitational parameter in AU³/year².
public var gravitationalParameter: Double = hgc_year_au

extension AstroBody {

    /// Set orbital elements from position and velocity relative to a primary.
    ///
    /// Position is in AU and velocity in AU/year. The gravitational constant
    /// must use matching units and the same mass units as both bodies.
    ///
    /// The existing epoch must match the time of the input state.
    /// Supports bound elliptical orbits with nonzero angular momentum.
    ///
    mutating func setElements(
        primaryMass: Double,
        g: Double,
        primaryPosition: Vector,
        primaryVelocity: Vector
    ) {
        let tolerance = 1e-12

        let relativePosition = position - primaryPosition
        let relativeVelocity = velocity - primaryVelocity
        let radius = relativePosition.length
        let speedSquared = relativeVelocity.square
        let mu = g * (mass + primaryMass)

        precondition(radius.isFinite && radius > 0,
                     "Relative position must be finite and nonzero.")
        precondition(speedSquared.isFinite,
                     "Relative velocity must be finite.")
        precondition(mu.isFinite && mu > 0,
                     "Gravitational parameter must be finite and positive.")

        let angularMomentum = cross(relativePosition, relativeVelocity)
        let hMagnitude = angularMomentum.length

        precondition(hMagnitude.isFinite && hMagnitude > 0,
                     "A radial trajectory has no defined orbital plane.")

        let ascendingNode = cross(Vector.k, angularMomentum)
        let nMagnitude = ascendingNode.length

        let eccentricityVector = (
            relativePosition * (speedSquared - mu / radius)
            - relativeVelocity * dot(relativePosition, relativeVelocity)
        ) / mu

        let measuredEccentricity = eccentricityVector.length
        let specificEnergy = speedSquared / 2.0 - mu / radius

        precondition(
            measuredEccentricity.isFinite
            && measuredEccentricity < 1.0
            && specificEnergy < 0,
            "These functions require a bound elliptical orbit."
        )

        let isCircular = measuredEccentricity < tolerance
        let isCoplanar = nMagnitude / hMagnitude < tolerance

        gravitationalParameter = mu
        eccentricity = isCircular ? 0.0 : measuredEccentricity
        semimajorAxis = -mu / (2.0 * specificEnergy)

        inclination = atan2(nMagnitude, angularMomentum.z)

        if isCoplanar {
            inclination = angularMomentum.z >= 0 ? 0.0 : Double.pi

            // With no unique ascending node, choose the positive x axis.
            longAscendingNode = 0.0
        } else {
            longAscendingNode = normalizedOrbitalAngle(
                atan2(ascendingNode.y, ascendingNode.x)
            )
        }

        if isCircular {
            // With no unique periapsis, choose the ascending node,
            // or the positive x axis for a coplanar orbit.
            argPeriapsis = 0.0
        } else if isCoplanar {
            let direction = angularMomentum.z >= 0 ? 1.0 : -1.0

            argPeriapsis = normalizedOrbitalAngle(
                atan2(
                    direction * eccentricityVector.y,
                    eccentricityVector.x
                )
            )
        } else {
            let cosArgument = dot(ascendingNode, eccentricityVector)
            / (nMagnitude * measuredEccentricity)

            let sinArgument = dot(
                cross(ascendingNode, eccentricityVector),
                angularMomentum
            ) / (nMagnitude * measuredEccentricity * hMagnitude)

            argPeriapsis = normalizedOrbitalAngle(
                atan2(sinArgument, cosArgument)
            )
        }

        // Conventional longitude of periapsis, Ω + ω.
        // For a circle, this follows the chosen periapsis convention.
        longPeriapsis = normalizedOrbitalAngle(
            longAscendingNode + argPeriapsis
        )

        if !isCircular {
            let cosAnomaly = dot(eccentricityVector, relativePosition)
            / (measuredEccentricity * radius)

            let sinAnomaly = dot(
                cross(eccentricityVector, relativePosition),
                angularMomentum
            ) / (measuredEccentricity * radius * hMagnitude)

            trueAnomalyAtEpoch = normalizedOrbitalAngle(
                atan2(sinAnomaly, cosAnomaly)
            )
        } else if !isCoplanar {
            // For a circular inclined orbit, measure from the node.
            let cosLatitude = dot(ascendingNode, relativePosition)
            / (nMagnitude * radius)

            let sinLatitude = dot(
                cross(ascendingNode, relativePosition),
                angularMomentum
            ) / (nMagnitude * radius * hMagnitude)

            trueAnomalyAtEpoch = normalizedOrbitalAngle(
                atan2(sinLatitude, cosLatitude)
            )
        } else {
            let direction = angularMomentum.z >= 0 ? 1.0 : -1.0

            trueAnomalyAtEpoch = normalizedOrbitalAngle(
                atan2(
                    direction * relativePosition.y,
                    relativePosition.x
                )
            )
        }
    }
}

/// Set heliocentric position and velocity at the requested time.
///
/// Requires elliptical orbital elements and a matching gravitational
/// parameter. Time differences are in days, and period is in years.
///
/// Position is returned in AU and velocity in AU/year.
/// The Sun is assumed to be at the coordinate origin.
///
extension AstroBody {

    public mutating func setHeliocentric(time: AstroTime) {

        let a = semimajorAxis
        let e = eccentricity

        precondition(a.isFinite && a > 0,
                     "Semimajor axis must be finite and positive.")
        precondition(e.isFinite && e >= 0 && e < 1,
                     "Eccentricity must describe an ellipse.")

        let orbitalPeriod = period

        precondition(orbitalPeriod.isFinite && orbitalPeriod > 0,
                     "Period must be finite and positive.")

        let diffInYears = (time - epoch)/daysPerYear
        let meanMotion = twoPi/orbitalPeriod

        let meanAnomaly = meanAnomalyAtEpoch + meanMotion*diffInYears

        let eccentricAnomaly = meanToEccentricAnomaly(meanAnomaly: meanAnomaly,
                                                      eccentricity: e)

        let cosE = cos(eccentricAnomaly)
        let sinE = sin(eccentricAnomaly)
        let axisRatio = sqrt(1.0 - e*e)

        let perifocalPosition = Vector(
            x: a * (cosE - e),
            y: a * axisRatio * sinE,
            z: 0.0
        )

        let anomalyRate = meanMotion / (1.0 - e * cosE)

        let perifocalVelocity = Vector(
            x: -a * sinE * anomalyRate,
            y: a * axisRatio * cosE * anomalyRate,
            z: 0.0
        )

        let rotation = periToEclipticMatrix()
        position = rotation * perifocalPosition
        velocity = rotation * perifocalVelocity
    }
}


/// Normalize a finite angle into [0, 2π).
///
func normalizedOrbitalAngle(_ angle: Double) -> Double {

    precondition(angle.isFinite, "Angle must be finite.")

    let fullTurn = 2.0 * Double.pi
    var result = angle.truncatingRemainder(dividingBy: fullTurn)

    if result < 0 {
        result += fullTurn
    }

    // Addition can round a very small negative angle to a full turn.
    return result == fullTurn ? 0.0 : result
}

/// Convert true anomaly to eccentric anomaly for an ellipse.
///
func trueToEccentricAnomaly(trueAnomaly: Double, eccentricity: Double) -> Double {

    precondition(eccentricity.isFinite && eccentricity >= 0 && eccentricity < 1,
                 "Eccentricity must describe an ellipse.")

    let nu = normalizedOrbitalAngle(trueAnomaly)
    let e = eccentricity
    return normalizedOrbitalAngle(atan2(sqrt(1.0 - e*e) * sin(nu), e + cos(nu)))
}

/// Convert eccentric anomaly to mean anomaly for an ellipse.
///
func eccentricToMeanAnomaly(eccentricAnomaly: Double, eccentricity: Double) -> Double {

    precondition(eccentricity.isFinite && eccentricity >= 0 && eccentricity < 1,
                 "Eccentricity must describe an ellipse.")

    let eccentricAngle = normalizedOrbitalAngle(eccentricAnomaly)
    return normalizedOrbitalAngle(eccentricAngle - eccentricity * sin(eccentricAngle))
}

/// Convert true anomaly to mean anomaly for an ellipse.
///
func trueToMeanAnomaly(trueAnomaly: Double, eccentricity: Double) -> Double {

    let eccentricAnomaly = trueToEccentricAnomaly(trueAnomaly: trueAnomaly,
                                                  eccentricity: eccentricity)
    return eccentricToMeanAnomaly(eccentricAnomaly: eccentricAnomaly,
                                  eccentricity: eccentricity)
}

/// Solve Kepler's equation, M = E - e sin(E), for an ellipse.
/// Uses Newton's method within a bracket. If a Newton step leaves
/// the bracket, use its midpoint instead.
///
func meanToEccentricAnomaly(meanAnomaly: Double, eccentricity: Double) -> Double {

    precondition(eccentricity.isFinite && eccentricity >= 0 && eccentricity < 1,
                 "Eccentricity must describe an ellipse.")

    let meanAngle = normalizedOrbitalAngle(meanAnomaly)
    let e = eccentricity

    if e == 0 || meanAngle == 0 {
        return meanAngle
    }

    let tolerance = 1e-14
    let maxCount = 100

    var lowerBound = 0.0
    var upperBound = 2.0 * Double.pi
    var estimate = e < 0.8 ? meanAngle : Double.pi

    for _ in 0..<maxCount {
        let residual = estimate - e * sin(estimate) - meanAngle

        if residual == 0 {
            return normalizedOrbitalAngle(estimate)
        }

        if residual > 0 {
            upperBound = estimate
        } else {
            lowerBound = estimate
        }

        if upperBound - lowerBound <= tolerance {
            return normalizedOrbitalAngle(
                lowerBound + (upperBound - lowerBound) / 2.0
            )
        }

        let derivative = 1.0 - e * cos(estimate)
        let correction = residual / derivative

        if abs(correction) <= tolerance {
            return normalizedOrbitalAngle(estimate)
        }

        let candidate = estimate - correction

        if candidate > lowerBound && candidate < upperBound {
            estimate = candidate
        } else {
            estimate = lowerBound + (upperBound - lowerBound) / 2.0
        }
    }

    preconditionFailure("Kepler's equation did not converge.")
}
