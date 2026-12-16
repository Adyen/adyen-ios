//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Used as a singleton to update the sessionId
package final class AnalyticsForSession {
    
    /// Needed to be able to determine if using session
    package static var sessionId: String?
    
    private init() { /* Private empty init */ }
}

/// A protocol that defines the events that can occur under Checkout Analytics.
package protocol AnalyticsEvent: Encodable {
    var timestamp: Int { get }
    
    var component: String { get }
    
    var id: String { get }
}

package enum AnalyticsEventTarget: String, Encodable {
    case cardNumber = "card_number"
    case expiryDate = "expiry_date"
    case securityCode = "security_code"
    case holderName = "holder_name"
    case dualBrandButton = "dual_brand_button"
    case boletoSocialSecurityNumber = "social_security_number"
    case taxNumber = "tax_number"
    case authPassWord = "password"
    case addressStreet = "street"
    case addressHouseNumber = "house_number_or_name"
    case addressCity = "city"
    case addressPostalCode = "postal_code"
    case issuerList = "list"
    case listSearch = "list_search"
    case storedPaymentRemoveButton = "stored_payment_method_remove_button"
}

/// A configuration object that defines the behavior for the analytics.
public struct AnalyticsConfiguration {

    // MARK: - Properties

    /// A Boolean value that determines whether the SDK sends analytics events.
    ///
    /// When `false`, the SDK sends only the initial analytics call and no further events.
    public let isEnabled: Bool

    // MARK: - Initializers
    
    /// Creates an analytics configuration.
    ///
    /// - Parameter isEnabled: Whether the SDK sends analytics events. The default is `true`.
    public init(isEnabled: Bool = true) {
        self.isEnabled = isEnabled
    }
}

/// Additional fields to be provided with an ``InitialAnalyticsRequest``
package struct AdditionalAnalyticsFields {
    /// The amount of the payment
    package let amount: Amount?
    
    package let sessionId: String?
    
    package init(amount: Amount?, sessionId: String?) {
        self.amount = amount
        self.sessionId = sessionId
    }
}

/// Describes the levels that determine which analytics calls are made.
internal enum AnalyticsLevel: String, Encodable {
    
    /// Indicates all analytics are enabled.
    case all
    
    /// Indicates only the initial call is enabled.
    case initial
}

extension AnalyticsConfiguration {
    
    internal var analyticsLevel: AnalyticsLevel {
        isEnabled ? .all : .initial
    }
}
