//
//  Matrix.swift
//  AstronomyKit
//
//  Created by Thomas Wetmore on 21 August 2014.
//  Last changed on 27 December 2026.
//

import Darwin // sin, cos.

/// Instances of this struct are three by three matrices of doubles. Its methods and
/// functions perform vector and matrix operations.
///
public struct Matrix : CustomStringConvertible {

    // Represented as three row Vectors.
    public private(set) var top = Vector(0, 0, 0)
    public private(set) var mid = Vector(0, 0, 0)
    public private(set) var bot = Vector(0, 0, 0)

    public var description: String { "\(top)\n\(mid)\n\(bot)" } // Description.

    /// Zero Matrix.
    public static let zero = Matrix(top: Vector.zero, mid: Vector.zero, bot: Vector.zero)

    /// Identity Matrix.
    public static let identity = Matrix(top: Vector.i, mid: Vector.j, bot: Vector.k)

    /// Subscript [i, j] returns the element in ith row and jth column. An out of bounds index
    /// is a fatal error.
    ///
    public subscript (row: Int, col: Int) -> Double {

        if row < 0 || row >= 3 || col < 0 || col >= 3 {
            fatalError("Subscript out of bounds: [\(row),\(col)]")
        }
        if row == 0 {
            return top[col]
        } else if row == 1 {
            return mid[col]
        } else {
            return bot[col]
        }
    }

    /// Return x-axis rotation Matrix. Angle is in radians.
    ///
    public static func rotateX (angle: Double) -> Matrix {

        let s = sin(angle)
        let c = cos(angle)
        let top = Vector(1, 0,  0)
        let mid = Vector(0, c, -s)
        let bot = Vector(0, s,  c)
        return Matrix(top: top, mid: mid, bot: bot)
    }

    /// Return y-axis rotation Matrix. Angle is in radians.
    ///
    public static func rotateY (angle: Double) -> Matrix {

        let s = sin(angle)
        let c = cos(angle)
        let top = Vector(c,  0, s)
        let mid = Vector(0,  1, 0)
        let bot = Vector(-s, 0, c)
        return Matrix(top: top, mid: mid, bot: bot)
    }

    /// Return z-axis rotation Matrix. Angle is in radians.
    ///
    public static func rotateZ (angle: Double) -> Matrix {

        let s = sin(angle)
        let c = cos(angle)
        let top = Vector(c, -s, 0)
        let mid = Vector(s,  c, 0)
        let bot = Vector(0,  0, 1)
        return Matrix(top: top, mid: mid, bot: bot)
    }

    /// Return transpose Matrix.
    ///
    public func transpose () -> Matrix {

        let newTop = Vector(top.x, mid.x, bot.x)
        let newMid = Vector(top.y, mid.y, bot.y)
        let newBot = Vector(top.z, mid.z, bot.z)
        return Matrix(top: newTop, mid: newMid, bot: newBot)
    }
}

/// Post-multiply a Matrix by a Vector, yielding a Vector.
///
public func * (lhs: Matrix, rhs: Vector) -> Vector {
    return Vector(x: dot(lhs.top, rhs), y: dot(lhs.mid, rhs), z: dot(lhs.bot, rhs))
}

/// Pre-multiply a Matrix by a Vector, yielding a Vector.
///
public func * (lhs: Vector, rhs: Matrix) -> Vector {
    let x = lhs.x*rhs[0, 0] + lhs.y*rhs[1, 0] + lhs.z*rhs[2, 0]
    let y = lhs.x*rhs[0, 1] + lhs.y*rhs[1, 1] + lhs.z*rhs[2, 1]
    let z = lhs.x*rhs[0, 2] + lhs.y*rhs[1, 2] + lhs.z*rhs[2, 2]
    return Vector(x, y, z)
}

/// Multipy two Matrices, yielding a Matrix.
///
//public func * (lhs: Matrix, rhs: Matrix) -> Matrix {
//
//    let lft = Vector(rhs[0,0], rhs[1,0], rhs[2,0])
//    let dim = Vector(rhs[0,1], rhs[1,1], rhs[2,1])
//    let rgt = Vector(rhs[0,2], rhs[1,2], rhs[2,2])
//    let top = Vector(dot(lhs.top, lft), dot(lhs.top, dim), dot(lhs.top, rgt))
//    let mid = Vector(dot(lhs.mid, lft), dot(lhs.mid, dim), dot(lhs.mid, rgt))
//    let bot = Vector(dot(lhs.bot, lft), dot(lhs.bot, dim), dot(lhs.bot, rgt))
//    return Matrix(top: top, mid: mid, bot: bot)
//}


public func * (lhs: Matrix, rhs: Matrix) -> Matrix {

    let lft = Vector(rhs[0,0], rhs[1,0], rhs[2,0])
    let dim = Vector(rhs[0,1], rhs[1,1], rhs[2,1])
    let rgt = Vector(rhs[0,2], rhs[1,2], rhs[2,2])
    let top = Vector(lhs.top.dot(lft), lhs.top.dot(dim), lhs.top.dot(rgt))
    let mid = Vector(lhs.mid.dot(lft), lhs.mid.dot(dim), lhs.mid.dot(rgt))
    let bot = Vector(lhs.bot.dot(lft), lhs.bot.dot(dim), lhs.bot.dot(rgt))
    return Matrix(top: top, mid: mid, bot: bot)
}

