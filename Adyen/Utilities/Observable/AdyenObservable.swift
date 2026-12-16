//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Wraps a value to make it observable.
/// Note: When the `wrappedValue` is updated, the observable will only publish the new value to subscribers
///       if it is not equal to the previous value.
// TODO: V6 Convert to package
@propertyWrapper
open class AdyenObservable<ValueType: Equatable>: EventPublisher {
    
    /// Initializes the observable.
    ///
    /// - Parameter value: The initial value.
    public init(_ value: ValueType) {
        self.wrappedValue = value
    }

    // MARK: - Value

    /// The value being observed.
    open var wrappedValue: ValueType {
        didSet {
            guard wrappedValue != oldValue else { return }
            
            publish(wrappedValue)
        }
    }
    
    // MARK: - Event Publisher

    /// The event published by the observable.
    /// Contains the new value.
    public typealias Event = ValueType

    /// The event handlers attached to the observable.
    package var eventHandlers = [EventHandlerToken: EventHandler<Event>]()

    /// The observable itself, accessed with the `$` prefix.
    open var projectedValue: AdyenObservable {
        self
    }
    
    @_spi(AdyenInternal)
    public let eventHandlersLock: NSLock = .init()

}
