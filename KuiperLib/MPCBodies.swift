//
//  MPCBodies.swift
//
//  Created by Thomas Wetmore on 25 August 2014.
//  Last changed on 26 December 2026.
//

import Foundation

public enum MPCError: Error {
    case duplicateName(name: String, lineNumber: Int)
}

/// Read a Minor Planet Center orbit file and build an AstroBody from each line.
/// The names of the bodies must be unique.
///
public func getMPCBodiesFrom(path: String) throws -> [AstroBody] {

    let fileString = try String(contentsOfFile: path, encoding: .utf8)
    let lines = fileString.components(separatedBy: "\n")
    var names = Set<String>()

    return try lines.enumerated().compactMap { index, line -> AstroBody? in
        guard let body = getMPCBody(line: line) else {
            return nil
        }
        guard names.insert(body.name).inserted else {
            throw MPCError.duplicateName(name: body.name, lineNumber: index + 1)
        }
        return body
    }
}

/// Create an AstroBody from an MPC file line. Lines contain fixed length fields.
///
func getMPCBody(line: String) -> AstroBody? {

    // Convert the line to UTF-16 in case non-ASCII is allowed in future.
    let chars = Array(line.utf16)
    if chars.count == 0 {
        return nil
    }

    // Extract the orbital elements.
    let epoch: AstroTime = extractEpoch(chars, start: 21)
    let meanAnomalyAtEpoch = degreesToRadians(extractDouble(chars, start: 27, end: 35))
    let argPerihelion = degreesToRadians(extractDouble(chars, start: 38, end: 46))
    let ascendingNode = degreesToRadians(extractDouble(chars, start: 49, end: 57))
    let inclination = degreesToRadians(extractDouble(chars, start: 60, end: 68))
    let eccentricity = extractDouble(chars, start: 71, end: 79)
    let semimajorAxis = extractDouble(chars, start: 93, end: 103)
	//let designation = extractString(chars, start: 1, end: 7)
    let readable = extractString(chars, start: 167, end: 194) // Used for unique name.

	let trueAnomalyAtEpoch = meanToTrueAnomaly(meanAnomaly: meanAnomalyAtEpoch,
												   eccentricity: eccentricity)

    // Create an AstroBody with orbital elements.
    let astroBody = AstroBody(name: readable, mass: 0.0, radius: 0.0)
    astroBody.setElements(semimajorAxis: semimajorAxis,
                          eccentricity: eccentricity,
                          inclination: inclination,
                          longAscendingNode: ascendingNode,
                          argPeriapsis: argPerihelion,
                          epoch: epoch,
                          trueAnomalyAtEpoch: trueAnomalyAtEpoch)
    return astroBody
}

/// Extract a Double from a range in an array of UTF16 values. Start and end are 1-based
/// and inclusive.
///
private func extractDouble(_ chars: [UInt16], start: Int, end: Int) -> Double {

    // 45 is '-', 46 is '.', and 48 to 57 are '0' to '9'.
    var intPart = 0.0
    var decPart = 0.0
    var pow10 = 10.0
    var sign = 1.0
    var left = true

    for index in start - 1 ..< end {

        let char = chars[index]

        if char == 45 {
            sign = -1.0
        } else if char == 46 {
            left = false
        } else if char >= 48 && char <= 57 {

            let digit = char - 48

            if left {
                intPart = intPart * 10.0 + Double(digit)
            } else {
                decPart = decPart + Double(digit) / pow10
                pow10 *= 10.0
            }
        }
    }

    return sign * (intPart + decPart)
}

/// Extract a String from a range in an array of utf16 values. Start and end are 1-based.
///
private func extractString (_ chars: [UInt16], start: Int, end: Int) -> String {

    var result: String = ""
    for index in start - 1 ..< min(end, chars.count) {
        result.append(Character(UnicodeScalar(chars[index])!))
    }
    return result.trimmingCharacters(in: CharacterSet.whitespaces)
}

/// Convert the MPC representation of a date to an AstroTime object. Start is 1-based.
///
private func extractEpoch(_ chars: [UInt16], start: Int) -> AstroTime {

    // 48 is '0', 57 is '9', 65 is 'A', 90 is 'Z'.
    let a = chars[start-1]
    let b = chars[start]
    let c = chars[start+1]
    let d = chars[start+2]
    let e = chars[start+3]

    let century: Int
    switch a {
    case 73: century = 1800  // I
    case 74: century = 1900  // J
    case 75: century = 2000  // K
    default: preconditionFailure("Invalid MPC epoch century code")
    }

    let year = century + 10 * (Int(b) - 48) + (Int(c) - 48)
    let month: Int = (Int(d) <= 57) ? Int(d) - 48 : Int(d) - 65 + 10
    let day: Int = (Int(e) <= 57) ? Int(e) - 48 : Int(e) - 65 + 10
    return AstroTime(year: year, month: month, day: day)
}
