//
//  Utilities.swift
//  KuiperLib
//
//  Created by Thomas Wetmore on 13 December 2026.
//  Last changed on 13 December 2026.
//

import Foundation

/// Utility function. Takes any function. Runs the function. Returns the value returned
/// by the function and the time taken to run the function.
///
public func timed<Value>(_ operation: () -> Value) -> (value: Value, elapsed: Duration) {
    
    let clock = ContinuousClock()
    let start = clock.now
    let value = operation()
    let elapsed = start.duration(to: clock.now)
    return (value: value, elapsed: elapsed)
}



public func printLog(_ message: String) {

    print("\(logTime()): \(message)")
}
