//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Provides access to injected dependencies.
@MainActor
package struct AdyenDependencyValues {

    /// The currently injected values
    fileprivate static var current = AdyenDependencyValues()

    /// Stores the testValues during ``overrideTestValues(_:)``
    private var storage: [ObjectIdentifier: any Sendable] = [:]
    
    /// A subscript for updating the `currentValue` of `AdyenDependencyKey` instances.
    public subscript<K>(key: K.Type) -> K.Value where K: AdyenDependencyKey {
        get {
            let override = (storage[ObjectIdentifier(key)] as? K.Value)
            
            #if canImport(XCTest)
                if override != nil {
                    print("No test value override provided for \(key)")
                }
            #endif
            
            return override ?? key.liveValue
        }
        set {
            storage[ObjectIdentifier(key)] = newValue
        }
    }
    
    /// A static subscript accessor for updating and references dependencies directly.
    ///
    /// Used only by ``AdyenDependency`` to get the current value for a dependency
    fileprivate subscript<T>(_ keyPath: KeyPath<AdyenDependencyValues, T>) -> T {
        self[keyPath: keyPath]
    }
    
    /// Supply custom test values for specific dependencies.
    ///
    /// To supply test values for a whole class, override the values in `setUp`
    /// and restore them in `tearDown` like:
    /// ```swift
    /// override func setUp() async throws {
    ///     try await super.setUp()
    ///     AdyenDependencyValues.overrideTestValues {
    ///         $0.dependencyToOverride = TestDependency()
    ///     }
    /// }
    ///
    /// override func tearDown() async throws {
    ///     AdyenDependencyValues.resetTestValues()
    ///     try await super.tearDown()
    /// }
    /// ```
    internal static func overrideTestValues(_ setup: (inout AdyenDependencyValues) -> Void) {
        var testValues = AdyenDependencyValues()
        setup(&testValues)
        
        current = testValues
    }
    
    internal static func resetTestValues() {
        current = AdyenDependencyValues()
    }
}

// MARK: - Property wrapper

@propertyWrapper
@MainActor
package struct AdyenDependency<T> {
    private let keyPath: KeyPath<AdyenDependencyValues, T>
    public var wrappedValue: T {
        AdyenDependencyValues.current[keyPath]
    }
    
    public init(_ keyPath: KeyPath<AdyenDependencyValues, T>) {
        self.keyPath = keyPath
    }
}

// MARK: - DependencyKey Protocol

@MainActor
package protocol AdyenDependencyKey {
    associatedtype Value: Sendable
    static var liveValue: Self.Value { get }
}
