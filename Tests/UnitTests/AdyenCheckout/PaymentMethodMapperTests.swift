//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import Adyen
@testable import AdyenCheckout
import XCTest

final class PaymentMethodMapperTests: XCTestCase {

    // MARK: - Nil input

    func test_map_nilModel_returnsEmptyPaymentMethodsAndRegistry() {
        let result = PaymentMethodMapper.map(nil)

        XCTAssertTrue(result.paymentMethods.regular.isEmpty)
        XCTAssertTrue(result.paymentMethods.stored.isEmpty)
        XCTAssertTrue(result.registry.isEmpty)
    }

    // MARK: - Regular card mapping

    func test_map_splitCreditAndDebitScheme_mapsToCardPaymentMethodsWithDistinctUUIDs() throws {
        let json = """
        {
          "paymentMethods": [
            {
              "type": "scheme",
              "name": "Credit Card",
              "brands": ["visa", "mc", "amex"],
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
        let model = try decodePaymentMethods(json)

        let result = PaymentMethodMapper.map(model)

        XCTAssertEqual(result.paymentMethods.regular.count, 2)
        XCTAssertTrue(result.paymentMethods.stored.isEmpty)

        let credit = try XCTUnwrap(result.paymentMethods.regular[0] as? CardPaymentMethod)
        let debit = try XCTUnwrap(result.paymentMethods.regular[1] as? CardPaymentMethod)

        XCTAssertNotNil(UUID(uuidString: credit.id))
        XCTAssertNotNil(UUID(uuidString: debit.id))
        XCTAssertNotEqual(credit.id, debit.id)

        XCTAssertEqual(credit.type, .scheme)
        XCTAssertEqual(credit.name, "Credit Card")
        XCTAssertEqual(credit.brands, [.visa, .masterCard, .americanExpress])
        XCTAssertEqual(credit.fundingSource, .credit)

        XCTAssertEqual(debit.type, .scheme)
        XCTAssertEqual(debit.name, "Debit Card")
        XCTAssertEqual(debit.brands, [.masterCard, .visa])
        XCTAssertEqual(debit.fundingSource, .debit)

        let creditModel = try XCTUnwrap(result.registry[credit.id] as? CardPaymentMethodModel)
        XCTAssertEqual(creditModel.fundingSource, .credit)
        XCTAssertEqual(creditModel.name, "Credit Card")

        let debitModel = try XCTUnwrap(result.registry[debit.id] as? CardPaymentMethodModel)
        XCTAssertEqual(debitModel.fundingSource, .debit)
        XCTAssertEqual(debitModel.name, "Debit Card")
    }

    func test_map_schemeWithoutFundingSource_mapsToCardPaymentMethodWithNilFundingSource() throws {
        let json = """
        {
          "paymentMethods": [
            {
              "type": "scheme",
              "name": "Cards",
              "brands": ["mc", "visa", "discover"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)

        let result = PaymentMethodMapper.map(model)

        XCTAssertEqual(result.paymentMethods.regular.count, 1)
        let card = try XCTUnwrap(result.paymentMethods.regular[0] as? CardPaymentMethod)
        XCTAssertNotNil(UUID(uuidString: card.id))
        XCTAssertEqual(card.type, .scheme)
        XCTAssertEqual(card.name, "Cards")
        XCTAssertEqual(card.brands, [.masterCard, .visa, .discover])
        XCTAssertNil(card.fundingSource)

        let mappedModel = try XCTUnwrap(result.registry[card.id] as? CardPaymentMethodModel)
        XCTAssertNil(mappedModel.fundingSource)
    }

    // MARK: - Regular BCMC and non-card regular methods

    func test_map_regularBCMC_mapsToGenericPaymentMethodNotCardPaymentMethod() throws {
        let json = """
        {
          "paymentMethods": [
            {
              "type": "bcmc",
              "name": "Bancontact card",
              "brands": ["bcmc", "maestro", "visa"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)

        let result = PaymentMethodMapper.map(model)

        XCTAssertEqual(result.paymentMethods.regular.count, 1)
        let entry = result.paymentMethods.regular[0]
        XCTAssertNil(entry as? CardPaymentMethod)
        XCTAssertTrue(entry is GenericPaymentMethod)
        XCTAssertFalse(entry is any StoredPaymentMethod)
        XCTAssertNotNil(UUID(uuidString: entry.id))
        XCTAssertEqual(entry.type, .bcmc)
        XCTAssertEqual(entry.name, "Bancontact card")

        let mappedModel = try XCTUnwrap(result.registry[entry.id] as? BCMCPaymentMethodModel)
        XCTAssertEqual(mappedModel.type, .bcmc)
        XCTAssertEqual(mappedModel.name, "Bancontact card")
    }

    func test_map_twoGiftCardBrands_mapsToDistinctGenericEntriesBackedByEachBrandModel() throws {
        let json = """
        {
          "paymentMethods": [
            {
              "type": "giftcard",
              "name": "Givex",
              "brand": "givex"
            },
            {
              "type": "giftcard",
              "name": "Plastix",
              "brand": "plastix"
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)

        let result = PaymentMethodMapper.map(model)

        XCTAssertEqual(result.paymentMethods.regular.count, 2)
        let first = result.paymentMethods.regular[0]
        let second = result.paymentMethods.regular[1]

        XCTAssertTrue(first is GenericPaymentMethod)
        XCTAssertTrue(second is GenericPaymentMethod)
        XCTAssertNotNil(UUID(uuidString: first.id))
        XCTAssertNotNil(UUID(uuidString: second.id))
        XCTAssertNotEqual(first.id, second.id)
        XCTAssertEqual(first.type, .giftCard)
        XCTAssertEqual(first.name, "Givex")
        XCTAssertEqual(second.type, .giftCard)
        XCTAssertEqual(second.name, "Plastix")

        let firstModel = try XCTUnwrap(result.registry[first.id] as? GiftCardPaymentMethodModel)
        let secondModel = try XCTUnwrap(result.registry[second.id] as? GiftCardPaymentMethodModel)
        XCTAssertEqual(firstModel.brand, "givex")
        XCTAssertEqual(secondModel.brand, "plastix")
    }

    // MARK: - Stored payment methods

    func test_map_storedSchemeCard_mapsToStoredCardPaymentMethodWithBackendId() throws {
        let json = """
        {
          "paymentMethods": [],
          "storedPaymentMethods": [
            {
              "id": "STORED_VISA_001",
              "type": "scheme",
              "name": "VISA",
              "brand": "visa",
              "lastFour": "1111",
              "expiryMonth": "03",
              "expiryYear": "2030",
              "holderName": "Jane Doe",
              "supportedShopperInteractions": ["Ecommerce", "ContAuth"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)

        let result = PaymentMethodMapper.map(model)

        XCTAssertTrue(result.paymentMethods.regular.isEmpty)
        XCTAssertEqual(result.paymentMethods.stored.count, 1)

        let storedCard = try XCTUnwrap(result.paymentMethods.stored[0] as? StoredCardPaymentMethod)
        XCTAssertFalse(storedCard is any RegularPaymentMethod)
        XCTAssertEqual(storedCard.id, "STORED_VISA_001")
        XCTAssertEqual(storedCard.type, .scheme)
        XCTAssertEqual(storedCard.name, "VISA")
        XCTAssertEqual(storedCard.brand, .visa)
        XCTAssertEqual(storedCard.lastFour, "1111")
        XCTAssertEqual(storedCard.expiryMonth, "03")
        XCTAssertEqual(storedCard.expiryYear, "2030")

        let mappedModel = try XCTUnwrap(result.registry["STORED_VISA_001"] as? StoredCardPaymentMethodModel)
        XCTAssertEqual(mappedModel.identifier, "STORED_VISA_001")
    }

    func test_map_storedBancontactCard_mapsToStoredCardPaymentMethodWithSchemeTypeAndBCMCBrand() throws {
        let json = """
        {
          "paymentMethods": [],
          "storedPaymentMethods": [
            {
              "id": "STORED_BCMC_002",
              "type": "scheme",
              "name": "Bancontact card",
              "brand": "bcmc",
              "lastFour": "4444",
              "expiryMonth": "10",
              "expiryYear": "2028",
              "supportedShopperInteractions": ["Ecommerce"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)

        let result = PaymentMethodMapper.map(model)

        XCTAssertEqual(result.paymentMethods.stored.count, 1)
        let storedBCMC = try XCTUnwrap(result.paymentMethods.stored[0] as? StoredCardPaymentMethod)
        XCTAssertEqual(storedBCMC.id, "STORED_BCMC_002")
        XCTAssertEqual(storedBCMC.type, .scheme)
        XCTAssertEqual(storedBCMC.name, "Bancontact card")
        XCTAssertEqual(storedBCMC.brand, .bcmc)
        XCTAssertEqual(storedBCMC.lastFour, "4444")
        XCTAssertEqual(storedBCMC.expiryMonth, "10")
        XCTAssertEqual(storedBCMC.expiryYear, "2028")

        let mappedModel = try XCTUnwrap(result.registry["STORED_BCMC_002"] as? StoredBCMCPaymentMethodModel)
        XCTAssertEqual(mappedModel.identifier, "STORED_BCMC_002")
    }

    func test_map_storedBancontactWithBCMCType_preservesDecodedTypeAndBrand() throws {
        let json = """
        {
          "paymentMethods": [],
          "storedPaymentMethods": [
            {
              "id": "STORED_BCMC_002",
              "type": "bcmc",
              "name": "Bancontact card",
              "brand": "bcmc",
              "lastFour": "4444",
              "expiryMonth": "10",
              "expiryYear": "2028",
              "supportedShopperInteractions": ["Ecommerce"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)

        let result = PaymentMethodMapper.map(model)

        XCTAssertEqual(result.paymentMethods.stored.count, 1)
        let storedBCMC = try XCTUnwrap(result.paymentMethods.stored[0] as? StoredCardPaymentMethod)
        XCTAssertEqual(storedBCMC.id, "STORED_BCMC_002")
        XCTAssertEqual(storedBCMC.type, .bcmc)
        XCTAssertEqual(storedBCMC.name, "Bancontact card")
        XCTAssertEqual(storedBCMC.brand, .bcmc)
        XCTAssertEqual(storedBCMC.lastFour, "4444")
        XCTAssertEqual(storedBCMC.expiryMonth, "10")
        XCTAssertEqual(storedBCMC.expiryYear, "2028")

        let mappedModel = try XCTUnwrap(result.registry["STORED_BCMC_002"] as? StoredBCMCPaymentMethodModel)
        XCTAssertEqual(mappedModel.identifier, "STORED_BCMC_002")
    }

    func test_map_storedPayPalAndGeneric_mapToGenericStoredPaymentMethodsWithBackendIds() throws {
        let json = """
        {
          "paymentMethods": [],
          "storedPaymentMethods": [
            {
              "id": "STORED_PAYPAL_003",
              "type": "paypal",
              "name": "PayPal",
              "shopperEmail": "shopper@example.com",
              "supportedShopperInteractions": ["Ecommerce"]
            },
            {
              "id": "STORED_BLIK_004",
              "type": "blik",
              "name": "BLIK",
              "supportedShopperInteractions": ["Ecommerce"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)

        let result = PaymentMethodMapper.map(model)

        XCTAssertEqual(result.paymentMethods.stored.count, 2)

        let paypal = result.paymentMethods.stored[0]
        XCTAssertTrue(paypal is GenericStoredPaymentMethod)
        XCTAssertNil(paypal as? StoredCardPaymentMethod)
        XCTAssertEqual(paypal.id, "STORED_PAYPAL_003")
        XCTAssertEqual(paypal.type, .payPal)
        XCTAssertEqual(paypal.name, "PayPal")
        XCTAssertTrue(result.registry["STORED_PAYPAL_003"] is StoredPayPalPaymentMethodModel)

        let blik = result.paymentMethods.stored[1]
        XCTAssertTrue(blik is GenericStoredPaymentMethod)
        XCTAssertNil(blik as? StoredCardPaymentMethod)
        XCTAssertEqual(blik.id, "STORED_BLIK_004")
        XCTAssertEqual(blik.type, .blik)
        XCTAssertEqual(blik.name, "BLIK")
        XCTAssertTrue(result.registry["STORED_BLIK_004"] is StoredBLIKPaymentMethodModel)
    }

    func test_map_duplicateStoredIds_keepsFirstEntryAndFirstModelInResponseOrder() throws {
        let json = """
        {
          "paymentMethods": [],
          "storedPaymentMethods": [
            {
              "id": "DUP_STORED_ID",
              "type": "scheme",
              "name": "First Card",
              "brand": "visa",
              "lastFour": "1111",
              "expiryMonth": "03",
              "expiryYear": "2030",
              "supportedShopperInteractions": ["Ecommerce"]
            },
            {
              "id": "UNIQUE_STORED_ID",
              "type": "paypal",
              "name": "PayPal",
              "shopperEmail": "shopper@example.com",
              "supportedShopperInteractions": ["Ecommerce"]
            },
            {
              "id": "DUP_STORED_ID",
              "type": "scheme",
              "name": "Duplicate Card",
              "brand": "mc",
              "lastFour": "2222",
              "expiryMonth": "11",
              "expiryYear": "2032",
              "supportedShopperInteractions": ["Ecommerce"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)
        XCTAssertEqual(model.stored.count, 3)

        let result = PaymentMethodMapper.map(model)

        XCTAssertEqual(result.paymentMethods.stored.map(\.id), ["DUP_STORED_ID", "UNIQUE_STORED_ID"])
        XCTAssertEqual(result.registry.count, 2)

        let firstStored = try XCTUnwrap(result.paymentMethods.stored.first as? StoredCardPaymentMethod)
        XCTAssertEqual(firstStored.id, "DUP_STORED_ID")
        XCTAssertEqual(firstStored.name, "First Card")
        XCTAssertEqual(firstStored.brand, .visa)
        XCTAssertEqual(firstStored.lastFour, "1111")
        XCTAssertEqual(firstStored.expiryMonth, "03")
        XCTAssertEqual(firstStored.expiryYear, "2030")

        let registeredCard = try XCTUnwrap(result.registry["DUP_STORED_ID"] as? StoredCardPaymentMethodModel)
        XCTAssertEqual(registeredCard.name, "First Card")
        XCTAssertEqual(registeredCard.brand, .visa)
        XCTAssertEqual(registeredCard.lastFour, "1111")
        XCTAssertTrue(result.registry["UNIQUE_STORED_ID"] is StoredPayPalPaymentMethodModel)
    }

    // MARK: - Order preservation, isolation, uniqueness and id generation

    func test_map_preservesResponseOrderIncludingReversedOrder() throws {
        let forwardJSON = """
        {
          "paymentMethods": [
            { "type": "scheme", "name": "Credit Card", "brands": ["visa"], "fundingSource": "credit" },
            { "type": "ideal", "name": "iDEAL" },
            { "type": "scheme", "name": "Debit Card", "brands": ["mc"], "fundingSource": "debit" },
            { "type": "bcmc", "name": "Bancontact card", "brands": ["bcmc"] },
            { "type": "giftcard", "name": "Givex", "brand": "givex" }
          ],
          "storedPaymentMethods": [
            {
              "id": "STORED_1",
              "type": "scheme",
              "name": "VISA",
              "brand": "visa",
              "lastFour": "1111",
              "expiryMonth": "03",
              "expiryYear": "2030",
              "supportedShopperInteractions": ["Ecommerce"]
            },
            {
              "id": "STORED_2",
              "type": "scheme",
              "name": "Bancontact card",
              "brand": "bcmc",
              "lastFour": "4444",
              "expiryMonth": "10",
              "expiryYear": "2028",
              "supportedShopperInteractions": ["Ecommerce"]
            },
            {
              "id": "STORED_3",
              "type": "paypal",
              "name": "PayPal",
              "shopperEmail": "shopper@example.com",
              "supportedShopperInteractions": ["Ecommerce"]
            }
          ]
        }
        """

        let reversedJSON = """
        {
          "paymentMethods": [
            { "type": "giftcard", "name": "Givex", "brand": "givex" },
            { "type": "bcmc", "name": "Bancontact card", "brands": ["bcmc"] },
            { "type": "scheme", "name": "Debit Card", "brands": ["mc"], "fundingSource": "debit" },
            { "type": "ideal", "name": "iDEAL" },
            { "type": "scheme", "name": "Credit Card", "brands": ["visa"], "fundingSource": "credit" }
          ],
          "storedPaymentMethods": [
            {
              "id": "STORED_3",
              "type": "paypal",
              "name": "PayPal",
              "shopperEmail": "shopper@example.com",
              "supportedShopperInteractions": ["Ecommerce"]
            },
            {
              "id": "STORED_2",
              "type": "scheme",
              "name": "Bancontact card",
              "brand": "bcmc",
              "lastFour": "4444",
              "expiryMonth": "10",
              "expiryYear": "2028",
              "supportedShopperInteractions": ["Ecommerce"]
            },
            {
              "id": "STORED_1",
              "type": "scheme",
              "name": "VISA",
              "brand": "visa",
              "lastFour": "1111",
              "expiryMonth": "03",
              "expiryYear": "2030",
              "supportedShopperInteractions": ["Ecommerce"]
            }
          ]
        }
        """

        let forward = try PaymentMethodMapper.map(decodePaymentMethods(forwardJSON))
        let reversed = try PaymentMethodMapper.map(decodePaymentMethods(reversedJSON))

        XCTAssertEqual(
            forward.paymentMethods.regular.map(\.name),
            ["Credit Card", "iDEAL", "Debit Card", "Bancontact card", "Givex"]
        )
        XCTAssertEqual(
            forward.paymentMethods.stored.map(\.id),
            ["STORED_1", "STORED_2", "STORED_3"]
        )

        XCTAssertEqual(
            reversed.paymentMethods.regular.map(\.name),
            ["Givex", "Bancontact card", "Debit Card", "iDEAL", "Credit Card"]
        )
        XCTAssertEqual(
            reversed.paymentMethods.stored.map(\.id),
            ["STORED_3", "STORED_2", "STORED_1"]
        )
    }

    func test_map_noRegularStoredCrossover_andAllIdsUniqueAcrossCalls() throws {
        let json = """
        {
          "paymentMethods": [
            { "type": "scheme", "name": "Credit Card", "brands": ["visa"], "fundingSource": "credit" },
            { "type": "ideal", "name": "iDEAL" },
            { "type": "bcmc", "name": "Bancontact card", "brands": ["bcmc"] }
          ],
          "storedPaymentMethods": [
            {
              "id": "STORED_1",
              "type": "scheme",
              "name": "VISA",
              "brand": "visa",
              "lastFour": "1111",
              "expiryMonth": "03",
              "expiryYear": "2030",
              "supportedShopperInteractions": ["Ecommerce"]
            },
            {
              "id": "STORED_2",
              "type": "paypal",
              "name": "PayPal",
              "shopperEmail": "shopper@example.com",
              "supportedShopperInteractions": ["Ecommerce"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)

        let first = PaymentMethodMapper.map(model)
        let second = PaymentMethodMapper.map(model)

        XCTAssertEqual(first.paymentMethods.regular.count, 3)
        XCTAssertEqual(first.paymentMethods.stored.count, 2)
        XCTAssertEqual(first.registry.count, 5)

        for entry in first.paymentMethods.regular {
            XCTAssertFalse(entry is any StoredPaymentMethod)
            XCTAssertNotNil(UUID(uuidString: entry.id))
        }
        for entry in first.paymentMethods.stored {
            XCTAssertFalse(entry is any RegularPaymentMethod)
        }

        let allIds = first.paymentMethods.regular.map(\.id) + first.paymentMethods.stored.map(\.id)
        XCTAssertEqual(Set(allIds).count, allIds.count)

        XCTAssertNotEqual(first.paymentMethods.regular.map(\.id), second.paymentMethods.regular.map(\.id))
        XCTAssertEqual(first.paymentMethods.stored.map(\.id), second.paymentMethods.stored.map(\.id))
    }

    func test_map_withInjectedIdGenerator_usesGeneratedIdsForRegularAndBackendIdsForStored() throws {
        let json = """
        {
          "paymentMethods": [
            { "type": "scheme", "name": "Card", "brands": ["visa"] },
            { "type": "ideal", "name": "iDEAL" }
          ],
          "storedPaymentMethods": [
            {
              "id": "BACKEND_ID_99",
              "type": "paypal",
              "name": "PayPal",
              "shopperEmail": "shopper@example.com",
              "supportedShopperInteractions": ["Ecommerce"]
            }
          ]
        }
        """
        let model = try decodePaymentMethods(json)
        var counter = 0
        let result = PaymentMethodMapper.map(model) {
            counter += 1
            return "generated-\(counter)"
        }

        XCTAssertEqual(result.paymentMethods.regular.map(\.id), ["generated-1", "generated-2"])
        XCTAssertEqual(result.paymentMethods.stored.map(\.id), ["BACKEND_ID_99"])
        XCTAssertTrue(result.registry["generated-1"] is CardPaymentMethodModel)
        XCTAssertTrue(result.registry["generated-2"] is GenericPaymentMethodModel)
        XCTAssertTrue(result.registry["BACKEND_ID_99"] is StoredPayPalPaymentMethodModel)
    }

    // MARK: - Helpers

    private func decodePaymentMethods(_ json: String) throws -> PaymentMethodsModel {
        let data = try XCTUnwrap(json.data(using: .utf8))
        return try JSONDecoder().decode(PaymentMethodsModel.self, from: data)
    }
}
