//
// Copyright (c) 2022 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// An issuer (typically a bank) in an issuer list payment method.
public struct Issuer: Codable, CustomStringConvertible, Equatable {

    /// The unique identifier of the issuer.
    public let identifier: String

    /// The name of the issuer.
    public let name: String

    public var description: String {
        name
    }

    // MARK: - Coding
    
    private enum CodingKeys: String, CodingKey {
        case identifier = "id"
        case name
    }

}

/// Online Banking  payment method.
package struct OnlineBankingPaymentMethodModel: PaymentMethodModel {

    package let type: PaymentMethodType

    package let name: String

    /// The available issuers.
    package let issuers: [Issuer]

    // MARK: - Private

    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case issuers
    }

}

// MARK: - PaymentComponentBuildable

extension OnlineBankingPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
