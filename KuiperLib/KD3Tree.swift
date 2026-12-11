//
//  KD3Tree.swift
//
//  Created by Thomas Wetmore on 7 September 2014.
//  Last changed on 11 December 2026.
//
/// This file implements KD3Tree, a three-dimensional KD tree that organizes Objects in 3-space.
/// A KD3Tree partitions space by cycling through three dimensions. This allows efficient nearest-
/// neighbor searches, range queries, and other operations, reducing computational complexity.
///
/// Included are a public interface, a public class, four private classes and a public function:
///
/// Positioned -- public protocol that Objects in KD3Trees must meet. Positioned has properties:
///   name: String { get } -- unique name of the Object.
///   position: Vector { get } -- position of the Object in 3-space.
///
/// KD3Tree<Object: Positioned> : CustomStringConvertible -- The only class with a public interface.
///   The public API consists of two properties, two initializers and four methods:
//
//   visits: Int { get } -- used by the most recent neighbor calculation.
//   description: String { get } -- Indented string showing contents of the KD3Tree.
//   init() -- Create an empty KD3Tree.
//   init(objects: [Object]) -- Create a KD3Tree and insert an array of Objects into it.
//   insert(_ object: Object) -- Insert an Object into this KD3Tree.
//   nearestNeighbor(point: Vector) -> Object? -- Return nearest Object to a point.
//   kNearestNeighbors(k: Int, point: Vector) -> ([Object], [Double]) -- Return k nearest Objects
//       and their and distances to a point.
//   nearestDifferentNeighbor(point: Vector) -> Object? -- Return nearest Object to a point that
//       does not occupy the point.
//
// balancedTree<Object: Positioned> (objects: [Object]) -> KD3Tree<Object>? -- Public function that
//   takes an array of Objects and returns a balanced KD3Tree containing those Objects.
//
// KD3Node<Object: Positioned> : CustomStringConvertible -- Private class for KD3Trees nodes; they holds Objects.
// KD3Queue<Object: Positioned> : CustomStringConvertible -- Private class that holds queues of KD3Nodes.
// SortQueueElement<Object> -- Private class used by the balancedTree function.
// SortQueue<Object> -- Private class used by the balancedTree function.

public typealias Point = Vector

/// Protocol implemented by KD3Node Object.
///
public protocol Positioned {

    var name: String { get }  // Name of object.
    var position: Vector { get }  // Position of object.
}

/// Node in a KD3Tree.
///
private class KD3Node<Object: Positioned> : CustomStringConvertible {

    let object: Object // Object this node holds.
    let axis: Int // Axis that splits this node's children.
    var left: KD3Node?  // Left child.
    var right: KD3Node? // Right child.
    var name: String { object.name } // Name of this node.
    var position: Point { object.position } // Position of this node.

    private(set) var visits = 0

    /// Description of this KD3Node.
    var description: String {
        "\(axis): \(name): \(position)"
    }

    /// Create a KD3Node with an Object and axis.
    init(axis: Int, object: Object) {

        self.axis = axis
        self.object = object
    }

    /// Create and recursively insert a KD3Node below this KD3Node.
    ///
    func insert(_ object: Object) {

        if object.position[axis] < self.position[axis] {
            if let left {
                left.insert(object)
            } else {
                left = KD3Node(axis: (axis + 1)%3, object: object)
            }
        } else {
            if let right {
                right.insert(object)
            } else {
                right = KD3Node(axis: (axis + 1)%3, object: object)
            }
        }
    }

    /// Density of this KD3Node; density measures the completeness of the binary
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

/// Cartesian KD3Tree binary search trees.
///
public class KD3Tree<Object: Positioned> : CustomStringConvertible {

    private var root: KD3Node<Object>? // Root of tree.
    public private(set) var visits = 0 // Number of nodes visited by the last tree operation.
    private(set) var nearVisits = 0 // Number of near side visits.
    private(set) var farVisits = 0  // Number of far side visits.
    public private(set) var count = 0  // Number of nodes in this tree.

    /// Description of this KD3Tree.
    public var description: String {

        if let root {
            var buf = ""
            addNodeDescription(node: root, indent: "", buf: &buf)
            return buf
        } else {
            return "empty tree"
        }
    }

    /// Create a KD3Tree from an array of Objects. For balanced trees the array must be
    /// presorted.
    ///
    public init(objects: [Object]) {

        objects.forEach { self.insert($0) }
    }

    /// Insert a KD3Node into this KD3Tree. Uses the KD3Node insert method on the root.
    ///
    private func insert(_ object: Object) {

        if let root {
            root.insert(object)
        } else {
            root = KD3Node(axis: 0, object: object)
        }
        count += 1
    }

    /// Density of this KD3Tree shown as the number of KD3Nodes at each level distance from
    /// the root. For balanced trees the values are powers of two until the deepest level.
    ///
    public func density() -> [Int] {

        var densities = [Int]()  // Number of KD3Nodes at each level.
        if let root {
            root.density(level: 0, densities: &densities)
        }
        return densities
    }
}

/// POINT POINT POINT POINT POINT POINT POINT POINT POINT POINT POINT
///
/// Nearest Neighbor Objects to Points.
///
extension KD3Tree {

    /// Return the nearest Objects and distances to every Point in an Array.
    ///
    public func nearestNeighbors(points: [Point]) -> [(object: Object, distance: Double)] {

        visits = 0
        return points.compactMap {
            searchNearestNeighbor(to: $0)
        }
    }

    /// Return the nearest Object and its distance to a Point. If the Point has the same
    /// position as an Object that Object is returned.
    ///
    public func nearestNeighbor(point: Point) -> (Object, Double)? {

        visits = 0
        return searchNearestNeighbor(to: point)
    }

    /// Return the nearest Object and its distance to a Point. If the point has the same
    /// position as an Object that Object is returned. This version allows visits to
    /// accumulate.
    ///
    private func searchNearestNeighbor(to point: Point) -> (Object, Double)? {

        var near: KD3Node<Object>?
        var nearDistance = Double.infinity

        nearestNeighbor(point: point, node: root, near: &near, nearDistance: &nearDistance)
        guard let near else {
            return nil
        }
        return (near.object, nearDistance)
    }

    /// Recursive helper that does nearest neighbor to Point searches. It allows visits to
    /// accumulate.
    ///
    /// point: Point         -- the Point we want the nearest object to.
    /// node: KD3Node        -- the next Node to check for closeness.
    /// near: KD3Node        -- the Node that the Object is now closest to.
    /// nearDistance: Double -- the distance to that closest Node.
    ///
    private func nearestNeighbor(point: Point, node: KD3Node<Object>?,
                                 near: inout KD3Node<Object>?,
                                 nearDistance: inout Double) {
        guard let node else {
            return
        }
        visits += 1

        let distance = (point - node.position).length
        if distance < nearDistance {
            nearDistance = distance
            near = node
            if nearDistance == 0.0 {
                return
            }
        }

        let offset = point[node.axis] - node.position[node.axis]
        let nearSide = offset < 0 ? node.left : node.right
        let farSide = offset < 0 ? node.right : node.left

        nearestNeighbor(point: point, node: nearSide, near: &near, nearDistance: &nearDistance)
        if abs(offset) < nearDistance {
            nearestNeighbor(point: point, node: farSide, near: &near, nearDistance: &nearDistance)
        }
    }
}

/// OBJECT OBJECT OBJECT OBJECT OBJECT OBJECT OBJECT OBJECT OBJECT OBJECT OBJECT OBJECT OBJECT

/// Return the nearest Objects to Objects. If the Object is in the tree its nearest neighbor,
/// not itself, is returned.
///
extension KD3Tree {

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

    /// Return the nearest neighbor Object to an Object with its distance. Accumulate visits.
    ///
    private func searchNearestNeighbor(to object: Object) -> (Object, Double)? {

        var near: KD3Node<Object>? = nil
        var nearDistance = Double.infinity

        nearestNeighbor(object: object, node: root, near: &near, nearDistance: &nearDistance)
        if near == nil {
            return nil
        }
        return (near!.object, nearDistance)
    }

    /// Recursive helper used to find nearest neighbor Objects.
    ///
    private func nearestNeighbor(object: Object,  // Object being searched for.
                                 node: KD3Node<Object>?, // Object being checked.
                                 near: inout KD3Node<Object>?, // Current closest object.
                                 nearDistance: inout Double) {  // Current closest distance.

        guard let node else {
            return
        }
        visits += 1
        let axis = node.axis

        let distance = (object.position - node.position).length
        if node.object.name != object.name && distance < nearDistance {
            nearDistance = distance
            near = node
        }
        let objCoord = object.position[axis] // Determine more likely side.
        let nodeCoord = node.position[axis]
        var one: KD3Node<Object>? = nil
        var two: KD3Node<Object>? = nil
        if objCoord < nodeCoord {
            one = node.left
            two = node.right
        } else {
            one = node.right
            two = node.left
        }
        nearestNeighbor(object: object, node: one, near: &near, nearDistance: &nearDistance)
        if let two = two, abs(objCoord - nodeCoord) < nearDistance {
            nearestNeighbor(object: object, node: two, near: &near, nearDistance: &nearDistance)
        }
    }
}

/// K-OBJECTS K-OBJECTS K-OBJECTS K-OBJECTS K-OBJECTS K-OBJECTS K-OBJECTS K-OBJECTS K-OBJECTS

/// Find up to K nearest neighbor objects for each object.
///
extension KD3Tree {
    /// Return up to k nearest neighbors for each object, in input order.
    public func kNearestNeighbors(
        objects: [Object], k: Int
    ) -> [[(object: Object, distance: Double)]] {
        precondition(k >= 0, "k must be nonnegative")
        visits = 0

        return objects.map { searchKNearestNeighbors(to: $0, k: k) }
    }

    /// Return up to k nearest neighbors for one object.
    public func kNearestNeighbors(
        object: Object, k: Int
    ) -> [(object: Object, distance: Double)] {
        precondition(k >= 0, "k must be nonnegative")
        visits = 0

        return searchKNearestNeighbors(to: object, k: k)
    }

    /// Search for one object, adding to the current visit count.
    private func searchKNearestNeighbors(
        to object: Object, k: Int
    ) -> [(object: Object, distance: Double)] {
        guard k > 0 else { return [] }

        var queue = KD3Queue<Object>(size: k)
        kNearestNeighbors(object: object, node: root, queue: &queue)

        return queue.elements.map {
            (object: $0.object, distance: $0.distance)
        }
    }

    /// Visit a node and search its branches for eligible neighbors.
    private func kNearestNeighbors(
        object: Object,
        node: KD3Node<Object>?,
        queue: inout KD3Queue<Object>
    ) {
        guard let node else { return }
        visits += 1

        if node.object.name != object.name {
            let distance = (object.position - node.position).length
            queue.insert(object: node.object, distance: distance)
        }

        let axis = node.axis
        let objectCoord = object.position[axis]
        let nodeCoord = node.position[axis]
        let searchLeftFirst = objectCoord <= nodeCoord

        let nearSide = searchLeftFirst ? node.left : node.right
        let farSide = searchLeftFirst ? node.right : node.left

        kNearestNeighbors(object: object, node: nearSide, queue: &queue)

        let planeDistance = abs(objectCoord - nodeCoord)
        if let farSide, !queue.full || planeDistance < queue.maxDistance {
            kNearestNeighbors(object: object, node: farSide, queue: &queue)
        }
    }
}

extension KD3Tree {
    /// Find up to k nearest neighbors for each point, in input order.
    public func kNearestNeighbors(
        points: [Point], k: Int
    ) -> [[(object: Object, distance: Double)]] {
        precondition(k >= 0, "k must be nonnegative")
        visits = 0

        return points.map { searchKNearestNeighbors(to: $0, k: k) }
    }

    /// Find up to k nearest neighbors for one point.
    public func kNearestNeighbors(
        point: Point, k: Int
    ) -> [(object: Object, distance: Double)] {
        precondition(k >= 0, "k must be nonnegative")
        visits = 0

        return searchKNearestNeighbors(to: point, k: k)
    }

    /// Search for one point, adding to the current visit count.
    private func searchKNearestNeighbors(
        to point: Point, k: Int
    ) -> [(object: Object, distance: Double)] {
        guard k > 0 else { return [] }

        var queue = KD3Queue<Object>(size: k)
        kNearestNeighbors(point: point, node: root, queue: &queue)

        return queue.elements.map {
            (object: $0.object, distance: $0.distance)
        }
    }

    private func kNearestNeighbors(
        point: Point,
        node: KD3Node<Object>?,
        queue: inout KD3Queue<Object>
    ) {
        guard let node else { return }
        visits += 1

        let distance = (point - node.position).length
        queue.insert(object: node.object, distance: distance)

        let axis = node.axis
        let pointCoord = point[axis]
        let nodeCoord = node.position[axis]
        let nearSide = pointCoord <= nodeCoord ? node.left : node.right
        let farSide = pointCoord <= nodeCoord ? node.right : node.left

        kNearestNeighbors(point: point, node: nearSide, queue: &queue)

        if let farSide, !queue.full || abs(pointCoord - nodeCoord) < queue.maxDistance {
            kNearestNeighbors(point: point, node: farSide, queue: &queue)
        }
    }
}



///// Extension for the kNearestNeighbor Point methods.
/////
//extension KD3Tree {
//
//    /// Return the k-nearest Objects with distances to an Array of Points.
//    ///
//    public func kNearestNeighbors(points: [Point], k: Int) -> [([Object], [Double])]? {
//
//        precondition(k > 0, "k must be greater than 0")
//        visits = 0
//        guard !points.isEmpty else { return nil }
//        return points.map { searchKNearestNeighbors(point: $0, k: k) }
//    }
//
//    /// Return the k-nearest Objects with distances to a Point.
//    ///
//    public func kNearestNeighbors(point: Point, k: Int) -> ([Object], [Double])? {
//
//        precondition(k > 0, "k must be greater than 0")
//        visits = 0
//        return searchKNearestNeighbors(point: point, k: k)
//    }
//
//    /// Return the k-nearest Objects with distances to a Point.
//    ///
//    private func searchKNearestNeighbors(point: Point, k: Int) -> ([Object], [Double]) {
//
//        guard k > 0 else { return ([], []) }
//        var queue = KD3Queue<Object>(size: k)
//        kNearestNeighbors(point: point, node: root, queue: &queue)
//
//        return (
//            queue.elements.map { $0.object },
//            queue.elements.map { $0.distance }
//        )
//    }
//
//    /// Recursive helper that does out the k-nearest neighbor Point search.
//    ///
//    private func kNearestNeighbors(point: Point, node: KD3Node<Object>?,
//                                   queue: inout KD3Queue<Object>) {
//
//        if let node {
//            visits += 1
//            let axis = node.axis
//            let distance = (point - node.position).length
//            queue.insert(object: node.object, distance: distance)
//
//            // Find the side of the axis more likely to hold the neighbor.
//            var one: KD3Node<Object>?
//            var two: KD3Node<Object>?
//            if point[axis] <= node.position[axis] {
//                one = node.left
//                two = node.right
//            } else {
//                one = node.right
//                two = node.left
//            }
//            // Search the more likely side of the axis.
//            kNearestNeighbors(point: point, node: one, queue: &queue)
//            // Search the other side if it could hold nearest neighbors.
//            if let two = two {
//                if !queue.full || abs(point[axis] - node.position[axis]) < queue.maxDistance {
//                    kNearestNeighbors(point: point, node: two, queue: &queue)
//                }
//            }
//        }
//    }
//}


///
extension KD3Tree {


     //Recursive method used by the KD3Tree description property.
    private func addNodeDescription (node: KD3Node<Object>,  // Current node to describe.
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

// KD3Queue is a struct for ordered queues of Objects and distances.
struct KD3Queue<Object: Positioned>: CustomStringConvertible {

    // Neighbor is an element of a KD3Queue
    struct Neighbor {
        let object: Object
        let distance: Double
    }

    var elements: [Neighbor] = []
    private let maxSize: Int // Max size of queue.
    var full: Bool { elements.count >= maxSize } // True if queue is full.

    // init initialize a KD3Queue with a max size.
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

    /// Insert an Object into this KD3Queue if there is room or if the distance is less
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

/// Create a balanced KD3Tree from an Array of Objects. This is done by ordering the Array so
/// that a balanced KD3Tree is created by adding Objects in that order.
///
public func balancedTree<Object: Positioned>(objects: [Object]) -> KD3Tree<Object>? {

    var ordered = [Object]() // Objects in the order needed to build a balanced KD3Tree.
    let queue = SortQueue<Object>() // Create first element based on full Array.
    queue.enqueue(element: SortQueueElement<Object>(axis: 0, objects: objects))

    while !queue.empty {
        var element = queue.dequeue() // Get next SortQueueElement from the queue.
        let axis = element.axis // Sort the Objects in the element around the axis.
        element.objects.sort { $0.position[axis] < $1.position[axis] }
        let mid = element.mid // Add the median to the ordered Array.
        let count = element.count
        ordered.append(element.objects[mid])
        if count > 1 { // Put remaining Objects into SortQueueElements and enqueue them onto the SortQueue.
            let left = Array(element.objects[0 ... mid - 1])
            queue.enqueue(element: SortQueueElement<Object>(axis: (axis + 1)%3, objects: left))
        }
        if count > 2 {
            let right = Array(element.objects[mid + 1 ... count - 1])
            queue.enqueue(element: SortQueueElement<Object>(axis: (axis + 1)%3, objects: right))
        }
    }
    // Return a balanced KD3Tree by by inserting the ordered objects into a new KD3Tree.
    return KD3Tree<Object>(objects: ordered)
}

/// Structure for the elements used to create balanced KD3Trees.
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

/// Queue used to create balanced KD3Trees.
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

/// Return the mean and median of an array of Doubles.
///
public func meanAndMedian(numbers: [Double]) -> (average: Double, median: Double) {

    guard numbers.count > 0 else {
        return (0.0, 0.0)
    }
    let average = numbers.reduce(0, +) / Double(numbers.count)
    let sorted = numbers.sorted()
    let medianIndex = numbers.count / 2
    let median = numbers.count.isMultiple(of: 2) ?
    (sorted[medianIndex - 1] + sorted[medianIndex]) / 2 :
    sorted[medianIndex]
    return (average, median)
}
