//
//  KDNTree.swift
//  KuiperLib
//
//  Created by Thomas Wetmore on 30 December 2026.
//  Last changed on 31 December 2026.
//

import Foundation

public typealias Dimensions = [Double]

public protocol KDPositioned {
    var name: String { get }
    var coordinates: [Double] { get }
}

/// Node in a KDTree.
///
private class KDNNode<Object: KDPositioned> : CustomStringConvertible {

    let object: Object // Object this node holds.
    let axis: Int // Axis that splits this node's children.
    var left: KDNNode?  // Left child.
    var right: KDNNode? // Right child.
    var name: String { object.name } // Name of this node.
    var coordinates: [Double] { object.coordinates }

    /// Description of this KDNNode.
    var description: String {
        "\(axis): \(name): \(coordinates)"
    }

    /// Create a KDNNode with an Object and axis.
    init(axis: Int, object: Object) {

        self.axis = axis
        self.object = object
    }

    /// Create and recursively insert a KDNNode below this KDNNode.
    ///
    func insert(_ object: Object, dimensions: Int) {

        let nextAxis = (axis + 1) % dimensions

        if object.coordinates[axis] < coordinates[axis] {

            if let left {
                left.insert(object, dimensions: dimensions)
            } else {
                left = KDNNode(axis: nextAxis, object: object)
            }
        } else {

            if let right {
                right.insert(object, dimensions: dimensions)
            } else {
                right = KDNNode(axis: nextAxis, object: object)
            }
        }
    }

    /// Density of this KDNNode; density measures the completeness of the binary
    /// tree below this node.
    ///
    func density(level: Int, densities: inout [Int]) {

        while densities.count <= level { // Grow density array when necessary.
            densities.append(0)
        }
        densities[level] += 1
        if let left {
            left.density(level: level+1, densities: &densities)
        }
        if let right {
            right.density(level: level+1, densities: &densities)
        }
    }
}

/// KDNTree binary search trees.
///
public class KDNTree<Object: KDPositioned> : CustomStringConvertible {

    private var root: KDNNode<Object>? // Root of tree.
    public private(set) var visits = 0 // Number of nodes visited by the last operation.
    private(set) var nearVisits = 0 // Number of near side visits.
    private(set) var farVisits = 0  // Number of far side visits.
    public private(set) var count = 0  // Number of nodes in this tree.
    public let dimensions: Int

    /// Description of this KDNTree.
    public var description: String {

        if let root {
            var buf = ""
            addNodeDescription(node: root, indent: "", buf: &buf)
            return buf
        } else {
            return "empty tree"
        }
    }

    /// Create a KDNTree from an array of Objects. For balanced trees the array is
    /// presorted.
    ///
    public init(objects: [Object], dimensions: Int) {

        precondition(dimensions > 0)

        self.dimensions = dimensions

        for object in objects {
            precondition(object.coordinates.count == dimensions)
            insert(object)
        }
    }

    /// Insert a KDNNode into this KDNTree. Uses the KDNNode insert method on the root.
    ///
    private func insert(_ object: Object) {

        if let root {
            root.insert(object, dimensions: dimensions)
        } else {
            root = KDNNode(axis: 0, object: object)
        }

        count += 1
    }

    /// Density of this KDNTree shown as the number of KDNNodes at each level distance from
    /// the root. For balanced trees the values are powers of two until the deepest level.
    ///
    public func density() -> [Int] {

        var densities = [Int]()  // Number of KDNNodes at each level.
        if let root {
            root.density(level: 0, densities: &densities)
        }
        return densities
    }
}

/// Return the nearest Objects to Objects. If the Object is in the tree its nearest neighbor,
/// not itself, is returned.
///
extension KDNTree {

    /// Return the nearest neighbor Objects with their distances.
    ///
    public func nearestNeighbors(objects: [Object]) -> [(object: Object, distance: Double)] {

        visits = 0
        return objects.compactMap {
            searchNearestNeighbor(to: $0)
        }
    }

    /// Return the nearest neighbor Object to an Object with its distance.
    ///
    func nearestNeighbor(object: Object) -> (Object, Double)? {

        visits = 0
        return searchNearestNeighbor(to: object)
    }

    /// Return the nearest neighbor Object to an Object with its
    /// distance. Accumulate visits.
    ///
    private func searchNearestNeighbor(to object: Object) -> (Object, Double)? {

        precondition(object.coordinates.count == dimensions)

        var near: KDNNode<Object>? = nil
        var nearDistanceSquared = Double.infinity

        nearestNeighbor(object: object,
                        node: root,
                        near: &near,
                        nearDistanceSquared: &nearDistanceSquared)

        guard let near else {
            return nil
        }

        return (near.object, nearDistanceSquared.squareRoot())
    }

    /// Recursive helper used to find nearest neighbor Objects.
    ///
    private func nearestNeighbor(
        object: Object,
        node: KDNNode<Object>?,
        near: inout KDNNode<Object>?,
        nearDistanceSquared: inout Double) {

            guard let node else {
                return
            }

            visits += 1
            let axis = node.axis

            let distanceSquared =
            object.coordinates.squaredDistance(to: node.coordinates)

            if node.object.name != object.name &&
                distanceSquared < nearDistanceSquared {

                nearDistanceSquared = distanceSquared
                near = node
            }

            let objCoord = object.coordinates[axis]
            let nodeCoord = node.coordinates[axis]

            var one: KDNNode<Object>? = nil
            var two: KDNNode<Object>? = nil

            if objCoord < nodeCoord {
                one = node.left
                two = node.right
            } else {
                one = node.right
                two = node.left
            }

            nearestNeighbor(object: object,
                            node: one,
                            near: &near,
                            nearDistanceSquared: &nearDistanceSquared)

            let delta = objCoord - nodeCoord

            if let two, delta * delta < nearDistanceSquared {

                nearestNeighbor(object: object,
                                node: two,
                                near: &near,
                                nearDistanceSquared: &nearDistanceSquared)
            }
        }
}

/// Return the k nearest Objects to Objects.
/// If an Object is in the tree, it is excluded from
/// its own list of nearest neighbors.
///
extension KDNTree {

    /// Return the k nearest neighbors of each Object with their distances.
    ///
    public func nearestNeighbors(objects: [Object], k: Int)
    -> [[(object: Object, distance: Double)]] {

        precondition(k > 0)

        visits = 0
        return objects.map {
            searchNearestNeighbors(to: $0, k: k)
        }
    }

    /// Return the k nearest neighbors of an Object with their distances.
    ///
    public func nearestNeighbors(object: Object, k: Int)
    -> [(object: Object, distance: Double)] {

        precondition(k > 0)

        visits = 0
        return searchNearestNeighbors(to: object, k: k)
    }

    /// Return the k nearest neighbors of an Object with their distances. Accumulate visits.
    ///
    private func searchNearestNeighbors(to object: Object, k: Int)
    -> [(object: Object, distance: Double)] {

        precondition(object.coordinates.count == dimensions)

        var queue = KDQueue<Object>(size: k)

        nearestNeighbors(object: object, node: root, queue: &queue)

        return queue.elements.map {
            (object: $0.object,
             distance: $0.distance.squareRoot())
        }
    }

    /// Recursive helper used to find the k nearest neighbors of an Object.
    ///
    private func nearestNeighbors(object: Object, node: KDNNode<Object>?,
                                  queue: inout KDQueue<Object>) {

        guard let node else {
            return
        }

        visits += 1

        let axis = node.axis

        let distanceSquared =
        object.coordinates.squaredDistance(
            to: node.coordinates
        )

        if node.object.name != object.name &&
            distanceSquared < queue.threshold {

            queue.insert(
                object: node.object,
                distance: distanceSquared
            )
        }

        let objCoord = object.coordinates[axis]
        let nodeCoord = node.coordinates[axis]

        var one: KDNNode<Object>? = nil
        var two: KDNNode<Object>? = nil

        if objCoord < nodeCoord {
            one = node.left
            two = node.right
        } else {
            one = node.right
            two = node.left
        }

        nearestNeighbors(
            object: object,
            node: one,
            queue: &queue
        )

        let delta = objCoord - nodeCoord

        if let two, delta * delta < queue.threshold {

            nearestNeighbors(
                object: object,
                node: two,
                queue: &queue
            )
        }
    }
}

/// Ordered queue of Objects and distances.
///
struct KDQueue<Object: KDPositioned>: CustomStringConvertible {

    // Neighbor is an element of a KD3Queue
    struct Neighbor {

        let object: Object
        let distance: Double
    }

    var elements: [Neighbor] = []
    private let maxSize: Int // Max size of queue.
    var full: Bool { elements.count >= maxSize } // True if queue is full.
                                                 /// Maximum squared distance at which another candidate
                                                 /// could qualify as a neighbor.
    var threshold: Double {
        full ? maxDistance : .infinity
    }

    /// Create a KD3Queue with a max size.
    ///
    init(size: Int) {
        maxSize = size
    }

    /// Return the max distance in the neighbors Array.
    var maxDistance: Double {
        return elements.last?.distance ?? .infinity
    }

    /// Return a String describing this KD3Queue.
    var description: String {

        var buf: String = "["
        var started = false
        for element in elements {
            if started { buf += ", " }
            else { started = true }
            buf += "\(element.distance.format(3))"
        }
        buf += "]"
        return buf
    }

    /// Insert an Object into this KDQueue if there is room or if the distance is less
    /// than the current max.
    ///
    mutating func insert(object: Object, distance: Double) {
        let newElement = Neighbor(object: object, distance: distance)

        // Find the correct position using binary search
        let index = elements.firstIndex { $0.distance >= distance } ?? elements.count

        // Insert the new element at the correct position
        elements.insert(newElement, at: index)

        // If the queue exceeds the maximum size, remove the last (largest distance) element
        if elements.count > maxSize {
            elements.removeLast()
        }
    }
}

/// Create a balanced KDTree from an Array of Objects. This is done by ordering the Array so
/// that a balanced KDTree is created by adding Objects in that order.
///
public func balancedKDTree<Object: KDPositioned>(objects: [Object]) -> KDNTree<Object>? {

    guard let first = objects.first else {
        return nil
    }
    let dimensions = first.coordinates.count
    precondition(dimensions > 0)



    var ordered = [Object]() // Objects in the order needed to build a balanced KD3Tree.
    let queue = SortQueue<Object>() // Create first element based on full Array.
    queue.enqueue(element: SortQueueElement<Object>(axis: 0, objects: objects))

    while !queue.empty {
        var element = queue.dequeue() // Get next SortQueueElement from the queue.
        let axis = element.axis // Sort the Objects in the element around the axis.
        element.objects.sort { $0.coordinates[axis] < $1.coordinates[axis] }
        let nextAxis = (axis + 1) % dimensions
        let mid = element.mid // Add the median to the ordered Array.
        let count = element.count
        ordered.append(element.objects[mid])
        if count > 1 { // Put remaining Objects into SortQueueElements and enqueue them onto the SortQueue.
            let left = Array(element.objects[0 ... mid - 1])
            queue.enqueue(element: SortQueueElement<Object>(axis: nextAxis, objects: left))
        }
        if count > 2 {
            let right = Array(element.objects[mid + 1 ... count - 1])
            queue.enqueue(element: SortQueueElement<Object>(axis: nextAxis, objects: right))
        }
    }
    // Return a balanced KDTree by by inserting the ordered objects into a new KDTree.
    return KDNTree<Object>(objects: ordered, dimensions: dimensions)
}

/// Structure for the elements used to create balanced KDTrees.
///
private struct SortQueueElement<Object> {

    var axis: Int // Axis of this element.
    var objects: [Object] // Objects in this element.
    var count: Int { objects.count }  // Number of Objects in this element.
    var mid: Int { objects.count/2 }  // Median index of this element.

    /// Initialize a SortQueueElement with an axis and Array of Objects.
    ///
    init (axis: Int, objects: [Object]) {
        self.axis = axis
        self.objects = objects
    }
}

/// Queue used to create balanced KDTrees.
///
private class SortQueue<Object> {

    var elements = [SortQueueElement<Object>]()  // Elements making up this SortQueue.
    var empty: Bool { elements.count == 0 }  // Return true if this SortQueue is empty.

    /// Add a SortQueueElement to this SortQueue.
    ///
    func enqueue(element: SortQueueElement<Object>) {

        elements.append(element)
    }

    /// Remove and return a SortQueueElement from this SortQueue. Not called if the
    /// queue is empty.
    func dequeue() -> SortQueueElement<Object> {

        let element = elements[0]
        elements.remove(at: 0)
        return element
    }
}

extension KDNTree {

    //Recursive method used by the KDTree description property.
    private func addNodeDescription (node: KDNNode<Object>,  // Current node to describe.
                                     indent: String,  // Indent level of current node.
                                     buf: inout String) {  // Description accumluation buffer.
        if let child = node.left {
            addNodeDescription(node: child, indent: indent + "  ", buf: &buf)
        }
        buf += indent + node.description + "\n"
        if let child = node.right {
            addNodeDescription(node: child, indent: indent + "  ", buf: &buf)
        }
    }
}

private func squaredDistance(_ one: [Double],
                             _ two: [Double]) -> Double {

    precondition(one.count == two.count)

    var sum = 0.0

    for i in one.indices {
        let delta = one[i] - two[i]
        sum += delta * delta
    }

    return sum
}

extension Array where Element == Double {

    /// Subtract two N-dimensional vectors.
    public static func - (lhs: [Double], rhs: [Double]) -> [Double] {

        precondition(lhs.count == rhs.count)
        return zip(lhs, rhs).map { $0 - $1 }
    }

    /// Squared length of an N-dimensional vector.
    public var lengthSquared: Double {
        reduce(0.0) { $0 + $1 * $1 }
    }

    /// Length of an N-dimensional vector.
    public var length: Double {
        lengthSquared.squareRoot()
    }

    /// Squared Euclidean distance to another vector.
    ///
    public func squaredDistance(to other: [Double]) -> Double {

        precondition(count == other.count)

        var sum = 0.0

        for i in indices {
            let delta = self[i] - other[i]
            sum += delta * delta
        }

        return sum
    }
}

