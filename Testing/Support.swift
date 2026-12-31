//
//  Support.swift
//  This file has support functions used by the main program to read AstroBodies, build
//  balanced and unbalanced KD3Trees and KDTrees, find nearest neighbors in various ways,
//  and test that the nearest neighbor functions work properly.
//
//  Created by Thomas Wetmore on 19 January 2025.
//  Last changed on 30 December 2026.
//

import Foundation
import KuiperLib

/// Read an MPC orbital file and return the Array of AstroBodies extracted.
///
func getAstroBodiesFromMPCFile(_ path: String, time: AstroTime) throws -> [AstroBody] {

	print("===================================================")
	printLog("Reading AstroBodies from: \(path)")
	let bodies: [AstroBody] = try getMPCBodiesFrom(path: path)
	printLog("Read \(bodies.count) bodies from the file.")
	// Compute and set the heliocentric coordinates for the bodies.
	printLog("Computing heliocentric coordinates for \(time).")
    return bodies.map { original in
        let body = original
        body.setHeliocentric(time: time)
        return body
    }
}

/// Create a balanced KD3Tree<AstroBody> from an Array of AstroBodies.
///
//func createBalancedTree(_ bodies: [AstroBody]) -> KD3Tree<AstroBody>? {
//
//	guard let balancedTree = balancedKD3Tree(objects: bodies) else {
//		printLog("Error: balanced tree is nil.")
//		return nil
//	}
//	printLog("Balanced tree has \(balancedTree.count) elements.")
//    printLog("Density of balanced tree: \(balancedTree.density())")
//	if showBalancedTree {
//		if balancedTree.count > 0 {
//			printLog("Contents of the balanced tree:")
//			printLog("\(balancedTree.description)")
//		} else {
//			printLog("Error: balanced tree is empty.")
//			return nil
//		}
//	}
//	return balancedTree
//}

/// Create an unbalanced KD3Tree<AstroBody> from an Array of AstroBodies.
///
func createUnbalancedTree(_ bodies: [AstroBody]) -> KD3Tree<AstroBody>? {

	printLog("CREATING UNBALANCED TREE")
	let unbalancedTree = KD3Tree<AstroBody>(objects: bodies)
    if unbalancedTree.count == 0 {
		printLog("Error: unbalanced tree is empty.")
		return nil
	}
    printLog("Unbalanced tree has \(unbalancedTree.count) nodes.")
    printLog("Density of unbalanced tree: \(unbalancedTree.density())")
//	if showUnbalancedTree {
//		if unbalancedTree.count > 0 {
//			printLog("Contents of the unbalanced tree:")
//			printLog("\(unbalancedTree.description)")
//		} else {
//			printLog("Error: unbalanced tree is empty.")
//			return nil
//		}
//	}
	return unbalancedTree
}
