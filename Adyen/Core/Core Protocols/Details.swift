//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Contains the payment details entered by the user to complete payment with chosen payment method.
package protocol PaymentMethodDetails: Encodable {

    var checkoutAttemptId: String? { get set }

    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    var sdkData: String? { get set }
}

/// Contains additional details that were retrieved to complete a payment.
public protocol AdditionalDetails: Encodable, Sendable {}
