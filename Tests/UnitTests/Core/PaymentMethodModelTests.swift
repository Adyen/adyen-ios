//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import AdyenComponents
import XCTest

class PaymentMethodModelTests: XCTestCase {
    
    override func tearDown() {
        super.tearDown()
        AdyenAssertion.listener = nil
    }
    
    private var paymentMethodsDictionary: [String: Any] {
        [
            "storedPaymentMethods": [
                storedCreditCardDictionary,
                storedCreditCardDictionary,
                storedPayPalDictionary,
                [
                    "type": "unknown",
                    "id": "9314881977134903",
                    "name": "Stored Redirect Payment Method",
                    "supportedShopperInteractions": ["Ecommerce"]
                ],
                [
                    "type": "unknown",
                    "name": "Invalid Stored Payment Method"
                ],
                storedBcmcDictionary,
                storedDebitCardDictionary,
                storedBlik,
                storedACHDictionary,
                storedPayToDictionary
            ],
            "paymentMethods": [
                creditCardDictionary,
                issuerListDictionary,
                sepaDirectDebitDictionary,
                [
                    "type": "unknown",
                    "name": "Redirect Payment Method"
                ],
                ["name": "Invalid Payment Method"],
                bcmcCardDictionary,
                applePayDictionary,
                payPalDictionary,
                giroPayDictionaryWithOptionalDetails,
                giroPayDictionaryWithNonOptionalDetails,
                weChatQRDictionary,
                weChatWebDictionary,
                weChatMiniProgramDictionary,
                bcmcMobileQR,
                qiwiWallet,
                weChatSDKDictionary,
                debitCardDictionary,
                mbway,
                blik,
                giftCard,
                googlePay,
                dokuWallet,
                sevenElevenDictionary,
                econtextATM,
                econtextStores,
                econtextOnline,
                oxxo,
                achDirectDebit,
                bacsDirectDebit,
                giftCard1,
                givexGiftCard,
                mealVoucherSodexo,
                boletoBancario,
                boletoBancarioSantander,
                primeiroPayBoleto,
                boletoBancarioItau,
                affirm,
                atome,
                upi,
                cashAppPay,
                idealDictionary,
                payto,
                irisDictionary,
                bizum,
                payByBankGeneric,
                payByBankIssuerList
            ]
        ]
    }
    
    private func getPaymentMethods() throws -> PaymentMethodsModel {
        try AdyenCoder.decode(paymentMethodsDictionary) as PaymentMethodsModel
    }
    
    // MARK: - Payment Methods
    
    func test_paymentMethodsCoding() throws {
        let paymentMethods: PaymentMethodsModel = try getPaymentMethods()
        
        let encodedPaymentMethods: Data = try AdyenCoder.encode(paymentMethods)
        let decodedPaymentMethods: PaymentMethodsModel = try AdyenCoder.decode(encodedPaymentMethods)
        
        XCTAssertEqual(paymentMethods, decodedPaymentMethods)
    }
    
    func test_decodingPaymentMethods() throws {
        // Stored payment methods
        
        let paymentMethods = try getPaymentMethods()
        
        XCTAssertEqual(paymentMethods.stored.count, 9)
        XCTAssertTrue(paymentMethods.stored[0] is StoredCardPaymentMethodModel)
        
        XCTAssertTrue(paymentMethods.stored[1] is StoredCardPaymentMethodModel)
        XCTAssertEqual((paymentMethods.stored[1] as? StoredCardPaymentMethodModel)?.fundingSource, .credit)
        
        // Test StoredCardPaymentMethodModel localization
        var storedCardPaymentMethod = try XCTUnwrap(paymentMethods.stored[1] as? StoredCardPaymentMethodModel)
        storedCardPaymentMethod.descriptionProvider = try descriptionProvider(year: 2018, month: 8)
        let expectedLocalizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)
        XCTAssertEqual(
            storedCardPaymentMethod.displayInformation(using: expectedLocalizationParameters),
            expectedStoredCardPaymentMethodDisplayInfo(method: storedCardPaymentMethod, localizationParameters: expectedLocalizationParameters)
        )
        
        XCTAssertTrue(paymentMethods.stored[2] is StoredPayPalPaymentMethodModel)
        XCTAssertEqual((paymentMethods.stored[2] as? StoredPayPalPaymentMethodModel)?.displayInformation(using: expectedLocalizationParameters).subtitle, "example@shopper.com")
        XCTAssertTrue(paymentMethods.stored[3] is StoredGenericPaymentMethodModel)
        XCTAssertTrue(paymentMethods.stored[4] is StoredBCMCPaymentMethodModel)
        
        XCTAssertTrue(paymentMethods.stored[5] is StoredCardPaymentMethodModel)
        XCTAssertEqual((paymentMethods.stored[5] as? StoredCardPaymentMethodModel)?.fundingSource, .debit)

        XCTAssertTrue(paymentMethods.stored[6] is StoredBLIKPaymentMethodModel)
        XCTAssertEqual((paymentMethods.stored[6] as? StoredBLIKPaymentMethodModel)?.identifier, "8315892878479934")
        
        XCTAssertTrue(paymentMethods.stored[7] is StoredACHDirectDebitPaymentMethodModel)
        XCTAssertEqual((paymentMethods.stored[7] as? StoredACHDirectDebitPaymentMethodModel)?.identifier, "CWG8SF2PR2M84H82")
        
        XCTAssertTrue(paymentMethods.stored[8] is StoredPayToPaymentMethodModel)
        XCTAssertEqual((paymentMethods.stored[8] as? StoredPayToPaymentMethodModel)?.identifier, "CM3QNF29XWNZJMV5")
        
        // Test StoredBCMCPaymentMethodModel localization
        var storedBCMCPaymentMethod = try XCTUnwrap(paymentMethods.stored[4] as? StoredBCMCPaymentMethodModel)
        storedBCMCPaymentMethod.descriptionProvider = try descriptionProvider(year: 2020, month: 10)
        XCTAssertEqual(
            storedBCMCPaymentMethod.displayInformation(using: nil),
            expectedBancontactCardDisplayInfo(method: storedBCMCPaymentMethod, localizationParameters: nil)
        )
        XCTAssertEqual(
            storedBCMCPaymentMethod.displayInformation(using: expectedLocalizationParameters),
            expectedBancontactCardDisplayInfo(method: storedBCMCPaymentMethod, localizationParameters: expectedLocalizationParameters)
        )
        
        XCTAssertEqual(paymentMethods.stored[3].type.rawValue, "unknown")
        XCTAssertEqual(paymentMethods.stored[3].name, "Stored Redirect Payment Method")
        
        let storedBancontact = try XCTUnwrap(paymentMethods.stored[4] as? StoredBCMCPaymentMethodModel)
        XCTAssertEqual(storedBancontact.type.rawValue, "bcmc")
        XCTAssertEqual(storedBancontact.brand, "bcmc")
        XCTAssertEqual(storedBancontact.name, "Maestro")
        XCTAssertEqual(storedBancontact.expiryYear, "2020")
        XCTAssertEqual(storedBancontact.expiryMonth, "10")
        XCTAssertEqual(storedBancontact.identifier, "8415736344108917")
        XCTAssertEqual(storedBancontact.holderName, "Checkout Shopper PlaceHolder")
        XCTAssertEqual(storedBancontact.supportedShopperInteractions, [.shopperPresent])
        XCTAssertEqual(storedBancontact.lastFour, "4449")
        
        // Regular payment methods
        
        XCTAssertEqual(paymentMethods.regular.count, 40)

        let creditCardPaymentMethod = try XCTUnwrap(paymentMethods.regular[0] as? CardPaymentMethodModel)
        XCTAssertEqual(creditCardPaymentMethod.fundingSource, .credit)
        
        XCTAssertTrue(paymentMethods.regular[1] is IssuerListPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[1].type.rawValue, "onlineBanking_PL")
        XCTAssertEqual(paymentMethods.regular[1].name, "Online Banking")
        
        XCTAssertTrue(paymentMethods.regular[2] is SEPADirectDebitPaymentMethodModel)
        
        // Unknown redirect
        XCTAssertTrue(paymentMethods.regular[3] is GenericPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[3].type.rawValue, "unknown")
        XCTAssertEqual(paymentMethods.regular[3].name, "Redirect Payment Method")
        
        // Bancontact
        XCTAssertTrue(paymentMethods.regular[4] is BCMCPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[4].type.rawValue, "bcmc")
        XCTAssertEqual(paymentMethods.regular[4].name, "Bancontact card")
        
        // Apple Pay
        XCTAssertTrue(paymentMethods.regular[5] is ApplePayPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[5].type.rawValue, "applepay")
        XCTAssertEqual(paymentMethods.regular[5].name, "Apple Pay")
        
        // PayPal
        XCTAssertTrue(paymentMethods.regular[6] is GenericPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[6].type.rawValue, "paypal")
        XCTAssertEqual(paymentMethods.regular[6].name, "PayPal")
        
        // GiroPay
        XCTAssertTrue(paymentMethods.regular[7] is GenericPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[7].type.rawValue, "giropay")
        XCTAssertEqual(paymentMethods.regular[7].name, "GiroPay")

        // GiroPay with non optional details
        XCTAssertTrue(paymentMethods.regular[8] is GenericPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[8].type.rawValue, "giropay")
        XCTAssertEqual(paymentMethods.regular[8].name, "GiroPay with non optional details")
        
        // Qiwi Wallet
        let qiwiMethod = try XCTUnwrap(paymentMethods.regular[9] as? QiwiWalletPaymentMethodModel)
        XCTAssertEqual(qiwiMethod.type.rawValue, "qiwiwallet")
        XCTAssertEqual(qiwiMethod.name, "Qiwi Wallet")
        XCTAssertEqual(qiwiMethod.phoneExtensions.count, 3)
        
        XCTAssertEqual(qiwiMethod.phoneExtensions[0].value, "+7")
        XCTAssertEqual(qiwiMethod.phoneExtensions[1].value, "+9955")
        XCTAssertEqual(qiwiMethod.phoneExtensions[2].value, "+507")
        
        XCTAssertEqual(qiwiMethod.phoneExtensions[0].countryCode, "RU")
        XCTAssertEqual(qiwiMethod.phoneExtensions[1].countryCode, "GE")
        XCTAssertEqual(qiwiMethod.phoneExtensions[2].countryCode, "PA")
        
        XCTAssertTrue(paymentMethods.regular[10] is WeChatPayPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[10].type.rawValue, "wechatpaySDK")
        XCTAssertEqual(paymentMethods.regular[10].name, "WeChat Pay")
        
        let debitCardPaymentMethod = try XCTUnwrap(paymentMethods.regular[11] as? CardPaymentMethodModel)
        XCTAssertEqual(debitCardPaymentMethod.fundingSource, .debit)

        XCTAssertTrue(paymentMethods.regular[12] is MBWayPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[12].name, "MB WAY")
        XCTAssertEqual(paymentMethods.regular[12].type.rawValue, "mbway")

        XCTAssertTrue(paymentMethods.regular[13] is BLIKPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[13].name, "Blik")
        XCTAssertEqual(paymentMethods.regular[13].type.rawValue, "blik")

        XCTAssertTrue(paymentMethods.regular[14] is GiftCardPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[14].name, "Generic GiftCard")
        XCTAssertEqual(paymentMethods.regular[14].type.rawValue, "giftcard")

        XCTAssertTrue(paymentMethods.regular[15] is DokuPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[15].name, "DOKU wallet")
        XCTAssertEqual(paymentMethods.regular[15].type.rawValue, "doku_wallet")

        XCTAssertTrue(paymentMethods.regular[16] is SevenElevenPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[16].name, "7-Eleven")
        XCTAssertEqual(paymentMethods.regular[16].type.rawValue, "econtext_seven_eleven")

        XCTAssertTrue(paymentMethods.regular[17] is EContextPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[17].name, "Pay-easy ATM")
        XCTAssertEqual(paymentMethods.regular[17].type.rawValue, "econtext_atm")

        XCTAssertTrue(paymentMethods.regular[18] is EContextPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[18].name, "Convenience Stores")
        XCTAssertEqual(paymentMethods.regular[18].type.rawValue, "econtext_stores")

        XCTAssertTrue(paymentMethods.regular[19] is EContextPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[19].name, "Online Banking")
        XCTAssertEqual(paymentMethods.regular[19].type.rawValue, "econtext_online")
        
        XCTAssertTrue(paymentMethods.regular[20] is OXXOPaymentMethod)
        XCTAssertEqual(paymentMethods.regular[20].name, "OXXO")
        XCTAssertEqual(paymentMethods.regular[20].type.rawValue, "oxxo")
        
        XCTAssertTrue(paymentMethods.regular[21] is ACHDirectDebitPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[21].name, "ACH Direct Debit")
        XCTAssertEqual(paymentMethods.regular[21].type.rawValue, "ach")
        
        XCTAssertTrue(paymentMethods.regular[22] is BACSDirectDebitPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[22].name, "BACS Direct Debit")
        XCTAssertEqual(paymentMethods.regular[22].type.rawValue, "directdebit_GB")
        
        XCTAssertTrue(paymentMethods.regular[23] is GiftCardPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[23].name, "GiftFor2")
        XCTAssertEqual(paymentMethods.regular[23].type.rawValue, "giftcard")
        
        XCTAssertTrue(paymentMethods.regular[24] is GiftCardPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[24].name, "Givex")
        XCTAssertEqual(paymentMethods.regular[24].type.rawValue, "giftcard")
        
        XCTAssertTrue(paymentMethods.regular[25] is MealVoucherPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[25].name, "Sodexo")
        XCTAssertEqual(paymentMethods.regular[25].type.rawValue, "mealVoucher_FR_sodexo")
        
        XCTAssertTrue(paymentMethods.regular[26] is BoletoPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[26].name, "Boleto Bancario")
        XCTAssertEqual(paymentMethods.regular[26].type.rawValue, "boletobancario")

        XCTAssertTrue(paymentMethods.regular[27] is BoletoPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[27].name, "Boleto Bancario")
        XCTAssertEqual(paymentMethods.regular[27].type.rawValue, "boletobancario_santander")

        XCTAssertTrue(paymentMethods.regular[28] is BoletoPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[28].name, "Boleto Bancario")
        XCTAssertEqual(paymentMethods.regular[28].type.rawValue, "primeiropay_boleto")

        XCTAssertTrue(paymentMethods.regular[29] is BoletoPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[29].name, "Boleto Bancario")
        XCTAssertEqual(paymentMethods.regular[29].type.rawValue, "boletobancario_itau")

        XCTAssertTrue(paymentMethods.regular[30] is AffirmPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[30].name, "Affirm")
        XCTAssertEqual(paymentMethods.regular[30].type.rawValue, "affirm")

        XCTAssertTrue(paymentMethods.regular[31] is AtomePaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[31].name, "Atome")
        XCTAssertEqual(paymentMethods.regular[31].type.rawValue, "atome")

        XCTAssertTrue(paymentMethods.regular[32] is UPIPaymentMethodModel)
        XCTAssertEqual(paymentMethods.regular[32].name, "UPI")
        XCTAssertEqual(paymentMethods.regular[32].type.rawValue, "upi")

        let cashAppPay = try XCTUnwrap(paymentMethods.regular[33] as? CashAppPayPaymentMethodModel)
        XCTAssertEqual(cashAppPay.name, "Cash App Pay")
        XCTAssertEqual(cashAppPay.type.rawValue, "cashapp")
        XCTAssertEqual(cashAppPay.clientId, "testClient")
        XCTAssertEqual(cashAppPay.scopeId, "testScope")
        
        let iDealPaymentMethod = try XCTUnwrap(paymentMethods.regular[34] as? GenericPaymentMethodModel)
        XCTAssertEqual(iDealPaymentMethod.type, .ideal)
        XCTAssertEqual(iDealPaymentMethod.name, "iDeal")

        let payToPaymentMethod = try XCTUnwrap(paymentMethods.regular[35] as? PayToPaymentMethodModel)
        XCTAssertEqual(payToPaymentMethod.type.rawValue, "payto")
        XCTAssertEqual(payToPaymentMethod.name, "payto")

        let irisPaymentMethod = try XCTUnwrap(paymentMethods.regular[36] as? GenericPaymentMethodModel)
        XCTAssertEqual(irisPaymentMethod.type.rawValue, "iris")
        XCTAssertEqual(irisPaymentMethod.name, "IRIS")

        let bizumPaymentMethod = try XCTUnwrap(paymentMethods.regular[37] as? GenericPaymentMethodModel)
        XCTAssertEqual(bizumPaymentMethod.type.rawValue, "bizum")
        XCTAssertEqual(bizumPaymentMethod.name, "Bizum")
    }
    
    // MARK: - Misc

    func test_decodingPaymentMethods_withNullValues() throws {

        let json = """
        {
            "storedPaymentMethods": null,
            "paymentMethods": [
                {
                    "brand": null,
                    "brands": [
                        "visa",
                        "mc",
                        "diners",
                        "discover",
                        "maestro"
                    ],
                    "issuers": null,
                    "configuration": null,
                    "fundingSource": null,
                    "group": null,
                    "inputDetails": null,
                    "name": "Card payment",
                    "type": "scheme"
                }
            ]
        }
        """

        let paymentMethods = try JSONDecoder().decode(PaymentMethodsModel.self, from: XCTUnwrap(json.data(using: .utf8)))
        XCTAssertEqual(paymentMethods.regular.count, 1)
        XCTAssertEqual(paymentMethods.stored.count, 0)
        XCTAssertTrue(paymentMethods.regular[0] is CardPaymentMethodModel)
    }
    
    func test_equality() {
        XCTAssertFalse(
            BLIKPaymentMethodModel(type: .blik, name: "blik") ==
                StoredBLIKPaymentMethodModel(
                    type: .blik,
                    name: "blik",
                    identifier: "efefew",
                    supportedShopperInteractions: [.shopperNotPresent]
                )
        )
        XCTAssertFalse(
            StoredPayPalPaymentMethodModel(
                type: .payPal,
                name: "payPal",
                identifier: "12334",
                supportedShopperInteractions: [.shopperPresent],
                emailAddress: "email"
            ) ==
                GenericPaymentMethodModel(type: .payPal, name: "payPal")
        )
        XCTAssertTrue(
            StoredPayPalPaymentMethodModel(
                type: .payPal,
                name: "payPal",
                identifier: "12334",
                supportedShopperInteractions: [.shopperPresent],
                emailAddress: "email"
            ) ==
                StoredPayPalPaymentMethodModel(
                    type: .payPal,
                    name: "payPal",
                    identifier: "12334",
                    supportedShopperInteractions: [.shopperPresent],
                    emailAddress: "email"
                )
        )
        XCTAssertFalse(
            StoredPayPalPaymentMethodModel(
                type: .payPal,
                name: "payPal",
                identifier: "XXX",
                supportedShopperInteractions: [.shopperPresent],
                emailAddress: "email"
            ) ==
                StoredPayPalPaymentMethodModel(
                    type: .payPal,
                    name: "payPal",
                    identifier: "12334",
                    supportedShopperInteractions: [.shopperPresent],
                    emailAddress: "email"
                )
        )
        XCTAssertFalse(
            StoredPayPalPaymentMethodModel(
                type: PaymentMethodType(rawValue: "payPalx"),
                name: "payPal",
                identifier: "XXX",
                supportedShopperInteractions: [.shopperPresent],
                emailAddress: "email"
            ) ==
                StoredPayPalPaymentMethodModel(
                    type: .payPal,
                    name: "payPal",
                    identifier: "12334",
                    supportedShopperInteractions: [.shopperPresent],
                    emailAddress: "email"
                )
        )
        XCTAssertFalse(
            StoredPayPalPaymentMethodModel(
                type: .payPal,
                name: "payPal",
                identifier: "XXX",
                supportedShopperInteractions: [.shopperPresent],
                emailAddress: "email"
            ) ==
                StoredPayPalPaymentMethodModel(
                    type: .payPal,
                    name: "payPal",
                    identifier: "12334",
                    supportedShopperInteractions: [.shopperNotPresent],
                    emailAddress: "email"
                )
        )
        XCTAssertFalse(
            StoredPayPalPaymentMethodModel(
                type: .payPal,
                name: "payPal",
                identifier: "payPal_id",
                supportedShopperInteractions: [.shopperPresent],
                emailAddress: "email"
            ) ==
                StoredBLIKPaymentMethodModel(
                    type: .payPal,
                    name: "payPal",
                    identifier: "payPal_id",
                    supportedShopperInteractions: [.shopperPresent]
                )
        )
    }
    
    // MARK: - Card
    
    func test_decodingCreditCardPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(creditCardDictionary) as CardPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "scheme")
        XCTAssertEqual(paymentMethod.name, "Credit Card")
        XCTAssertEqual(paymentMethod.fundingSource, .credit)
        XCTAssertEqual(paymentMethod.brands, [.masterCard, .visa, .americanExpress])
        testCoding(paymentMethod)
    }
    
    func test_decodingDebitCardPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(debitCardDictionary) as CardPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "scheme")
        XCTAssertEqual(paymentMethod.name, "Credit Card")
        XCTAssertEqual(paymentMethod.fundingSource, .debit)
        XCTAssertEqual(paymentMethod.brands, [.masterCard, .visa, .americanExpress])
        testCoding(paymentMethod)
    }
    
    func test_decodingBCMCCardPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(bcmcCardDictionary) as CardPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "bcmc")
        XCTAssertEqual(paymentMethod.name, "Bancontact card")
        XCTAssertEqual(paymentMethod.brands, [])
        testCoding(paymentMethod)
    }
    
    func test_decodingCardPaymentMethod_withoutBrands() throws {
        var dictionary = creditCardDictionary
        dictionary.removeValue(forKey: "brands")
        
        let paymentMethod = try AdyenCoder.decode(dictionary) as CardPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "scheme")
        XCTAssertEqual(paymentMethod.name, "Credit Card")
        XCTAssertTrue(paymentMethod.brands.isEmpty)
        testCoding(paymentMethod)
    }
    
    func test_decodingStoredCreditCardPaymentMethod() throws {
        var paymentMethod = try AdyenCoder.decode(storedCreditCardDictionary) as StoredCardPaymentMethodModel
        paymentMethod.descriptionProvider = try descriptionProvider(year: 2018, month: 8)
        let expectedLocalizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)
        XCTAssertEqual(paymentMethod.type.rawValue, "scheme")
        XCTAssertEqual(paymentMethod.name, "VISA")
        XCTAssertEqual(paymentMethod.brand, .visa)
        XCTAssertEqual(paymentMethod.lastFour, "1111")
        XCTAssertEqual(paymentMethod.expiryMonth, "08")
        XCTAssertEqual(paymentMethod.expiryYear, "2018")
        XCTAssertEqual(paymentMethod.holderName, "test")
        XCTAssertEqual(paymentMethod.fundingSource, .credit)
        XCTAssertEqual(paymentMethod.supportedShopperInteractions, [.shopperPresent, .shopperNotPresent])
        XCTAssertEqual(paymentMethod.displayInformation(using: nil), expectedStoredCardPaymentMethodDisplayInfo(method: paymentMethod, localizationParameters: nil))
        XCTAssertEqual(paymentMethod.displayInformation(using: expectedLocalizationParameters), expectedStoredCardPaymentMethodDisplayInfo(method: paymentMethod, localizationParameters: expectedLocalizationParameters))
        testCoding(paymentMethod)
    }
    
    func test_decodingStoredDebitCardPaymentMethod() throws {
        var paymentMethod = try AdyenCoder.decode(storedDebitCardDictionary) as StoredCardPaymentMethodModel
        paymentMethod.descriptionProvider = try descriptionProvider(year: 2018, month: 8)
        let expectedLocalizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)
        XCTAssertEqual(paymentMethod.type.rawValue, "scheme")
        XCTAssertEqual(paymentMethod.name, "VISA")
        XCTAssertEqual(paymentMethod.brand, .visa)
        XCTAssertEqual(paymentMethod.lastFour, "1111")
        XCTAssertEqual(paymentMethod.expiryMonth, "08")
        XCTAssertEqual(paymentMethod.expiryYear, "2018")
        XCTAssertEqual(paymentMethod.holderName, "test")
        XCTAssertEqual(paymentMethod.fundingSource, .debit)
        XCTAssertEqual(paymentMethod.supportedShopperInteractions, [.shopperPresent, .shopperNotPresent])
        XCTAssertEqual(paymentMethod.displayInformation(using: nil), expectedStoredCardPaymentMethodDisplayInfo(method: paymentMethod, localizationParameters: nil))
        XCTAssertEqual(paymentMethod.displayInformation(using: expectedLocalizationParameters), expectedStoredCardPaymentMethodDisplayInfo(method: paymentMethod, localizationParameters: expectedLocalizationParameters))
        testCoding(paymentMethod)
    }
    
    func expectedStoredCardPaymentMethodDisplayInfo(method: StoredCardPaymentMethodModel, localizationParameters: LocalizationParameters?) -> DisplayInformation {
        let accessibilityLabel = "\(method.name), Last 4 digits: \(method.lastFour.map { String($0) }.joined(separator: ", "))"

        return DisplayInformation(
            title: String.Adyen.securedString + method.lastFour,
            subtitle: method.name,
            logoName: method.brand.rawValue,
            accessibilityLabel: accessibilityLabel
        )
    }
    
    func test_storedCardDisplayInformation_showsExpiredStartingTheFollowingMonth() throws {
        var paymentMethod = try AdyenCoder.decode(storedCreditCardDictionary) as StoredCardPaymentMethodModel
        let calendar = Calendar(identifier: .gregorian)
        paymentMethod.descriptionProvider = try StoredCardDescriptionProvider(
            currentDate: date(year: 2018, month: 9, day: 1, calendar: calendar),
            calendar: calendar
        )

        let displayInformation = paymentMethod.displayInformation(using: nil)

        XCTAssertEqual(displayInformation.title, String.Adyen.securedString + "1111")
        XCTAssertEqual(displayInformation.subtitle, "Expired")
        XCTAssertEqual(displayInformation.subtitleStatus, .warning)
        XCTAssertEqual(displayInformation.accessibilityLabel, "VISA, Last 4 digits: 1, 1, 1, 1, Expired")
    }

    func test_storedCardDisplayInformation_keepsExpiryMonthValid() throws {
        var paymentMethod = try AdyenCoder.decode(storedCreditCardDictionary) as StoredCardPaymentMethodModel
        let calendar = Calendar(identifier: .gregorian)
        paymentMethod.descriptionProvider = try StoredCardDescriptionProvider(
            currentDate: date(year: 2018, month: 8, day: 31, calendar: calendar),
            calendar: calendar
        )

        let displayInformation = paymentMethod.displayInformation(using: nil)

        XCTAssertEqual(displayInformation.subtitle, "VISA")
        XCTAssertEqual(displayInformation.subtitleStatus, .normal)
        XCTAssertEqual(displayInformation.accessibilityLabel, "VISA, Last 4 digits: 1, 1, 1, 1")
    }

    func test_storedCardDisplayInformation_twoDigitExpiryYear_keepsCurrentExpiryMonthValid() throws {
        let calendar = Calendar(identifier: .gregorian)
        let displayInformation = try displayInformation(
            expiryMonth: "03",
            expiryYear: "30",
            currentDate: date(year: 2030, month: 3, day: 31, calendar: calendar),
            calendar: calendar
        )

        XCTAssertEqual(displayInformation.subtitle, "VISA")
    }

    func test_storedCardDisplayInformation_twoDigitExpiryYear_showsExpiredStartingTheFollowingMonth() throws {
        let calendar = Calendar(identifier: .gregorian)
        let displayInformation = try displayInformation(
            expiryMonth: "03",
            expiryYear: "30",
            currentDate: date(year: 2030, month: 4, day: 1, calendar: calendar),
            calendar: calendar
        )

        XCTAssertEqual(displayInformation.subtitle, "Expired")
    }

    func test_storedCardDisplayInformation_twoDigitExpiryYear_keepsFutureCardValid() throws {
        let calendar = Calendar(identifier: .gregorian)
        let displayInformation = try displayInformation(
            expiryMonth: "12",
            expiryYear: "34",
            currentDate: date(year: 2030, month: 4, day: 1, calendar: calendar),
            calendar: calendar
        )

        XCTAssertEqual(displayInformation.subtitle, "VISA")
    }

    func test_storedCardDisplayInformation_invalidExpiryValues_doNotMarkCardExpired() throws {
        let calendar = Calendar(identifier: .gregorian)
        let currentDate = try date(year: 2030, month: 4, day: 1, calendar: calendar)

        for (expiryMonth, expiryYear) in [
            ("3", "30"),
            ("00", "30"),
            ("13", "30"),
            ("03", "3"),
            ("03", "300"),
            ("03", "XX")
        ] {
            let displayInformation = try displayInformation(
                expiryMonth: expiryMonth,
                expiryYear: expiryYear,
                currentDate: currentDate,
                calendar: calendar
            )

            XCTAssertEqual(displayInformation.subtitle, "VISA", "Expected \(expiryMonth)/\(expiryYear) to be treated as invalid")
        }
    }

    func test_storedBCMCDisplayInformation_showsExpiredStartingTheFollowingMonth() throws {
        var paymentMethod = try AdyenCoder.decode(storedBcmcDictionary) as StoredBCMCPaymentMethodModel
        let calendar = Calendar(identifier: .gregorian)
        paymentMethod.descriptionProvider = try StoredCardDescriptionProvider(
            currentDate: date(year: 2020, month: 11, day: 1, calendar: calendar),
            calendar: calendar
        )

        let displayInformation = paymentMethod.displayInformation(using: nil)

        XCTAssertEqual(displayInformation.title, String.Adyen.securedString + "4449")
        XCTAssertEqual(displayInformation.subtitle, "Expired")
        XCTAssertEqual(displayInformation.accessibilityLabel, "Maestro, Last 4 digits: 4, 4, 4, 9, Expired")
    }

    // MARK: - Issuer List
    
    func test_decodingIssuerListPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(issuerListDictionary) as IssuerListPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "onlineBanking_PL")
        XCTAssertEqual(paymentMethod.name, "Online Banking")
        
        XCTAssertEqual(paymentMethod.issuers.count, 3)
        XCTAssertEqual(paymentMethod.issuers[0].identifier, "xxxx")
        XCTAssertEqual(paymentMethod.issuers[0].name, "Test Issuer 1")
        XCTAssertEqual(paymentMethod.issuers[1].identifier, "xxxx")
        XCTAssertEqual(paymentMethod.issuers[1].name, "Test Issuer 2")
        XCTAssertEqual(paymentMethod.issuers[2].identifier, "xxxx")
        XCTAssertEqual(paymentMethod.issuers[2].name, "Test Issuer 3")
        
        testCoding(paymentMethod)
    }

    func test_decodingIssuerListPaymentMethod_withLegacyDetails_shouldUseTopLevelIssuers() throws {
        var dictionary = issuerListDictionary
        dictionary["details"] = [[
            "key": "issuer",
            "type": "select",
            "items": [["id": "legacy", "name": "Legacy Issuer"]]
        ]]

        let paymentMethod = try AdyenCoder.decode(dictionary) as IssuerListPaymentMethodModel

        XCTAssertEqual(paymentMethod.issuers.map(\.identifier), ["xxxx", "xxxx", "xxxx"])
        XCTAssertEqual(paymentMethod.issuers.map(\.name), ["Test Issuer 1", "Test Issuer 2", "Test Issuer 3"])
        testCoding(paymentMethod)
    }

    func test_decodingIssuerListPaymentMethod_withOnlyLegacyDetails_shouldThrowMissingIssuers() throws {
        var dictionary = issuerListDictionary
        dictionary["issuers"] = nil
        dictionary["details"] = [[
            "key": "issuer",
            "type": "select",
            "items": [["id": "legacy", "name": "Legacy Issuer"]]
        ]]

        XCTAssertThrowsError(try AdyenCoder.decode(dictionary) as IssuerListPaymentMethodModel) { error in
            guard case let DecodingError.keyNotFound(key, _) = error else {
                return XCTFail("Expected missing issuers key, got \(error)")
            }
            XCTAssertEqual(key.stringValue, "issuers")
        }
    }

    func test_decodingIssuerListPaymentMethod_withEmptyIssuers_shouldDecodeEmptyList() throws {
        var dictionary = issuerListDictionary
        dictionary["issuers"] = [] as [[String: Any]]

        let paymentMethod = try AdyenCoder.decode(dictionary) as IssuerListPaymentMethodModel

        XCTAssertTrue(paymentMethod.issuers.isEmpty)
        testCoding(paymentMethod)
    }
    
    // MARK: - SEPA Direct Debit
    
    let sepaDirectDebitDictionary = [
        "type": "sepadirectdebit",
        "name": "SEPA Direct Debit"
    ] as [String: Any]
    
    func test_decodingSEPADirectDebitPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(sepaDirectDebitDictionary) as SEPADirectDebitPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "sepadirectdebit")
        XCTAssertEqual(paymentMethod.name, "SEPA Direct Debit")
        testCoding(paymentMethod)
    }
    
    // MARK: - Stored PayPal
    
    func test_decodingPayPalPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(storedPayPalDictionary) as StoredPayPalPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "paypal")
        XCTAssertEqual(paymentMethod.identifier, "9314881977134903")
        XCTAssertEqual(paymentMethod.name, "PayPal")
        XCTAssertEqual(paymentMethod.emailAddress, "example@shopper.com")
        XCTAssertEqual(paymentMethod.supportedShopperInteractions, [.shopperPresent, .shopperNotPresent])
        testCoding(paymentMethod)
    }
    
    // MARK: - Apple Pay
    
    func test_decodingApplePayPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(applePayDictionary) as ApplePayPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "applepay")
        XCTAssertEqual(paymentMethod.name, "Apple Pay")
        testCoding(paymentMethod)
    }
    
    // MARK: - Bancontact
    
    func test_decodingBancontactPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(bcmcCardDictionary) as BCMCPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "bcmc")
        XCTAssertEqual(paymentMethod.name, "Bancontact card")
        testCoding(paymentMethod)
    }
    
    // MARK: - GiroPay
    
    func test_decodingGiropayPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(giroPayDictionaryWithOptionalDetails) as GenericPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "giropay")
        XCTAssertEqual(paymentMethod.name, "GiroPay")
        testCoding(paymentMethod)
    }

    // MARK: - Seven Eleven

    func test_decodingSevenElevenPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(sevenElevenDictionary) as SevenElevenPaymentMethodModel
        XCTAssertEqual(paymentMethod.name, "7-Eleven")
        XCTAssertEqual(paymentMethod.type.rawValue, "econtext_seven_eleven")
        testCoding(paymentMethod)
    }

    // MARK: - E-Context Online

    func test_decodingEContextOnlinePaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(econtextOnline) as EContextPaymentMethodModel
        XCTAssertEqual(paymentMethod.name, "Online Banking")
        XCTAssertEqual(paymentMethod.type.rawValue, "econtext_online")
        testCoding(paymentMethod)
    }
    
    // MARK: - OXXO

    func test_decodingOXXOPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(oxxo) as OXXOPaymentMethod
        XCTAssertEqual(paymentMethod.name, "OXXO")
        XCTAssertEqual(paymentMethod.type.rawValue, "oxxo")
        testCoding(paymentMethod)
    }

    // MARK: - E-Context ATM

    func test_decodingEContextATMPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(econtextATM) as EContextPaymentMethodModel
        XCTAssertEqual(paymentMethod.name, "Pay-easy ATM")
        XCTAssertEqual(paymentMethod.type.rawValue, "econtext_atm")
        testCoding(paymentMethod)
    }

    // MARK: - E-Context Stores

    func test_decodingEContextStoresPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(econtextStores) as EContextPaymentMethodModel
        XCTAssertEqual(paymentMethod.name, "Convenience Stores")
        XCTAssertEqual(paymentMethod.type.rawValue, "econtext_stores")
        testCoding(paymentMethod)
    }
    
    // MARK: - Stored Bancontact
    
    func test_decodingStoredBancontactPaymentMethod() throws {
        var paymentMethod = try AdyenCoder.decode(storedBcmcDictionary) as StoredBCMCPaymentMethodModel
        paymentMethod.descriptionProvider = try descriptionProvider(year: 2020, month: 10)
        let expectedLocalizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)
        XCTAssertEqual(paymentMethod.type.rawValue, "bcmc")
        XCTAssertEqual(paymentMethod.brand, "bcmc")
        XCTAssertEqual(paymentMethod.name, "Maestro")
        XCTAssertEqual(paymentMethod.expiryYear, "2020")
        XCTAssertEqual(paymentMethod.expiryMonth, "10")
        XCTAssertEqual(paymentMethod.identifier, "8415736344108917")
        XCTAssertEqual(paymentMethod.holderName, "Checkout Shopper PlaceHolder")
        XCTAssertEqual(paymentMethod.supportedShopperInteractions, [.shopperPresent])
        XCTAssertEqual(paymentMethod.lastFour, "4449")
        let expectedDisplayInfo = expectedBancontactCardDisplayInfo(method: paymentMethod, localizationParameters: nil)
        XCTAssertEqual(paymentMethod.displayInformation(using: nil), expectedDisplayInfo)
        XCTAssertEqual(
            paymentMethod.displayInformation(using: expectedLocalizationParameters),
            expectedBancontactCardDisplayInfo(method: paymentMethod, localizationParameters: expectedLocalizationParameters)
        )
        testCoding(paymentMethod)
    }

    // MARK: - MBWay

    func test_decodingMBWayPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(mbway) as MBWayPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "mbway")
        XCTAssertEqual(paymentMethod.name, "MB WAY")
        testCoding(paymentMethod)
    }

    // MARK: - Doku wallet

    func test_decodingDokuWalletPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(dokuWallet) as DokuPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "doku_wallet")
        XCTAssertEqual(paymentMethod.name, "DOKU wallet")
        testCoding(paymentMethod)
    }
    
    func expectedBancontactCardDisplayInfo(
        method: StoredBCMCPaymentMethodModel,
        localizationParameters: LocalizationParameters?
    ) -> DisplayInformation {
        let accessibilityLabel = "\(method.name), Last 4 digits: \(method.lastFour.map { String($0) }.joined(separator: ", "))"

        return DisplayInformation(
            title: String.Adyen.securedString + method.lastFour,
            subtitle: method.name,
            logoName: method.brand,
            accessibilityLabel: accessibilityLabel
        )
    }

    // MARK: - GiftCard

    func test_decodingGiftCardPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(giftCard) as GiftCardPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "giftcard")
        XCTAssertEqual(paymentMethod.name, "Generic GiftCard")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).title, "Generic GiftCard")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).logoName, "genericgiftcard")
        testCoding(paymentMethod)
    }
    
    func test_decodingMealVoucherPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(mealVoucherSodexo) as MealVoucherPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "mealVoucher_FR_sodexo")
        XCTAssertEqual(paymentMethod.name, "Sodexo")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).title, "Sodexo")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).logoName, "mealVoucher_FR_sodexo")
        testCoding(paymentMethod)
    }
    
    // MARK: - Boleto

    func test_decodingBoletoBancarioPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(boletoBancario) as BoletoPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "boletobancario")
        XCTAssertEqual(paymentMethod.name, "Boleto Bancario")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).title, "Boleto Bancario")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).logoName, "boletobancario")
        testCoding(paymentMethod)
    }

    func test_decodingBoletoBancarioSantanderPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(boletoBancarioSantander) as BoletoPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "boletobancario_santander")
        XCTAssertEqual(paymentMethod.name, "Boleto Bancario")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).title, "Boleto Bancario")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).logoName, "boletobancario_santander")
        testCoding(paymentMethod)
    }

    func test_decodingBoletoBancarioItauPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(boletoBancarioItau) as BoletoPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "boletobancario_itau")
        XCTAssertEqual(paymentMethod.name, "Boleto Bancario")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).title, "Boleto Bancario")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).logoName, "boletobancario_itau")
        testCoding(paymentMethod)
    }

    func test_decodingPrimeiroPayBoletoPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(primeiroPayBoleto) as BoletoPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "primeiropay_boleto")
        XCTAssertEqual(paymentMethod.name, "Boleto Bancario")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).title, "Boleto Bancario")
        XCTAssertEqual(paymentMethod.displayInformation(using: nil).logoName, "primeiropay_boleto")
        testCoding(paymentMethod)
    }

    // MARK: - BACS Direct Debit

    func test_decodingBACSDirectDebitPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(bacsDirectDebit) as BACSDirectDebitPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "directdebit_GB")
        XCTAssertEqual(paymentMethod.name, "BACS Direct Debit")
        testCoding(paymentMethod)
    }

    // MARK: - ACH Direct Debit

    func test_decodingACHDirectDebitPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(achDirectDebit) as ACHDirectDebitPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "ach")
        XCTAssertEqual(paymentMethod.name, "ACH Direct Debit")
        testCoding(paymentMethod)
    }
    
    func test_decodingStoredACHDirectDebitPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(storedACHDictionary) as StoredACHDirectDebitPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "ach")
        XCTAssertEqual(paymentMethod.name, "ACH Direct Debit")
        XCTAssertEqual(paymentMethod.bankAccountNumber, "123456789")
        testCoding(paymentMethod)
    }
    
    // MARK: - Cash App
    
    func test_decodingCashAppPayPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(cashAppPay) as CashAppPayPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "cashapp")
        XCTAssertEqual(paymentMethod.name, "Cash App Pay")
        testCoding(paymentMethod)
    }
    
    // MARK: - Qiwi App
    
    func test_decodingQiwiPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(qiwiWallet) as QiwiWalletPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "qiwiwallet")
        XCTAssertEqual(paymentMethod.name, "Qiwi Wallet")
        testCoding(paymentMethod)
    }
    
    // MARK: PayTo
    
    func test_decodingPayToPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(payto) as PayToPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "payto")
        XCTAssertEqual(paymentMethod.name, "payto")
        testCoding(paymentMethod)
    }
    
    func test_decodingStoredPayToPaymentMethod() throws {
        let paymentMethod = try AdyenCoder.decode(storedPayToDictionary) as StoredPayToPaymentMethodModel
        XCTAssertEqual(paymentMethod.type.rawValue, "payto")
        XCTAssertEqual(paymentMethod.name, "payto")
        XCTAssertEqual(paymentMethod.label, "•••••••2311")
        testCoding(paymentMethod)
    }
    
    // MARK: - Pay by Bank
    
    func test_decodingPayByBankPaymentMethod_withoutIssuers_decodesAsGeneric() throws {
        // Germany variant - no issuer selection
        let paymentMethods = try AdyenCoder.decode([
            "paymentMethods": [payByBankGeneric]
        ]) as PaymentMethodsModel
        
        let paymentMethod = try XCTUnwrap(paymentMethods.regular.first as? GenericPaymentMethodModel)
        XCTAssertEqual(paymentMethod.type, .payByBank)
        XCTAssertEqual(paymentMethod.name, "Pay by Bank")
    }
    
    func test_decodingPayByBankPaymentMethod_withIssuers_decodesAsIssuerList() throws {
        // UK variant - with issuer selection
        let paymentMethods = try AdyenCoder.decode([
            "paymentMethods": [payByBankIssuerList]
        ]) as PaymentMethodsModel
        
        let paymentMethod = try XCTUnwrap(paymentMethods.regular.first as? IssuerListPaymentMethodModel)
        XCTAssertEqual(paymentMethod.type, .payByBank)
        XCTAssertEqual(paymentMethod.name, "Pay by Bank")
        XCTAssertEqual(paymentMethod.issuers.count, 4)
        XCTAssertEqual(paymentMethod.issuers[0].identifier, "uk-demobank-open-banking-handoff")
        XCTAssertEqual(paymentMethod.issuers[0].name, "Tink Demo Bank")
    }
    
    // MARK: - Stored Payment Method Presentation

    func test_storedPaymentMethodDisplayInformation_matchesSharedPresentation() throws {
        let cashAppPay = try AdyenCoder.decode([
            "type": "cashapp",
            "id": "cash-app-id",
            "name": "Cash App Pay",
            "cashtag": "$shopper",
            "supportedShopperInteractions": ["Ecommerce"]
        ]) as StoredCashAppPayPaymentMethodModel
        let payByBank = try AdyenCoder.decode([
            "type": "paybybank",
            "id": "pay-by-bank-id",
            "name": "Pay by Bank US",
            "label": "Primary checking",
            "supportedShopperInteractions": ["Ecommerce"]
        ]) as StoredPayByBankUSPaymentMethodModel
        let payByBankWithoutLabel = try AdyenCoder.decode([
            "type": "paybybank",
            "id": "pay-by-bank-no-label-id",
            "name": "Pay by Bank US",
            "supportedShopperInteractions": ["Ecommerce"]
        ]) as StoredPayByBankUSPaymentMethodModel
        let payTo = try AdyenCoder.decode(storedPayToDictionary) as StoredPayToPaymentMethodModel
        let ach = try AdyenCoder.decode(storedACHDictionary) as StoredACHDirectDebitPaymentMethodModel
        let payPal = try AdyenCoder.decode(storedPayPalDictionary) as StoredPayPalPaymentMethodModel
        let generic = try AdyenCoder.decode([
            "type": "custom",
            "id": "generic-id",
            "name": "Generic payment method",
            "supportedShopperInteractions": ["Ecommerce"]
        ]) as StoredGenericPaymentMethodModel

        assertDisplayInformation(cashAppPay, title: "$shopper", subtitle: "Cash App Pay", logoName: "cashapp")
        assertDisplayInformation(payByBank, title: "Primary checking", subtitle: "Pay by Bank US", logoName: "paybybank")
        assertDisplayInformation(payByBankWithoutLabel, title: "Pay by Bank US", subtitle: nil, logoName: "paybybank")
        assertDisplayInformation(payTo, title: "•••••••2311", subtitle: "payto", logoName: "payto")
        assertDisplayInformation(ach, title: String.Adyen.securedString + "6789", subtitle: "ACH Direct Debit", logoName: "ach")
        assertDisplayInformation(payPal, title: "PayPal", subtitle: "example@shopper.com", logoName: "paypal")
        assertDisplayInformation(generic, title: "Generic payment method", subtitle: nil, logoName: "custom")
    }

    // MARK: - Accessibility
    
    func test_paymentMethodTypeName() {
      
        [
            PaymentMethodType.openBankingUK: "open banking UK",
            PaymentMethodType.ideal: "ideal",
            PaymentMethodType.onlineBankingPL: "online banking Poland",
            PaymentMethodType.onlineBankingCZ: "online banking Czechia",
            PaymentMethodType.onlineBankingSK: "online banking Slovakia"
        ].forEach {
            XCTAssertEqual($0.key.name, $0.value)
        }
    }

    // MARK: - Payment Method Type

    func test_paymentMethodType_coding_shouldPreserveRawValue() throws {
        for rawValue in ["scheme", "giftcard", "googlepay", "paywithgoogle", "klarna_paynow"] {
            let json = Data("\"\(rawValue)\"".utf8)
            let decoded = try JSONDecoder().decode(PaymentMethodType.self, from: json)
            XCTAssertEqual(decoded.rawValue, rawValue)
            XCTAssertEqual(try JSONEncoder().encode(decoded), json)
        }
    }

    func test_paymentMethodType_withKnownRawValue_shouldEqualStaticMember() {
        XCTAssertEqual(PaymentMethodType(rawValue: "giftcard"), .giftCard)
        XCTAssertEqual(PaymentMethodType(rawValue: "onlineBanking_PL"), .onlineBankingPL)
        XCTAssertEqual(PaymentMethodType(rawValue: "upi_qr"), .upiQR)
        XCTAssertEqual(PaymentMethodType(rawValue: "wechatpayQR"), .weChatPayQR)
        XCTAssertEqual(PaymentMethodType(rawValue: "wechatpayMiniProgram"), .weChatPayMiniProgram)
        XCTAssertEqual(PaymentMethodType(rawValue: "googlepay"), .googlePay)
        XCTAssertEqual(PaymentMethodType(rawValue: "paywithgoogle"), .googlePayLegacy)
    }

    func test_paymentMethodType_withStringLiteral_shouldEqualRawValueInit() {
        let type: PaymentMethodType = "ideal"
        XCTAssertEqual(type, PaymentMethodType(rawValue: "ideal"))
        XCTAssertEqual(type, .ideal)
        XCTAssertTrue(PaymentMethodType.scheme == "scheme")
        XCTAssertFalse(PaymentMethodType.scheme == "card")

        switch PaymentMethodType.giftCard {
        case "giftcard":
            break
        default:
            XCTFail("Expected the giftcard literal to match")
        }
    }

    func test_paymentMethodType_withTxVariantInit_shouldEqualRawValueInit() {
        XCTAssertEqual(PaymentMethodType("ideal"), PaymentMethodType(rawValue: "ideal"))
        XCTAssertEqual(PaymentMethodType("ideal"), .ideal)
        XCTAssertEqual(PaymentMethodType("some_future_method").rawValue, "some_future_method")
    }

    func test_decodingPaymentMethods_withGooglePayTypes_shouldSkipBoth() throws {
        let paymentMethods: PaymentMethodsModel = try AdyenCoder.decode([
            "paymentMethods": [
                ["type": "googlepay", "name": "Google Pay"],
                ["type": "paywithgoogle", "name": "Google Pay"],
                payPalDictionary
            ]
        ] as [String: Any])

        XCTAssertEqual(paymentMethods.regular.map(\.type), [.payPal])
    }

    func test_decodingPaymentMethods_withCardType_shouldDecodeAsGenericPaymentMethod() throws {
        let paymentMethods: PaymentMethodsModel = try AdyenCoder.decode([
            "paymentMethods": [
                ["type": "card", "name": "Card"]
            ]
        ] as [String: Any])

        XCTAssertEqual(paymentMethods.regular.count, 1)
        XCTAssertTrue(paymentMethods.regular[0] is GenericPaymentMethodModel)
    }

    func test_paymentMethodTypeName_withUnknownType_shouldReplaceUnderscores() {
        XCTAssertEqual(PaymentMethodType(rawValue: "klarna_paynow").name, "klarna paynow")
        XCTAssertEqual(PaymentMethodType.boletoBancario.name, "boleto bancario")
        XCTAssertEqual(PaymentMethodType.googlePayLegacy.name, "google pay")
    }

}

private extension PaymentMethodModelTests {

    func displayInformation(
        expiryMonth: String,
        expiryYear: String,
        currentDate: Date,
        calendar: Calendar
    ) throws -> DisplayInformation {
        var dictionary = storedCreditCardDictionary
        dictionary["expiryMonth"] = expiryMonth
        dictionary["expiryYear"] = expiryYear
        var paymentMethod = try AdyenCoder.decode(dictionary) as StoredCardPaymentMethodModel
        paymentMethod.descriptionProvider = StoredCardDescriptionProvider(
            currentDate: currentDate,
            calendar: calendar
        )
        return paymentMethod.displayInformation(using: nil)
    }

    func descriptionProvider(year: Int, month: Int) throws -> StoredCardDescriptionProvider {
        let calendar = Calendar(identifier: .gregorian)
        return try StoredCardDescriptionProvider(
            currentDate: date(year: year, month: month, day: 1, calendar: calendar),
            calendar: calendar
        )
    }

    func date(year: Int, month: Int, day: Int, calendar: Calendar) throws -> Date {
        try XCTUnwrap(calendar.date(from: DateComponents(year: year, month: month, day: day)))
    }
    
    func assertDisplayInformation(
        _ paymentMethod: any StoredPaymentMethodModel,
        title: String,
        subtitle: String?,
        logoName: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let displayInformation = paymentMethod.displayInformation(using: nil)
        XCTAssertEqual(displayInformation.title, title, file: file, line: line)
        XCTAssertEqual(displayInformation.subtitle, subtitle, file: file, line: line)
        XCTAssertEqual(displayInformation.logoName, logoName, file: file, line: line)
    }

    func testCoding<T: PaymentMethodModel>(_ paymentMethod: T) {
        do {
            let encoded: Data = try AdyenCoder.encode(paymentMethod)
            let decoded: T = try AdyenCoder.decode(encoded)
            
            // Re-Encode to compare if the data is still the same after the roundtrip
            let reEncoded: Data = try AdyenCoder.encode(decoded)
            
            XCTAssertEqual(
                String(data: encoded, encoding: .utf8),
                String(data: reEncoded, encoding: .utf8)
            )
        } catch {
            XCTFail(error.localizedDescription)
        }
    }
}
