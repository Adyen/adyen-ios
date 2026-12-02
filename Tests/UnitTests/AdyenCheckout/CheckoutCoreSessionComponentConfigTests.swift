//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenCard
@testable import AdyenCheckout
@testable import AdyenComponents
@testable import AdyenSession
import XCTest

/// Tests that Checkout assembly applies session-driven component configuration before component initialization.
@MainActor
final class CheckoutCoreSessionComponentConfigTests: XCTestCase {

    private var paymentMethods: PaymentMethodsModel!
    private var configuration: CheckoutConfiguration!

    override func setUp() {
        super.setUp()
        let paymentMethodsDictionary: [String: Any] = ["paymentMethods": [creditCardDictionary, achDirectDebit]]
        paymentMethods = try! AdyenCoder.decode(paymentMethodsDictionary) as PaymentMethodsModel
        configuration = CheckoutConfiguration(
            apiContext: Dummy.apiContext,
            analyticsApiContext: nil,
            analyticsConfiguration: .init()
        )
    }

    // MARK: - Card component configuration

    func test_cardComponent_sessionFlow_installmentConfiguration_appliedFromSession() throws {
        let installments = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(maxInstallments: 6)
        )
        let sut = makeSessionCheckoutCore(installmentOptions: installments)

        let component = try sut.createPaymentComponent(for: paymentMethod(ofType: .scheme, in: sut))
        let cardComponent = try XCTUnwrap(component.paymentComponent as? CardComponent)

        XCTAssertEqual(cardComponent.configuration.installmentConfiguration, installments)
    }

    func test_cardComponent_sessionFlow_showStorePaymentMethod_falseAppliedFromSession() throws {
        let sut = makeSessionCheckoutCore(enableStoreDetails: false)

        let component = try sut.createPaymentComponent(for: paymentMethod(ofType: .scheme, in: sut))
        let cardComponent = try XCTUnwrap(component.paymentComponent as? CardComponent)

        XCTAssertFalse(cardComponent.configuration.showStorePaymentMethod)
    }

    func test_cardComponent_sessionFlow_showStorePaymentMethod_trueAppliedFromSession() throws {
        let sut = makeSessionCheckoutCore(enableStoreDetails: true)

        let component = try sut.createPaymentComponent(for: paymentMethod(ofType: .scheme, in: sut))
        let cardComponent = try XCTUnwrap(component.paymentComponent as? CardComponent)

        XCTAssertTrue(cardComponent.configuration.showStorePaymentMethod)
    }

    func test_cardComponent_advancedFlow_merchantInstallments_notClobbered() throws {
        let merchantInstallments = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(maxInstallments: 12, plans: [.regular, .revolving])
        )
        configuration.configurations[.payment(.scheme)] = CardConfiguration()
            .installmentConfiguration(merchantInstallments)
        let sut = makeAdvancedCheckoutCore()

        // When
        let component = try sut.createPaymentComponent(for: paymentMethod(ofType: .scheme, in: sut))
        let cardComponent = try XCTUnwrap(component.paymentComponent as? CardComponent)

        XCTAssertEqual(cardComponent.configuration.installmentConfiguration, merchantInstallments)
    }

    func test_cardComponent_advancedFlow_showStorePaymentMethod_notClobbered() throws {
        configuration.configurations[.payment(.scheme)] = CardConfiguration()
            .showStorePaymentMethod(false)
        let sut = makeAdvancedCheckoutCore()

        // When
        let component = try sut.createPaymentComponent(for: paymentMethod(ofType: .scheme, in: sut))
        let cardComponent = try XCTUnwrap(component.paymentComponent as? CardComponent)

        XCTAssertFalse(cardComponent.configuration.showStorePaymentMethod)
    }

    func test_cardComponent_sessionFlow_splitCreditAndDebit_bothReceiveSessionConfiguration() throws {
        let json = """
        {
          "paymentMethods": [
            {
              "type": "scheme",
              "name": "Credit Card",
              "brands": ["visa", "mc"],
              "fundingSource": "credit"
            },
            {
              "type": "scheme",
              "name": "Debit Card",
              "brands": ["mc", "visa"],
              "fundingSource": "debit"
            }
          ]
        }
        """
        let splitPaymentMethods = try JSONDecoder().decode(PaymentMethodsModel.self, from: XCTUnwrap(json.data(using: .utf8)))
        let installments = InstallmentConfiguration(
            defaultOptions: InstallmentOptions(maxInstallments: 6)
        )
        let sut = makeSessionCheckoutCore(
            paymentMethods: splitPaymentMethods,
            installmentOptions: installments,
            enableStoreDetails: false
        )

        let cards = sut.publicPaymentMethods.regular.compactMap { $0 as? CardPaymentMethod }
        let credit = try XCTUnwrap(cards.first { $0.fundingSource == "credit" })
        let debit = try XCTUnwrap(cards.first { $0.fundingSource == "debit" })

        let creditComponent = try XCTUnwrap(try sut.createPaymentComponent(for: credit).paymentComponent as? CardComponent)
        let debitComponent = try XCTUnwrap(try sut.createPaymentComponent(for: debit).paymentComponent as? CardComponent)

        XCTAssertEqual(creditComponent.configuration.installmentConfiguration, installments)
        XCTAssertEqual(debitComponent.configuration.installmentConfiguration, installments)
        XCTAssertFalse(creditComponent.configuration.showStorePaymentMethod)
        XCTAssertFalse(debitComponent.configuration.showStorePaymentMethod)
        XCTAssertEqual((creditComponent.paymentMethod as? CardPaymentMethodModel)?.fundingSource, .credit)
        XCTAssertEqual((debitComponent.paymentMethod as? CardPaymentMethodModel)?.fundingSource, .debit)
    }

    // MARK: - ACH component configuration

    func test_achComponent_sessionFlow_showStorePaymentMethod_falseAppliedFromSession() throws {
        let sut = makeSessionCheckoutCore(enableStoreDetails: false)

        let component = try sut.createPaymentComponent(for: paymentMethod(ofType: .achDirectDebit, in: sut))
        let achComponent = try XCTUnwrap(component.paymentComponent as? ACHDirectDebitComponent)

        XCTAssertFalse(achComponent.configuration.showStorePaymentMethod)
    }

    func test_achComponent_advancedFlow_showStorePaymentMethod_notClobbered() throws {
        configuration.configurations[.payment(.achDirectDebit)] = ACHDirectDebitConfiguration()
            .showStorePaymentMethod(false)
        let sut = makeAdvancedCheckoutCore()

        let component = try sut.createPaymentComponent(for: paymentMethod(ofType: .achDirectDebit, in: sut))
        let achComponent = try XCTUnwrap(component.paymentComponent as? ACHDirectDebitComponent)

        XCTAssertFalse(achComponent.configuration.showStorePaymentMethod)
    }

    // MARK: - Helpers

    private func paymentMethod(ofType type: PaymentMethodType, in core: CheckoutCore) throws -> any PaymentMethod {
        try XCTUnwrap(core.publicPaymentMethods.regular.first { $0.type == type })
    }

    private func makeSessionCheckoutCore(
        paymentMethods customPaymentMethods: PaymentMethodsModel? = nil,
        installmentOptions: InstallmentConfiguration? = nil,
        enableStoreDetails: Bool = true
    ) -> CheckoutCore {
        let resolvedPaymentMethods = customPaymentMethods ?? paymentMethods!
        let session = AdyenSessionMock(state: .init(
            data: "test_data",
            identifier: "test_id",
            countryCode: "US",
            shopperLocale: "en_US",
            amount: Dummy.amount,
            paymentMethods: resolvedPaymentMethods,
            responseConfiguration: .init(
                installmentOptions: installmentOptions,
                enableStoreDetails: enableStoreDetails
            )
        ))
        let callbacks = CheckoutCallbacks.test()
        return CheckoutCore(
            configuration: configuration,
            session: session,
            paymentMethods: resolvedPaymentMethods,
            adyenContext: Dummy.context,
            resultCallbacks: callbacks,
            callbackHandler: BeforeSubmitCallbackHandler(
                handler: SessionCallbackHandler(session: session),
                session: session,
                callbacks: callbacks
            )
        )
    }

    private func makeAdvancedCheckoutCore() -> CheckoutCore {
        let callbacks = AdvancedCheckoutCallbacks.test()
        return CheckoutCore(
            configuration: configuration,
            paymentMethods: paymentMethods,
            adyenContext: Dummy.context,
            resultCallbacks: callbacks,
            callbackHandler: AdvancedCallbackHandler(callbacks: callbacks)
        )
    }
}
