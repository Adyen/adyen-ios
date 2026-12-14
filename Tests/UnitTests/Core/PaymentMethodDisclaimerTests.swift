//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import XCTest

final class PaymentMethodDisclaimerTests: XCTestCase {

    private let message = "Achtung! Kreditaufnahme kostet Geld. Es gelten die %{linkText}."
    private let linkText = "AGB"
    private let link = "https://www.adyen.com/terms"
    private let expectedDisplayText = "Achtung! Kreditaufnahme kostet Geld. Es gelten die AGB."

    // MARK: - Decoding

    func testDisclaimerIsReadFromConfigurationOfRegularAndStoredPaymentMethods() throws {
        let paymentMethods = try decode(
            regular: [
                paymentMethod(type: "klarna", configuration: fullConfiguration),
                paymentMethod(type: "ideal")
            ],
            stored: [storedCard(configuration: fullConfiguration)]
        )

        XCTAssertEqual(paymentMethods.regular.count, 2)
        XCTAssertEqual(paymentMethods.stored.count, 1)

        let regularDisclaimer = try XCTUnwrap(paymentMethods.regular[0].disclaimer)
        XCTAssertEqual(regularDisclaimer.message, message)
        XCTAssertEqual(regularDisclaimer.linkText, linkText)
        XCTAssertEqual(regularDisclaimer.link, URL(string: link))

        XCTAssertNil(paymentMethods.regular[1].disclaimer)

        XCTAssertTrue(paymentMethods.stored[0] is StoredCardPaymentMethod)
        XCTAssertEqual(paymentMethods.stored[0].disclaimer, regularDisclaimer)
    }

    func testDisclaimerIsReadForEveryPaymentMethodType() throws {
        var definitions: [[String: Any]] = [
            "scheme", "bcmc", "ideal", "sepadirectdebit", "directdebit_GB", "ach", "paypal", "klarna",
            "bizum", "wechatpaySDK", "mbway", "blik", "doku_wallet", "econtext_seven_eleven", "econtext_stores",
            "boletobancario", "affirm", "atome", "upi", "twint", "paybybank_AIS_DD", "payto", "unknown_type"
        ].map { paymentMethod(type: $0, configuration: fullConfiguration) }

        definitions.append(
            paymentMethod(type: "giftcard", configuration: fullConfiguration).merging(["brand": "genericgiftcard"]) { $1 }
        )
        definitions.append(
            paymentMethod(type: "mealVoucher_FR_sodexo", configuration: fullConfiguration)
        )
        definitions.append(
            paymentMethod(type: "onlineBanking_CZ", configuration: fullConfiguration)
                .merging(["issuers": [["id": "1", "name": "Issuer"]]]) { $1 }
        )
        definitions.append(
            paymentMethod(
                type: "applepay",
                configuration: fullConfiguration.merging(["merchantId": "merchant", "merchantName": "name"]) { $1 }
            ).merging(["brands": ["visa"]]) { $1 }
        )
        definitions.append(
            paymentMethod(type: "eps", configuration: fullConfiguration)
                .merging(["issuers": [["id": "1", "name": "Issuer"]]]) { $1 }
        )

        let paymentMethods = try decode(regular: definitions)

        XCTAssertEqual(
            paymentMethods.regular.map(\.type.rawValue),
            definitions.compactMap { $0["type"] as? String }
        )
        paymentMethods.regular.forEach {
            XCTAssertNotNil($0.disclaimer, "Missing disclaimer for \($0.type.rawValue) (\(type(of: $0)))")
        }
    }

    func testDisclaimerIsReadForEveryStoredPaymentMethodType() throws {
        let definitions: [[String: Any]] = [
            storedCreditCardDictionary,
            storedBcmcDictionary,
            storedPayPalDictionary,
            storedBlik,
            storedACHDictionary,
            storedPayToDictionary,
            paymentMethod(type: "unknown_type")
                .merging(["id": "1", "supportedShopperInteractions": ["Ecommerce"]]) { $1 }
        ].map { $0.merging(["configuration": fullConfiguration]) { $1 } }

        let paymentMethods = try decode(regular: [], stored: definitions)

        XCTAssertEqual(
            paymentMethods.stored.map { String(describing: Swift.type(of: $0)) },
            [
                "StoredCardPaymentMethod",
                "StoredBCMCPaymentMethod",
                "StoredPayPalPaymentMethod",
                "StoredBLIKPaymentMethod",
                "StoredACHDirectDebitPaymentMethod",
                "StoredPayToPaymentMethod",
                "StoredInstantPaymentMethod"
            ]
        )
        paymentMethods.stored.forEach {
            XCTAssertNotNil($0.disclaimer, "Missing disclaimer for \($0.type.rawValue) (\(type(of: $0)))")
        }
    }

    func testDisclaimerIsReadForCashAppPay() throws {
        let paymentMethods = try decode(regular: [cashAppPay], stored: [storedCashAppPay])

        // Cash App Pay is only decoded when its SDK is part of the build.
        try XCTSkipIf(paymentMethods.regular.isEmpty, "Cash App Pay is not available in this build")

        let regular = try XCTUnwrap(paymentMethods.regular.first as? CashAppPayPaymentMethod)
        XCTAssertEqual(regular.clientId, "client")
        XCTAssertNotNil(regular.disclaimer)

        let stored = try XCTUnwrap(paymentMethods.stored.first as? StoredCashAppPayPaymentMethod)
        XCTAssertNotNil(stored.disclaimer)
    }

    func testDisclaimerIsReadForStoredTwint() throws {
        let paymentMethods = try decode(
            regular: [],
            stored: [storedTwintDictionary.merging(["configuration": fullConfiguration]) { $1 }]
        )

        // Stored Twint is only decoded when its SDK is part of the build.
        try XCTSkipIf(paymentMethods.stored.isEmpty, "Twint is not available in this build")

        let stored = try XCTUnwrap(paymentMethods.stored.first as? StoredTwintPaymentMethod)
        XCTAssertNotNil(stored.disclaimer)
    }

    func testNoDisclaimerWhenKeysAreAbsent() throws {
        let paymentMethods = try decode(
            regular: [
                paymentMethod(type: "klarna"),
                paymentMethod(type: "klarna", configuration: [:]),
                paymentMethod(type: "klarna", configuration: ["merchantId": "merchant"]),
                paymentMethod(type: "klarna", configuration: ["disclaimerLinkText": linkText, "disclaimerLink": link])
            ]
        )

        XCTAssertEqual(paymentMethods.regular.count, 4)
        paymentMethods.regular.forEach { XCTAssertNil($0.disclaimer) }
    }

    func testNoDisclaimerWhenMessageIsBlankOrNotAString() throws {
        let paymentMethods = try decode(
            regular: [
                paymentMethod(type: "klarna", configuration: ["disclaimerMessage": ""]),
                paymentMethod(type: "klarna", configuration: ["disclaimerMessage": "  \n "]),
                paymentMethod(type: "klarna", configuration: ["disclaimerMessage": 42]),
                paymentMethod(type: "klarna", configuration: ["disclaimerMessage": "%{linkText}"])
            ]
        )

        XCTAssertEqual(paymentMethods.regular.count, 4)
        paymentMethods.regular.forEach { XCTAssertNil($0.disclaimer) }
    }

    func testOtherConfigurationValuesDoNotAffectTheDisclaimer() throws {
        let configuration = fullConfiguration.merging(["intent": "capture", "nested": ["key": 1], "flag": true]) { $1 }
        let paymentMethods = try decode(regular: [paymentMethod(type: "klarna", configuration: configuration)])

        XCTAssertEqual(paymentMethods.regular[0].disclaimer?.link, URL(string: link))
    }

    func testPaymentMethodsNotDecodedBySDKHaveNoDisclaimer() {
        XCTAssertNil(MerchantPaymentMethod().disclaimer)
    }

    // MARK: - Display

    func testDisplayTextAndLink() throws {
        let disclaimer = try XCTUnwrap(PaymentMethodDisclaimer(message: message, linkText: linkText, link: link))

        XCTAssertEqual(disclaimer.displayText, expectedDisplayText)
        let displayLink = try XCTUnwrap(disclaimer.displayLink)
        XCTAssertEqual(displayLink.url, URL(string: link))
        XCTAssertEqual((disclaimer.displayText as NSString).substring(with: displayLink.range), linkText)
    }

    func testMessageWithoutLinkIsPlainText() throws {
        let disclaimer = try XCTUnwrap(PaymentMethodDisclaimer(message: "Plain message.", linkText: nil, link: nil))

        XCTAssertEqual(disclaimer.message, "Plain message.")
        XCTAssertEqual(disclaimer.displayText, "Plain message.")
        XCTAssertNil(disclaimer.linkText)
        XCTAssertNil(disclaimer.link)
        XCTAssertNil(disclaimer.displayLink)
    }

    func testLinkFieldsWithoutPlaceholderAreKeptButNotDisplayed() throws {
        let disclaimer = try XCTUnwrap(PaymentMethodDisclaimer(message: "Plain message.", linkText: linkText, link: link))

        XCTAssertEqual(disclaimer.linkText, linkText)
        XCTAssertEqual(disclaimer.link, URL(string: link))
        XCTAssertEqual(disclaimer.displayText, "Plain message.")
        XCTAssertNil(disclaimer.displayLink)
    }

    func testPlaceholderWithoutLinkShowsLinkTextAsPlainText() throws {
        let disclaimer = try XCTUnwrap(PaymentMethodDisclaimer(message: message, linkText: linkText, link: nil))

        XCTAssertEqual(disclaimer.message, message)
        XCTAssertEqual(disclaimer.displayText, expectedDisplayText)
        XCTAssertNil(disclaimer.displayLink)
    }

    func testPlaceholderWithoutLinkTextIsRemoved() throws {
        let disclaimer = try XCTUnwrap(PaymentMethodDisclaimer(message: message, linkText: " ", link: link))

        XCTAssertEqual(disclaimer.linkText, " ")
        XCTAssertEqual(disclaimer.displayText, "Achtung! Kreditaufnahme kostet Geld. Es gelten die .")
        XCTAssertNil(disclaimer.displayLink)
    }

    func testOnlyWebLinksAreDisplayedAsLinks() throws {
        try ["tel:+31201234567", "myapp://terms", "javascript:alert(1)", "file:///etc/hosts", "https://"].forEach {
            let disclaimer = try XCTUnwrap(PaymentMethodDisclaimer(message: message, linkText: linkText, link: $0))
            XCTAssertEqual(disclaimer.link?.absoluteString, $0, "The link is kept as returned")
            XCTAssertNil(disclaimer.displayLink, "Link should not be displayed: \($0)")
            XCTAssertEqual(disclaimer.displayText, expectedDisplayText)
        }

        try ["https://www.adyen.com/terms", "HTTP://adyen.com", "https://adyen.com/a?b=c"].forEach {
            let disclaimer = try XCTUnwrap(PaymentMethodDisclaimer(message: message, linkText: linkText, link: $0))
            XCTAssertNotNil(disclaimer.displayLink, "Link should be displayed: \($0)")
        }
    }

    func testLinkRangeUsesUTF16Offsets() throws {
        let disclaimer = try XCTUnwrap(
            PaymentMethodDisclaimer(message: "👍🏽 Für %{linkText} hier", linkText: "Bedingungen 📄", link: link)
        )

        let range = try XCTUnwrap(disclaimer.displayLink?.range)
        XCTAssertEqual((disclaimer.displayText as NSString).substring(with: range), "Bedingungen 📄")
    }

    // MARK: - Display information

    func testMerchantProvidedDisplayInformationDoesNotRemoveDisclaimer() throws {
        var paymentMethods = try decode(regular: [paymentMethod(type: "klarna", configuration: fullConfiguration)])
        let expectedDisclaimer = try XCTUnwrap(paymentMethods.regular[0].disclaimer)

        paymentMethods.overrideDisplayInformation(
            ofRegularPaymentMethod: .other("klarna"),
            with: .init(title: "Custom title", subtitle: "Custom subtitle")
        )

        XCTAssertEqual(paymentMethods.regular[0].displayInformation(using: nil).title, "Custom title")
        XCTAssertEqual(paymentMethods.regular[0].disclaimer, expectedDisclaimer)
    }

    // MARK: - Encoding

    func testDisclaimerIsEncodedInConfiguration() throws {
        let paymentMethods = try decode(
            regular: [paymentMethod(type: "klarna", configuration: fullConfiguration), paymentMethod(type: "ideal")],
            stored: [storedCard(configuration: fullConfiguration)]
        )

        let json = try encodeToJSON(paymentMethods)
        let regular = try XCTUnwrap(json["paymentMethods"] as? [[String: Any]])
        let stored = try XCTUnwrap(json["storedPaymentMethods"] as? [[String: Any]])

        XCTAssertEqual(regular[0]["configuration"] as? [String: String], fullConfiguration as? [String: String])
        XCTAssertNil(regular[1]["configuration"])
        XCTAssertEqual(stored[0]["configuration"] as? [String: String], fullConfiguration as? [String: String])
    }

    func testDisclaimerIsEncodedAsReturned() throws {
        let configuration = ["disclaimerMessage": "Plain message.", "disclaimerLink": "myapp://terms"]
        let paymentMethods = try decode(regular: [paymentMethod(type: "klarna", configuration: configuration)])

        let json = try encodeToJSON(paymentMethods)
        let regular = try XCTUnwrap(json["paymentMethods"] as? [[String: Any]])

        XCTAssertEqual(regular[0]["configuration"] as? [String: String], configuration)
    }

    func testDisclaimerSurvivesEncodingAndDecoding() throws {
        let paymentMethods = try decode(
            regular: [paymentMethod(type: "klarna", configuration: fullConfiguration), paymentMethod(type: "ideal")],
            stored: [storedCard(configuration: fullConfiguration), storedBcmcDictionary.merging(["configuration": fullConfiguration]) { $1 }]
        )

        let decoded = try JSONDecoder().decode(PaymentMethods.self, from: JSONEncoder().encode(paymentMethods))

        XCTAssertEqual(decoded.regular.map(\.disclaimer), paymentMethods.regular.map(\.disclaimer))
        XCTAssertEqual(decoded.stored.map(\.disclaimer), paymentMethods.stored.map(\.disclaimer))
        XCTAssertNotNil(decoded.regular[0].disclaimer)
        XCTAssertNotNil(decoded.stored[1].disclaimer)
    }

    func testEncodingIsUnchangedWithoutDisclaimer() throws {
        let paymentMethods = try decode(regular: [paymentMethod(type: "klarna")], stored: [storedCard()])

        let json = try encodeToJSON(paymentMethods)
        let regular = try XCTUnwrap(json["paymentMethods"] as? [[String: Any]])
        let stored = try XCTUnwrap(json["storedPaymentMethods"] as? [[String: Any]])

        XCTAssertNil(regular[0]["configuration"])
        XCTAssertNil(stored[0]["configuration"])
    }

    func testDisclaimerIsMergedWithConfigurationEncodedByThePaymentMethod() throws {
        var cashAppPay = try JSONDecoder().decode(
            CashAppPayPaymentMethod.self,
            from: JSONSerialization.data(withJSONObject: cashAppPay)
        )
        cashAppPay.sharedConfiguration.disclaimer = PaymentMethodDisclaimer(message: message, linkText: linkText, link: link)

        let data = try JSONEncoder().encode(AnyPaymentMethod.cashAppPay(cashAppPay))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(json["type"] as? String, "cashapp")
        XCTAssertEqual(
            json["configuration"] as? [String: String],
            (fullConfiguration as? [String: String])?.merging(["clientId": "client", "scopeId": "scope"]) { $1 }
        )
    }

    func testPaymentMethodConfigurationWinsWithEncodersThatReplaceNestedContainers() throws {
        var cashAppPay = try JSONDecoder().decode(
            CashAppPayPaymentMethod.self,
            from: JSONSerialization.data(withJSONObject: cashAppPay)
        )
        cashAppPay.sharedConfiguration.disclaimer = PaymentMethodDisclaimer(message: message, linkText: linkText, link: link)

        let json = try ReplacingNestedContainerEncoder.encode(AnyPaymentMethod.cashAppPay(cashAppPay))

        XCTAssertEqual(json["type"] as? String, "cashapp")
        XCTAssertEqual(json["configuration"] as? [String: String], ["clientId": "client", "scopeId": "scope"])
    }

    func testDisclaimerIsKeptWithEncodersThatReplaceNestedContainers() throws {
        let paymentMethods = try decode(regular: [paymentMethod(type: "klarna", configuration: fullConfiguration)])

        let json = try ReplacingNestedContainerEncoder.encode(paymentMethods.regular[0].toAnyPaymentMethod)

        XCTAssertEqual(json["type"] as? String, "klarna")
        XCTAssertEqual(json["configuration"] as? [String: String], fullConfiguration as? [String: String])
    }

    func testDisclaimerIsMergedWithCashAppPayConfiguration() throws {
        let paymentMethods = try decode(regular: [cashAppPay], stored: [storedCashAppPay])

        // Cash App Pay is only decoded when its SDK is part of the build.
        try XCTSkipIf(paymentMethods.regular.isEmpty, "Cash App Pay is not available in this build")

        let json = try encodeToJSON(paymentMethods)
        let regular = try XCTUnwrap(json["paymentMethods"] as? [[String: Any]])
        XCTAssertEqual(
            regular[0]["configuration"] as? [String: String],
            (fullConfiguration as? [String: String])?.merging(["clientId": "client", "scopeId": "scope"]) { $1 }
        )

        let decoded = try JSONDecoder().decode(PaymentMethods.self, from: JSONEncoder().encode(paymentMethods))
        XCTAssertEqual((decoded.regular.first as? CashAppPayPaymentMethod)?.clientId, "client")
        XCTAssertEqual(decoded.regular.first?.disclaimer, paymentMethods.regular.first?.disclaimer)
    }

    // MARK: - Helpers

    private var fullConfiguration: [String: Any] {
        [
            "disclaimerMessage": message,
            "disclaimerLinkText": linkText,
            "disclaimerLink": link
        ]
    }

    private var cashAppPay: [String: Any] {
        paymentMethod(type: "cashapp", configuration: fullConfiguration.merging(["clientId": "client", "scopeId": "scope"]) { $1 })
    }

    private var storedCashAppPay: [String: Any] {
        cashAppPay.merging(["id": "1", "cashtag": "$tag", "supportedShopperInteractions": ["Ecommerce"]]) { $1 }
    }

    private func paymentMethod(type: String, configuration: [String: Any]? = nil) -> [String: Any] {
        var dictionary: [String: Any] = ["type": type, "name": "Name of \(type)"]
        dictionary["configuration"] = configuration
        return dictionary
    }

    private func storedCard(configuration: [String: Any]? = nil) -> [String: Any] {
        var dictionary = storedCreditCardDictionary
        dictionary["configuration"] = configuration
        return dictionary
    }

    private func decode(regular: [[String: Any]], stored: [[String: Any]] = []) throws -> PaymentMethods {
        let data = try JSONSerialization.data(
            withJSONObject: ["paymentMethods": regular, "storedPaymentMethods": stored]
        )
        return try JSONDecoder().decode(PaymentMethods.self, from: data)
    }

    private func encodeToJSON(_ paymentMethods: PaymentMethods) throws -> [String: Any] {
        let data = try JSONEncoder().encode(paymentMethods)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

private struct MerchantPaymentMethod: PaymentMethod {
    var type: PaymentMethodType = .other("merchant")
    var name: String = "Merchant"
    var merchantProvidedDisplayInformation: MerchantCustomDisplayInformation?

    private enum CodingKeys: String, CodingKey {
        case type
        case name
    }
}

/// Encodes keyed values like `JSONEncoder` before iOS 13,
/// which replaces a nested container that is requested again for the same key.
private struct ReplacingNestedContainerEncoder: Encoder {

    final class Storage {
        var values: [String: Any] = [:]

        var dictionary: [String: Any] {
            values.mapValues { ($0 as? Storage)?.dictionary ?? $0 }
        }
    }

    struct Container<Key: CodingKey>: KeyedEncodingContainerProtocol {
        let storage: Storage
        let codingPath: [CodingKey] = []

        mutating func encodeNil(forKey key: Key) throws {
            storage.values[key.stringValue] = NSNull()
        }

        mutating func encode(_ value: some Encodable, forKey key: Key) throws {
            let data = try JSONEncoder().encode(value)
            storage.values[key.stringValue] = try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)
        }

        mutating func nestedContainer<NestedKey: CodingKey>(
            keyedBy keyType: NestedKey.Type,
            forKey key: Key
        ) -> KeyedEncodingContainer<NestedKey> {
            let nested = Storage()
            storage.values[key.stringValue] = nested
            return KeyedEncodingContainer(Container<NestedKey>(storage: nested))
        }

        mutating func nestedUnkeyedContainer(forKey key: Key) -> UnkeyedEncodingContainer {
            preconditionFailure("Not supported")
        }

        mutating func superEncoder() -> Encoder {
            preconditionFailure("Not supported")
        }

        mutating func superEncoder(forKey key: Key) -> Encoder {
            preconditionFailure("Not supported")
        }
    }

    let storage = Storage()
    let codingPath: [CodingKey] = []
    let userInfo: [CodingUserInfoKey: Any] = [:]

    static func encode(_ value: some Encodable) throws -> [String: Any] {
        let encoder = ReplacingNestedContainerEncoder()
        try value.encode(to: encoder)
        return encoder.storage.dictionary
    }

    func container<Key: CodingKey>(keyedBy type: Key.Type) -> KeyedEncodingContainer<Key> {
        KeyedEncodingContainer(Container<Key>(storage: storage))
    }

    func unkeyedContainer() -> UnkeyedEncodingContainer {
        preconditionFailure("Not supported")
    }

    func singleValueContainer() -> SingleValueEncodingContainer {
        preconditionFailure("Not supported")
    }
}
