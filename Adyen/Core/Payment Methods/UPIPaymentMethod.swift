//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// UPI  payment method.
public struct UPIPaymentMethodModel: PaymentMethodModel {

    public let type: PaymentMethodType

    public let name: String

    /// The available UPI apps.
    public let apps: [Issuer]?

    // MARK: - Private

    private enum CodingKeys: String, CodingKey {
        case type
        case name
        case apps
    }

}

// MARK: - PaymentComponentBuildable

extension UPIPaymentMethodModel: PaymentComponentBuildable {
    package func buildComponent(using builder: any PaymentComponentBuilder) -> PaymentComponent? {
        builder.build(paymentMethod: self)
    }
}
