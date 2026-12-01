//
// Copyright (c) 2022 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import Foundation

// TODO: These configurations may be removed/changed to fit the new configuration structure.

/// The configuration of any component that can contain shopper information.
package protocol AnyPersonalInformationConfiguration {
    
    /// The shopper information to be prefilled.
    var shopperInformation: PrefilledShopperInformation? { get }
}

/// Any component's most basic configuration.
package struct BasicComponentConfiguration: PaymentComponentConfiguration {

    /// `BasicComponentConfiguration` is shared across multiple different payment method types,
    /// so this value is not tied to a specific `PaymentMethodType`. It is only used as a fallback
    /// key when no explicit per-payment-method-type configuration has been registered.
    package var componentType: CheckoutComponentType = .payment(PaymentMethodType(rawValue: ""))

    /// The UI style of the component.
    package var style: FormComponentStyle

    /// The theming to apply to the component's UI.
    package var theme: CheckoutTheme

    /// A Boolean value that determines whether the payment button is displayed. Defaults to `true`.
    package var showsSubmitButton: Bool

    /// Indicates the localization parameters, leave it nil to use the default parameters.
    package var localizationParameters: LocalizationParameters?

    package var localizationProvider: (any CheckoutLocalizationProvider)?

    /// Initializes a new instance of `BasicComponentConfiguration`
    ///
    /// - Parameters:
    ///   - style: The form style.
    ///   - showsSubmitButton: Boolean value that determines whether the payment button is displayed.
    ///   Defaults to `true`.
    ///   - localizationParameters: The localization parameters.
    @MainActor
    package init(
        style: FormComponentStyle? = nil,
        showsSubmitButton: Bool = true
    ) {
        self.init(
            style: style,
            showsSubmitButton: showsSubmitButton,
            localizationParameters: nil
        )
    }

    @MainActor
    package init(
        style: FormComponentStyle? = nil,
        showsSubmitButton: Bool = true,
        localizationParameters: LocalizationParameters? = nil
    ) {
        self.style = style ?? FormComponentStyle()
        self.theme = .init()
        self.showsSubmitButton = showsSubmitButton
        self.localizationParameters = localizationParameters
    }

}

/// The concrete configuration of any component that can contain shopper information.
package struct PersonalInformationConfiguration: AnyPersonalInformationConfiguration {

    /// The UI style of the component.
    package var style: FormComponentStyle

    /// The theming to apply to the component's UI.
    package var theme: CheckoutTheme

    /// A Boolean value that determines whether the payment button is displayed. Defaults to `true`.
    package let showsSubmitButton: Bool

    package var shopperInformation: PrefilledShopperInformation?

    package var localizationParameters: LocalizationParameters?

    /// Initializes a new instance of `PersonalInformationConfiguration`
    ///
    /// - Parameters:
    ///   - style: The form style.
    ///   - showsSubmitButton: Boolean value that determines whether the payment button is displayed.
    ///   Defaults to `true`.
    ///   - shopperInformation: The shopper information to be prefilled.
    ///   - localizationParameters: The localization parameters.
    @MainActor
    package init(
        style: FormComponentStyle? = nil,
        showsSubmitButton: Bool = true,
        shopperInformation: PrefilledShopperInformation? = nil
    ) {
        self.init(
            style: style,
            showsSubmitButton: showsSubmitButton,
            shopperInformation: shopperInformation,
            localizationParameters: nil
        )
    }

    @MainActor
    package init(
        style: FormComponentStyle? = nil,
        showsSubmitButton: Bool = true,
        shopperInformation: PrefilledShopperInformation? = nil,
        localizationParameters: LocalizationParameters? = nil
    ) {
        self.style = style ?? FormComponentStyle()
        self.theme = .init()
        self.showsSubmitButton = showsSubmitButton
        self.shopperInformation = shopperInformation
        self.localizationParameters = localizationParameters
    }

}
