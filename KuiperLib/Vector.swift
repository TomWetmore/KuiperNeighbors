//
//  Vector.swift
//  AstronomyKit
//
//  Created by Thomas Wetmore on 21 August 2014.
//  Last changed on 8 December 2026.
//

import Darwin // sqrt.

/// Instances represent Cartesian vectors.
///
public struct Vector : CustomStringConvertible {

    public let x: Double // x coordinate
    public let y: Double // y coordinate
    public let z: Double // z coordinate

    /// Scalar square of Vector.
    public var square: Double {
        x*x + y*y + z*z
    }

    /// Length of Vector.
    public var length: Double {
        sqrt(square)
    }

    /// Description of Vector.
    public var description: String {
        "(\(x.format(2)), \(y.format(2)), \(z.format(2)))"
    }

    /// Create a Vector using labels.
    ///
    public init(x: Double, y: Double, z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    /// Create a Vector not using labels.
    ///
    public init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    /// Define the [0], [1] and [2] subscripts to return x, y and z coordinates.
    ///
    subscript (index: Int) -> Double {
        if index < 0 || index >= 3 {
            fatalError("vector index out of bounds: [\(index)]")
        }
        if index == 0 {
            return x
        } else if index == 1 {
            return y
        } else {
            return z
        }
    }

    /// Return the dot product of this vector and another vector.
    public func dot(_ other: Vector) -> Double {
        x * other.x + y * other.y + z * other.z
    }

    /// Return the cross product of this vector and another vector.
    public func cross(_ other: Vector) -> Vector {
        Vector(
            y * other.z - z * other.y,
            z * other.x - x * other.z,
            x * other.y - y * other.x
        )
    }

    /// i unit vector.
    public static let i = Vector(x: 1, y: 0, z: 0)

    /// j unit vector.
    public static let j = Vector(x: 0, y: 1, z: 0)

    /// k unit vector.
    public static let k = Vector(x: 0, y: 0, z: 1)

    /// Zero vector.
    public static let zero = Vector(x: 0, y: 0, z: 0)
}

/// Vector addition.
///
public func + (lhs: Vector, rhs: Vector) -> Vector {
    Vector(x: lhs.x + rhs.x, y: lhs.y + rhs.y, z: lhs.z + rhs.z)
}

/// Vector subtraction.
///
public func - (lhs: Vector, rhs: Vector) -> Vector {
    Vector(x: lhs.x - rhs.x, y: lhs.y - rhs.y, z: lhs.z - rhs.z)
}

/// Vector dot product.
///
public func dot(_ a: Vector, _ b: Vector) -> Double {
    a.dot(b)
}

/// Vector cross product.
///
public func cross(_ a: Vector, _ b: Vector) -> Vector {
    a.cross(b)
}

/// Vector scalar multiplication, vector*double and double*vector.
///
public func * (vector: Vector, scalar: Double) -> Vector {

    Vector(x: vector.x*scalar, y: vector.y*scalar, z: vector.z*scalar)
}

public func * (scalar: Double, vector: Vector) -> Vector {

    Vector(x: vector.x*scalar, y: vector.y*scalar, z: vector.z*scalar)
}

/// Vector scalar division, vector/double and double/vector.
///
public func / (vector: Vector, scalar: Double) -> Vector {

    Vector(x: vector.x/scalar, y: vector.y/scalar, z: vector.z/scalar)
}
public func / (scalar: Double, vector: Vector) -> Vector {

    Vector(x: vector.x/scalar, y: vector.y/scalar, z: vector.z/scalar)
}

/// Vector equality.
public func == (_ lhs: Vector, _ rhs: Vector) -> Bool {
    return lhs.x == rhs.x && lhs.y == rhs.y && lhs.z == rhs.z
}

/// Vector inequality.
public func != (_ lhs: Vector, _ rhs: Vector) -> Bool {
    return lhs.x != rhs.x || lhs.y != rhs.y || lhs.z != rhs.z
}
