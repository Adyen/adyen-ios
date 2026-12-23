//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import AdyenActions
import AdyenCard
import AdyenDropIn

@MainActor
extension CheckoutComponentBuilder {

    // swiftlint:disable:next function_parameter_count
    package static func buildDropIn(
        paymentMethods: PaymentMethodsModel,
        configuration: CheckoutConfiguration,
        context: AdyenContext,
        actionComponentConfiguration: CheckoutActionComponent.Configuration,
        storedPaymentMethodManagementCapability: StoredPaymentMethodManagementCapability?,
        paymentComponentProvider: DropInPaymentComponentProvider
    ) -> DropInComponent {
        var dropInConfiguration = configuration.dropInConfiguration
        dropInConfiguration.theme = configuration.theme
        dropInConfiguration.localizationProvider = configuration.localizationProvider
        dropInConfiguration.supportedCardBrands = (configuration.configurations[.payment(.scheme)] as? CardConfiguration)?
            .supportedCardBrands

        return DropInComponent(
            paymentMethods: paymentMethods,
            context: context,
            configuration: dropInConfiguration,
            actionComponentConfiguration: actionComponentConfiguration,
            storedPaymentMethodManagementCapability: storedPaymentMethodManagementCapability,
            paymentComponentProvider: paymentComponentProvider
        )
    }
}
