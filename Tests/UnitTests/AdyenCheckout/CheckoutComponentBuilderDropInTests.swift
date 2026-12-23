//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenCard
@testable import AdyenCheckout
@testable import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import Foundation
import XCTest

@MainActor
final class CheckoutComponentBuilderDropInTests: XCTestCase {

    func test_buildDropIn_shouldResolveCheckoutPresentationConfiguration() {
        let provider = DropInBuilderLocalizationProviderMock()
        let theme = CheckoutTheme(colors: CheckoutColors(primary: .yellow))
        var checkoutConfiguration = CheckoutConfiguration(
            apiContext: Dummy.apiContext,
            analyticsApiContext: nil,
            analyticsConfiguration: .init()
        )
        checkoutConfiguration = checkoutConfiguration
            .localizationProvider(provider)
            .theme(theme)
        checkoutConfiguration.dropInConfiguration = DropInConfiguration()
            .hideStoredPaymentMethods(true)

        let dropIn = CheckoutComponentBuilder.buildDropIn(
            paymentMethods: PaymentMethodsModel(regular: [], stored: []),
            configuration: checkoutConfiguration,
            context: Dummy.context,
            actionComponentConfiguration: .init(),
            storedPaymentMethodManagementCapability: nil,
            paymentComponentProvider: DropInPaymentComponentProvider(
                isAvailable: { _ in false },
                build: { _ in
                    throw CheckoutError(code: .paymentMethodFailure, message: "Not used by this test.")
                }
            )
        )

        XCTAssertTrue(dropIn.configuration.hideStoredPaymentMethods)
        XCTAssertEqual(dropIn.configuration.theme.colors.primary, .yellow)
        XCTAssertTrue(dropIn.configuration.localizationProvider as AnyObject === provider)
        XCTAssertNil(checkoutConfiguration.dropInConfiguration.localizationProvider)
    }

    func test_buildDropIn_withConfiguredCardBrands_shouldPassConfiguredBrandsToDropInConfiguration() {
        var checkoutConfiguration = makeCheckoutConfiguration()
        checkoutConfiguration.configurations[.payment(.scheme)] = CardConfiguration().supportedCardBrands([.visa])

        let dropIn = makeDropIn(configuration: checkoutConfiguration)

        XCTAssertEqual(dropIn.configuration.supportedCardBrands, [.visa])
    }

    func test_buildDropIn_withoutCardConfiguration_shouldNotSetSupportedCardBrands() {
        let dropIn = makeDropIn(configuration: makeCheckoutConfiguration())

        XCTAssertNil(dropIn.configuration.supportedCardBrands)
    }

    private func makeCheckoutConfiguration() -> CheckoutConfiguration {
        CheckoutConfiguration(
            apiContext: Dummy.apiContext,
            analyticsApiContext: nil,
            analyticsConfiguration: .init()
        )
    }

    private func makeDropIn(configuration: CheckoutConfiguration) -> DropInComponent {
        CheckoutComponentBuilder.buildDropIn(
            paymentMethods: PaymentMethodsModel(regular: [], stored: []),
            configuration: configuration,
            context: Dummy.context,
            actionComponentConfiguration: .init(),
            storedPaymentMethodManagementCapability: nil,
            paymentComponentProvider: DropInPaymentComponentProvider(
                isAvailable: { _ in false },
                build: { _ in
                    throw CheckoutError(code: .paymentMethodFailure, message: "Not used by this test.")
                }
            )
        )
    }
}

private final class DropInBuilderLocalizationProviderMock: CheckoutLocalizationProvider {

    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        nil
    }
}
