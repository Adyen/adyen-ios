//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import Adyen
@testable import AdyenCard
@testable import AdyenComponents
@testable import AdyenUI
import PassKit
import XCTest

@MainActor
final class ApplePayComponentFactoryTests: XCTestCase {

    var factory: ApplePayComponentFactory!
    var context: AdyenContext!

    override func setUp() {
        super.setUp()
        factory = ApplePayComponentFactory()
        context = Dummy.context
    }

    override func tearDown() {
        factory = nil
        context = nil
        super.tearDown()
    }

    // MARK: - Default Configuration Tests

    func testDefaultConfiguration_Throws() {
        // Apple Pay has no usable default because merchant identifier and payment request
        // are merchant-specific and cannot be inferred. The factory must signal this
        // explicitly so callers cannot silently fall through.
        XCTAssertThrowsError(try factory.defaultConfiguration()) { error in
            XCTAssertEqual(error as? ApplePayComponent.Error, .missingConfiguration)
        }
    }

    // MARK: - Component Creation Tests

    func testCreate_WithValidConfiguration_ReturnsComponent() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        let configuration = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )

        // When
        let component = try factory.create(
            with: paymentMethod,
            context: context,
            configuration: configuration,
            callbacks: nil
        )

        // Then
        XCTAssertEqual(component.paymentMethod.type, .applePay)
        XCTAssertEqual(component.context.apiContext.clientKey, context.apiContext.clientKey)
    }

    func testCreate_PreservesConfigurationValues() throws {
        // Given
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        let configuration = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )

        // When
        let component = try factory.create(
            with: paymentMethod,
            context: context,
            configuration: configuration,
            callbacks: nil
        )

        // Then
        XCTAssertTrue(component.configuration.allowOnboarding)
    }

    func test_create_withCallbacks_passesThemToComponent() throws {
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        let configuration = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )
        let callbacks = ApplePayCallbacks()
            .onAuthorize { _ in PKPaymentAuthorizationResult(status: .success, errors: nil) }

        let component = try factory.create(
            with: paymentMethod,
            context: context,
            configuration: configuration,
            callbacks: callbacks
        )

        XCTAssertNotNil(component.callbacks.onAuthorize)
    }

    func test_create_withoutCallbacks_usesEmptyCallbacks() throws {
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        let configuration = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )

        let component = try factory.create(
            with: paymentMethod,
            context: context,
            configuration: configuration,
            callbacks: nil
        )

        XCTAssertNil(component.callbacks.onAuthorize)
        XCTAssertNil(component.callbacks.onSelectShippingContact)
        XCTAssertNil(component.callbacks.onSelectShippingMethod)
        XCTAssertNil(component.callbacks.onChangeCouponCode)
        XCTAssertNil(component.callbacks.onSelectPaymentMethod)
    }

    // MARK: - Callbacks Tests

    func test_callbacks_withApplePayCallbacks_returnsLastEntry() throws {
        let store = AdditionalCallbacksStore([
            ApplePayCallbacks(),
            CardCallbacks(),
            ApplePayCallbacks().onChangeCouponCode { _, summaryItems in
                PKPaymentRequestCouponCodeUpdate(paymentSummaryItems: summaryItems)
            }
        ])

        let callbacks = try XCTUnwrap(factory.callbacks(from: store))

        XCTAssertNotNil(callbacks.onChangeCouponCode)
    }

    func test_callbacks_withoutApplePayCallbacks_returnsNil() {
        let store = AdditionalCallbacksStore([CardCallbacks()])

        XCTAssertNil(factory.callbacks(from: store))
    }

    // MARK: - Availability Tests

    func test_isAvailable_withOnboardingAllowed_shouldReturnTrue() throws {
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        let configuration = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )

        XCTAssertTrue(factory.isAvailable(for: paymentMethod, configuration: configuration))
    }

    func test_isAvailable_withNoSupportedNetworksAndOnboardingDisallowed_shouldMatchCreateFailure() throws {
        let paymentMethod = ApplePayPaymentMethodModel(type: .applePay, name: "Apple Pay", brands: [])
        let configuration = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )
        .allowOnboarding(false)

        XCTAssertFalse(factory.isAvailable(for: paymentMethod, configuration: configuration))
        XCTAssertThrowsError(
            try factory.create(with: paymentMethod, context: context, configuration: configuration, callbacks: nil)
        ) { error in
            XCTAssertEqual(error as? ApplePayComponent.Error, .userCannotMakePayment)
        }
    }

    func test_isAvailable_withNoSupportedNetworksAndOnboardingAllowed_shouldMatchCreateFailure() throws {
        let paymentMethod = ApplePayPaymentMethodModel(type: .applePay, name: "Apple Pay", brands: [])
        let configuration = try ApplePayConfiguration(
            paymentRequest: Dummy.createTestApplePayPaymentRequest()
        )
        .allowOnboarding(true)

        XCTAssertFalse(factory.isAvailable(for: paymentMethod, configuration: configuration))
        XCTAssertThrowsError(
            try factory.create(with: paymentMethod, context: context, configuration: configuration, callbacks: nil)
        ) { error in
            XCTAssertEqual(error as? ApplePayComponent.Error, .userCannotMakePayment)
        }
    }

    func test_isAvailable_shouldNotAssignSupportedNetworksToPaymentRequest() throws {
        let paymentMethod = try XCTUnwrap(createApplePayPaymentMethod())
        let paymentRequest = Dummy.createTestApplePayPaymentRequest()
        paymentRequest.supportedNetworks = []
        let configuration = try ApplePayConfiguration(paymentRequest: paymentRequest)

        XCTAssertTrue(factory.isAvailable(for: paymentMethod, configuration: configuration))
        XCTAssertTrue(paymentRequest.supportedNetworks.isEmpty)

        let component = try factory.create(with: paymentMethod, context: context, configuration: configuration, callbacks: nil)
        XCTAssertEqual(
            paymentRequest.supportedNetworks,
            try ApplePayComponent.validatedSupportedNetworks(for: paymentMethod, configuration: configuration)
        )
        XCTAssertTrue(component.viewController is ApplePayButtonViewController)
    }

    // MARK: - Type Conformance Tests

    func testFactory_ConformsToPaymentComponentFactory() {
        XCTAssertNotNil(factory as any PaymentComponentFactory)
    }

    // MARK: - Helper Methods

    private func createApplePayPaymentMethod() -> ApplePayPaymentMethodModel? {
        try? AdyenCoder.decode(applePayDictionary) as ApplePayPaymentMethodModel
    }
}
