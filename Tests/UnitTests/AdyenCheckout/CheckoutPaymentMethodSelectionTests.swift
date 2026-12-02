//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import Adyen
@testable import AdyenCard
@testable import AdyenCheckout
@testable import AdyenComponents
@testable import AdyenUI
import XCTest

@MainActor
final class CheckoutPaymentMethodSelectionTests: XCTestCase {

    // MARK: - Split credit / debit scheme (VAL-CHECKOUT-004, VAL-CHECKOUT-006)

    func test_createPaymentComponent_withCreditAndDebitSchemeEntries_buildsCardComponentForEachEntry() throws {
        let (checkout, _) = try makeCheckout(json: Self.splitCardsJSON)

        let cards = checkout.paymentMethods.regular.compactMap { $0 as? CardPaymentMethod }
        XCTAssertEqual(cards.count, 2)

        let credit = try XCTUnwrap(cards.first { $0.fundingSource == .credit })
        let debit = try XCTUnwrap(cards.first { $0.fundingSource == .debit })
        XCTAssertNotEqual(credit.id, debit.id)
        XCTAssertEqual(credit.name, "Credit Card")
        XCTAssertEqual(debit.name, "Debit Card")

        XCTAssertTrue(checkout.isPaymentMethodAvailable(for: credit))
        XCTAssertTrue(checkout.isPaymentMethodAvailable(for: debit))

        let creditComponent = try checkout.createPaymentComponent(for: credit)
        let debitComponent = try checkout.createPaymentComponent(for: debit)

        XCTAssertTrue(creditComponent.paymentComponent is CardComponent)
        XCTAssertTrue(debitComponent.paymentComponent is CardComponent)

        let creditModel = try XCTUnwrap(creditComponent.paymentComponent.paymentMethod as? CardPaymentMethodModel)
        let debitModel = try XCTUnwrap(debitComponent.paymentComponent.paymentMethod as? CardPaymentMethodModel)
        XCTAssertEqual(creditModel.fundingSource, .credit)
        XCTAssertEqual(debitModel.fundingSource, .debit)
    }

    func test_createPaymentComponent_withReversedCreditAndDebitOrder_preservesOrderAndResolvesEachEntry() throws {
        let (checkout, _) = try makeCheckout(json: Self.reversedSplitCardsJSON)

        XCTAssertEqual(checkout.paymentMethods.regular.map(\.name), ["Debit Card", "Credit Card"])

        let cards = checkout.paymentMethods.regular.compactMap { $0 as? CardPaymentMethod }
        let credit = try XCTUnwrap(cards.first { $0.fundingSource == .credit })
        let debit = try XCTUnwrap(cards.first { $0.fundingSource == .debit })

        let creditComponent = try checkout.createPaymentComponent(for: credit)
        let debitComponent = try checkout.createPaymentComponent(for: debit)

        let creditModel = try XCTUnwrap(creditComponent.paymentComponent.paymentMethod as? CardPaymentMethodModel)
        let debitModel = try XCTUnwrap(debitComponent.paymentComponent.paymentMethod as? CardPaymentMethodModel)
        XCTAssertEqual(creditModel.fundingSource, .credit)
        XCTAssertEqual(debitModel.fundingSource, .debit)
    }

    // MARK: - Gift card brands (VAL-CHECKOUT-005, VAL-CHECKOUT-006)

    func test_registry_withTwoGiftCardBrands_resolvesEachIdToItsBrandAndRejectsControllerCreation() throws {
        let (checkout, core) = try makeCheckout(json: Self.giftCardsJSON)

        let entries = checkout.paymentMethods.regular
        XCTAssertEqual(entries.count, 2)
        XCTAssertEqual(entries.map(\.type), [.giftCard, .giftCard])
        XCTAssertEqual(entries.map(\.name), ["Givex", "SVS"])

        let givex = try XCTUnwrap(entries.first { $0.name == "Givex" })
        let svs = try XCTUnwrap(entries.first { $0.name == "SVS" })
        XCTAssertNotEqual(givex.id, svs.id)
        XCTAssertNil(givex as? CardPaymentMethod)
        XCTAssertNil(svs as? CardPaymentMethod)

        let givexModel = try XCTUnwrap(core.modelLookup[givex.id] as? GiftCardPaymentMethodModel)
        let svsModel = try XCTUnwrap(core.modelLookup[svs.id] as? GiftCardPaymentMethodModel)
        XCTAssertEqual(givexModel.brand, "givex")
        XCTAssertEqual(svsModel.brand, "svs")

        for entry in entries {
            XCTAssertFalse(checkout.isPaymentMethodAvailable(for: entry))
            XCTAssertThrowsError(try checkout.createPaymentComponent(for: entry)) { error in
                let checkoutError = error as? CheckoutError
                XCTAssertEqual(checkoutError?.code, .paymentMethodFailure)
                XCTAssertEqual(checkoutError?.message, "Payment method giftcard is not supported.")
            }
        }
    }

    func test_registry_withReversedGiftCardBrands_preservesOrderAndResolvesEachBrand() throws {
        let (checkout, core) = try makeCheckout(json: Self.reversedGiftCardsJSON)

        let entries = checkout.paymentMethods.regular
        XCTAssertEqual(entries.map(\.name), ["SVS", "Givex"])

        let svs = try XCTUnwrap(entries.first { $0.name == "SVS" })
        let givex = try XCTUnwrap(entries.first { $0.name == "Givex" })

        let svsModel = try XCTUnwrap(core.modelLookup[svs.id] as? GiftCardPaymentMethodModel)
        let givexModel = try XCTUnwrap(core.modelLookup[givex.id] as? GiftCardPaymentMethodModel)
        XCTAssertEqual(svsModel.brand, "svs")
        XCTAssertEqual(givexModel.brand, "givex")
    }

    // MARK: - Id stability, uniqueness, kind, cross-checkout (VAL-CHECKOUT-007)

    func test_paymentMethods_idsAreStableUniqueAndDistinctAcrossCheckouts() throws {
        let (firstCheckout, _) = try makeCheckout(json: Self.mixedRegularAndStoredJSON)
        let (secondCheckout, _) = try makeCheckout(json: Self.mixedRegularAndStoredJSON)

        let firstRead = firstCheckout.paymentMethods
        let secondRead = firstCheckout.paymentMethods

        // Stable across repeated reads
        XCTAssertEqual(firstRead.regular.map(\.id), secondRead.regular.map(\.id))
        XCTAssertEqual(firstRead.stored.map(\.id), secondRead.stored.map(\.id))

        // Regular ids are UUIDs; stored ids match backend identifiers
        for entry in firstRead.regular {
            XCTAssertNotNil(UUID(uuidString: entry.id), "Expected UUID id for regular entry \(entry.name)")
        }
        XCTAssertEqual(firstRead.stored.map(\.id), ["STORED_VISA_1", "STORED_PAYPAL_2"])

        // All ids within one checkout are unique
        let allIds = firstRead.regular.map(\.id) + firstRead.stored.map(\.id)
        XCTAssertEqual(Set(allIds).count, allIds.count)

        // Regular ids differ across two checkouts built from the same response
        let otherRead = secondCheckout.paymentMethods
        XCTAssertNotEqual(firstRead.regular.map(\.id), otherRead.regular.map(\.id))
        XCTAssertEqual(Set(firstRead.regular.map(\.id)).intersection(otherRead.regular.map(\.id)), [])
        XCTAssertEqual(firstRead.stored.map(\.id), otherRead.stored.map(\.id))
    }

    // MARK: - Unknown id and foreign checkout (VAL-CHECKOUT-008)

    func test_createPaymentComponent_withUnknownId_throwsNotFoundAndIsUnavailable() throws {
        let (checkout, _) = try makeCheckout(json: Self.splitCardsJSON)
        let unknown = CustomPaymentMethod(id: "unknown-id-123", type: .scheme, name: "Card")

        XCTAssertFalse(checkout.isPaymentMethodAvailable(for: unknown))
        XCTAssertThrowsError(try checkout.createPaymentComponent(for: unknown)) { error in
            let checkoutError = error as? CheckoutError
            XCTAssertEqual(checkoutError?.code, .paymentMethodFailure)
            XCTAssertEqual(
                checkoutError?.message,
                "Payment method with id unknown-id-123 was not found in the current payment methods."
            )
        }
    }

    func test_createPaymentComponent_withRegularEntryFromAnotherCheckout_throwsNotFoundAndIsUnavailable() throws {
        let (checkoutA, _) = try makeCheckout(json: Self.splitCardsJSON)
        let (checkoutB, _) = try makeCheckout(json: Self.splitCardsJSON)
        let entryFromA = try XCTUnwrap(checkoutA.paymentMethods.regular.first)

        XCTAssertFalse(checkoutB.isPaymentMethodAvailable(for: entryFromA))
        XCTAssertThrowsError(try checkoutB.createPaymentComponent(for: entryFromA)) { error in
            let checkoutError = error as? CheckoutError
            XCTAssertEqual(checkoutError?.code, .paymentMethodFailure)
            XCTAssertTrue(checkoutError?.message?.contains("not found") == true)
        }
    }

    // MARK: - Lookup uses id only (VAL-CHECKOUT-009)

    func test_createPaymentComponent_withMerchantDefinedPaymentMethodSharingKnownId_resolvesByIdOnly() throws {
        let (checkout, _) = try makeCheckout(json: Self.splitCardsJSON)
        let debitCard = try XCTUnwrap(
            checkout.paymentMethods.regular
                .compactMap { $0 as? CardPaymentMethod }
                .first { $0.fundingSource == .debit }
        )
        let custom = CustomPaymentMethod(id: debitCard.id, type: .blik, name: "Wrong Name")

        XCTAssertTrue(checkout.isPaymentMethodAvailable(for: custom))

        let component = try checkout.createPaymentComponent(for: custom)
        XCTAssertTrue(component.paymentComponent is CardComponent)
        let model = try XCTUnwrap(component.paymentComponent.paymentMethod as? CardPaymentMethodModel)
        XCTAssertEqual(model.fundingSource, .debit)
    }

    // MARK: - Stored payment methods (VAL-CHECKOUT-011)

    func test_createPaymentComponent_withStoredCardAndStoredNonCard_buildsMatchingStoredComponents() throws {
        let (checkout, _) = try makeCheckout(json: Self.mixedRegularAndStoredJSON)

        let storedCard = try XCTUnwrap(checkout.paymentMethods.stored.first { $0 is StoredCardPaymentMethod })
        let storedPayPal = try XCTUnwrap(checkout.paymentMethods.stored.first { $0.type == .payPal })

        XCTAssertTrue(checkout.isPaymentMethodAvailable(for: storedCard))
        XCTAssertTrue(checkout.isPaymentMethodAvailable(for: storedPayPal))

        let cardComponent = try checkout.createPaymentComponent(for: storedCard)
        let cardModel = try XCTUnwrap(cardComponent.paymentComponent.paymentMethod as? StoredCardPaymentMethodModel)
        XCTAssertEqual(cardModel.identifier, "STORED_VISA_1")

        let payPalComponent = try checkout.createPaymentComponent(for: storedPayPal)
        let payPalModel = try XCTUnwrap(payPalComponent.paymentComponent.paymentMethod as? StoredPayPalPaymentMethodModel)
        XCTAssertEqual(payPalModel.identifier, "STORED_PAYPAL_2")
    }

    func test_createPaymentComponent_withRegularBancontact_isListedAsCardButNotYetSupported() throws {
        let (checkout, core) = try makeCheckout(json: """
        {
          "paymentMethods": [{
            "type": "bcmc", "name": "Bancontact card", "brands": ["bcmc"], "fundingSource": "debit"
          }]
        }
        """)
        let card = try XCTUnwrap(checkout.paymentMethods.regular.first as? CardPaymentMethod)
        XCTAssertEqual(card.type, .bcmc)
        XCTAssertEqual(card.brands, [.bcmc])
        XCTAssertEqual(card.fundingSource, .debit)
        XCTAssertTrue(core.modelLookup[card.id] is BCMCPaymentMethodModel)

        XCTAssertFalse(checkout.isPaymentMethodAvailable(for: card))
        XCTAssertThrowsError(try checkout.createPaymentComponent(for: card)) { error in
            let checkoutError = error as? CheckoutError
            XCTAssertEqual(checkoutError?.code, .paymentMethodFailure)
            XCTAssertEqual(checkoutError?.message, "Payment method bcmc is not supported.")
        }
    }

    func test_createPaymentComponent_withStoredBancontact_buildsDirectComponentUsingOriginalModel() throws {
        for type in ["scheme", "bcmc"] {
            let (checkout, core) = try makeCheckout(json: """
            {
              "paymentMethods": [],
              "storedPaymentMethods": [{
                "id": "STORED_BCMC", "type": "\(type)", "name": "Bancontact card", "brand": "bcmc",
                "lastFour": "4444", "expiryMonth": "10", "expiryYear": "2028",
                "supportedShopperInteractions": ["Ecommerce"]
              }]
            }
            """)
            let card = try XCTUnwrap(checkout.paymentMethods.stored.first as? StoredCardPaymentMethod)
            XCTAssertEqual(card.type, PaymentMethodType(rawValue: type))
            XCTAssertEqual(card.brand, .bcmc)
            XCTAssertTrue(core.modelLookup[card.id] is StoredBCMCPaymentMethodModel)
            XCTAssertTrue(checkout.isPaymentMethodAvailable(for: card))

            let component = try checkout.createPaymentComponent(for: card)
            XCTAssertTrue(component.paymentComponent is StoredPaymentMethodComponent)
            let model = try XCTUnwrap(component.paymentComponent.paymentMethod as? StoredBCMCPaymentMethodModel)
            XCTAssertEqual(model.identifier, card.id)
            XCTAssertEqual(model.lastFour, "4444")
        }
    }

    // MARK: - Apple Pay error mapping (VAL-CHECKOUT-012)

    func test_createPaymentComponent_withApplePayWithoutConfiguration_throwsInvalidConfigurationAndIsUnavailable() throws {
        let (checkout, _) = try makeCheckout(json: Self.applePayJSON)
        let applePay = try XCTUnwrap(checkout.paymentMethods.regular.first { $0.type == .applePay })

        XCTAssertFalse(checkout.isPaymentMethodAvailable(for: applePay))
        XCTAssertThrowsError(try checkout.createPaymentComponent(for: applePay)) { error in
            let checkoutError = error as? CheckoutError
            XCTAssertEqual(checkoutError?.code, .invalidConfiguration)
        }
    }

    // MARK: - Helpers

    private func makeCheckout(json: String) throws -> (Checkout, CheckoutCore) {
        let data = try XCTUnwrap(json.data(using: .utf8))
        let model = try JSONDecoder().decode(PaymentMethodsModel.self, from: data)
        let configuration = CheckoutConfiguration(
            apiContext: Dummy.apiContext,
            analyticsApiContext: nil,
            analyticsConfiguration: .init()
        )
        let callbacks = AdvancedCheckoutCallbacks.test()
        let core = CheckoutCore(
            configuration: configuration,
            paymentMethods: model,
            adyenContext: Dummy.context,
            resultCallbacks: callbacks,
            callbackHandler: AdvancedCallbackHandler(callbacks: callbacks)
        )
        return (Checkout(core: core), core)
    }

    private struct CustomPaymentMethod: PaymentMethod {
        let id: String
        let type: PaymentMethodType
        let name: String
    }

    // MARK: - Fixtures

    private static let splitCardsJSON = """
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

    private static let reversedSplitCardsJSON = """
    {
      "paymentMethods": [
        {
          "type": "scheme",
          "name": "Debit Card",
          "brands": ["mc", "visa"],
          "fundingSource": "debit"
        },
        {
          "type": "scheme",
          "name": "Credit Card",
          "brands": ["visa", "mc"],
          "fundingSource": "credit"
        }
      ]
    }
    """

    private static let giftCardsJSON = """
    {
      "paymentMethods": [
        {
          "type": "giftcard",
          "name": "Givex",
          "brand": "givex"
        },
        {
          "type": "giftcard",
          "name": "SVS",
          "brand": "svs"
        }
      ]
    }
    """

    private static let reversedGiftCardsJSON = """
    {
      "paymentMethods": [
        {
          "type": "giftcard",
          "name": "SVS",
          "brand": "svs"
        },
        {
          "type": "giftcard",
          "name": "Givex",
          "brand": "givex"
        }
      ]
    }
    """

    private static let mixedRegularAndStoredJSON = """
    {
      "paymentMethods": [
        {
          "type": "scheme",
          "name": "Credit Card",
          "brands": ["visa", "mc"],
          "fundingSource": "credit"
        },
        {
          "type": "blik",
          "name": "BLIK"
        }
      ],
      "storedPaymentMethods": [
        {
          "type": "scheme",
          "id": "STORED_VISA_1",
          "name": "VISA",
          "brand": "visa",
          "lastFour": "1111",
          "expiryMonth": "08",
          "expiryYear": "2028",
          "holderName": "Test Shopper",
          "supportedShopperInteractions": ["Ecommerce", "ContAuth"]
        },
        {
          "type": "paypal",
          "id": "STORED_PAYPAL_2",
          "name": "PayPal",
          "shopperEmail": "shopper@example.com",
          "supportedShopperInteractions": ["Ecommerce", "ContAuth"]
        }
      ]
    }
    """

    private static let applePayJSON = """
    {
      "paymentMethods": [
        {
          "type": "applepay",
          "name": "Apple Pay",
          "brands": ["visa", "mc"]
        }
      ]
    }
    """
}
