//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Contains details supplied by a component. These details are used to initiate or complete a payment.
public protocol Details: OpaqueEncodable {}

/// Contains the payment details entered by the user to complete payment with chosen payment method.
public protocol PaymentMethodDetails: Details {
    
    @_spi(AdyenInternal)
    var checkoutAttemptId: String? { get set }
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    var sdkData: String? { get set }
}

public extension PaymentMethodDetails {

    /// This default implementation has to be provided to be able to build with `BUILD_LIBRARY_FOR_DISTRIBUTION` enabled
    ///
    /// - Warning: Access will cause an failure in debug mode to assure the correct implementation of the `PaymentMethodDetails` protocol
    @_spi(AdyenInternal)
    var checkoutAttemptId: String? {
        get {
            let message = "`@_spi(AdyenInternal) var checkoutAttemptId: String?` needs to be provided on `\(String(describing: Self.self))`"
            Task { @MainActor in
                AdyenAssertion.assertionFailure(message: message)
            }
            
            return "do-not-track"
        }
        // swiftlint:disable:next unused_setter_value
        set {
            let message = "`@_spi(AdyenInternal) var checkoutAttemptId: String?` needs to be provided on `\(String(describing: Self.self))`"
            Task { @MainActor in
                AdyenAssertion.assertionFailure(message: message)
            }
        }
    }
}

/// Contains additional details that were retrieved to complete a payment.
public protocol AdditionalDetails: Details {}
