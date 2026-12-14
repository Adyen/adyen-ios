//
// Copyright (c) 2023 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen

/// Contains the details supplied by the UPI component.
package struct UPIComponentDetails: PaymentMethodDetails {

    package var checkoutAttemptId: String?

    ///  Selected flow type
    package let type: String

    ///  The entered virtual payment address
    package let virtualPaymentAddress: String?

    ///  The selected UPI app
    package let appId: String?
    
    /// An encoded string containing important SDK-specific data.
    /// It is recommended to pass this field to your server to ensure maximum performance and reliability.
    package var sdkData: String?

    /// Initializes the UPI Component Details.
    /// - Parameters:
    ///   - type: UPI flow type.
    ///   - virtualPaymentAddress: Virtual payment address entered by user.
    package init(
        type: String,
        virtualPaymentAddress: String? = nil,
        appId: String? = nil
    ) {
        self.type = type
        self.virtualPaymentAddress = virtualPaymentAddress
        self.appId = appId
    }
}
