//
//  MPCBodies.swift
//
//  Created by Thomas Wetmore on 25 August 2014.
//  Last changed on 8 December 2026.
//

import Foundation

public enum MPCError: Error {
    case duplicateName(name: String, lineNumber: Int)
}

/// Read a Minor Planet Center orbit file and build an AstroBody for each line.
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

/// Create an AstroBody from an MPC file line. They contain fixed length fields.
///
func getMPCBody(line: String) -> AstroBody? {

    // Convert to UTF-16 in case non-ASCII is ever allowed.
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
    var astroBody = AstroBody(name: readable, mass: 0.0, radius: 0.0)
    astroBody.setElements(semimajorAxis: semimajorAxis,
                          eccentricity: eccentricity,
                          inclination: inclination,
                          longAscendingNode: ascendingNode,
                          argPeriapsis: argPerihelion,
                          epoch: epoch,
                          trueAnomalyAtEpoch: trueAnomalyAtEpoch)
    return astroBody
}

/// Extract a Double from a range in an array of utf16 values. Start and end are 1-based.
///
private func extractDouble (_ chars: [UInt16], start: Int, end: Int) -> Double {

    // 46 is '.' and 48 to 57 are '0' to '9'.
    var intPart = 0.0
    var decPart = 0.0
    var pow10 = 10.0
    var left = true
    for index in start - 1 ..< end {
        let char = chars[index]
        if char == 46 {
            left = false
        } else if char >= 48 && char <= 57 {
            let digit = char - 48
            if left {
                intPart = intPart*10.0 + Double(digit)
            } else {
                decPart = decPart + Double(digit)/pow10
                pow10 *= 10.0
            }
        }
    }
    return intPart + decPart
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

/// Convert the MPC representation of date to an AstroTime object. Start is 1-based.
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

/*
 I’d keep the 1-based, inclusive column numbers. They let you read a call like
 extractDouble(chars, start: 93, end: 103) directly against the MPC field table.
 The simplification I’d make is to put the column arithmetic in one helper and let
 Swift decode the text and parse the numbers.

 There’s a correctness gain here as well as a reduction in code. The hand-written
 loop silently drops a minus sign, turns a blank field into zero, and reads 12X34
 as 1234. Double(field) handles a sign and gives you nil for a blank or malformed number.
 Decoding the UTF-16 slice in one call also handles a surrogate pair contained within
 the field. This version requires the entire field to be present. Your old string helper
 allowed a field to end early, so keep that behavior separately if you rely on it for
 optional trailing text.

 I’d keep the packed epoch decoder. That encoding is specific to the MPC, and
 your I/`J`/`K` switch spells it out clearly. The month and day use the same decoding
 rule, so a small shared helper for those two columns would remove the duplication.
 I’d also check that all five columns exist, check that both year digits really are
 digits, and use your existing AstroTime.validTime(...) to reject impossible dates.
 For malformed input from a file, returning nil or throwing a parse error with the
 line number gives your caller a chance to respond.

 /// Decode a complete field from 1-based, inclusive columns.
private func extractString(_ chars: [UInt16], start: Int, end: Int) -> String? {
     guard start >= 1, start <= end, end <= chars.count else {
         return nil
     }

     let field = chars[(start - 1)..<end]
     return String(decoding: field, as: UTF16.self)
.trimmingCharacters(in: .whitespaces)
}

private func extractDouble(_ chars: [UInt16], start: Int, end: Int) -> Double? {
     guard let field = extractString(chars, start: start, end: end), let value = Double(field),
         value.isFinite else {
         return nil
     }
     return value
}
 */
