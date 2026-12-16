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
        let configuration = fullConfiguration.merging(["intent": "capture", "nested": ["key": 1], "flag": true]) { $1 }
        let paymentMethods = try decode(
            regular: [
                paymentMethod(type: "klarna", configuration: configuration),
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
        let regular: [[String: Any]] = [
            "scheme", "bcmc", "ideal", "sepadirectdebit", "directdebit_GB", "ach", "paypal", "klarna",
            "bizum", "wechatpaySDK", "mbway", "blik", "doku_wallet", "econtext_seven_eleven", "econtext_stores",
            "boletobancario", "affirm", "atome", "upi", "twint", "paybybank_AIS_DD", "payto", "unknown_type",
            "mealVoucher_FR_sodexo", "qiwiwallet"
        ].map { paymentMethod(type: $0, configuration: fullConfiguration) } + [
            paymentMethod(type: "giftcard", configuration: fullConfiguration).merging(["brand": "genericgiftcard"]) { $1 },
            paymentMethod(type: "onlineBanking_CZ", configuration: fullConfiguration)
                .merging(["issuers": [["id": "1", "name": "Issuer"]]]) { $1 },
            paymentMethod(type: "eps", configuration: fullConfiguration)
                .merging(["issuers": [["id": "1", "name": "Issuer"]]]) { $1 },
            paymentMethod(
                type: "applepay",
                configuration: fullConfiguration.merging(["merchantId": "merchant", "merchantName": "name"]) { $1 }
            ).merging(["brands": ["visa"]]) { $1 }
        ]
        let stored: [[String: Any]] = [
            storedCreditCardDictionary,
            storedBcmcDictionary,
            storedPayPalDictionary,
            storedBlik,
            storedACHDictionary,
            storedPayToDictionary,
            paymentMethod(type: "paybybank_AIS_DD").merging(["id": "2", "supportedShopperInteractions": ["Ecommerce"]]) { $1 },
            paymentMethod(type: "unknown_type").merging(["id": "1", "supportedShopperInteractions": ["Ecommerce"]]) { $1 }
        ].map { $0.merging(["configuration": fullConfiguration]) { $1 } }

        let paymentMethods = try decode(regular: regular, stored: stored)

        XCTAssertEqual(paymentMethods.regular.map(\.type.rawValue), regular.compactMap { $0["type"] as? String })
        XCTAssertEqual(
            paymentMethods.stored.map { String(describing: Swift.type(of: $0)) },
            [
                "StoredCardPaymentMethod",
                "StoredBCMCPaymentMethod",
                "StoredPayPalPaymentMethod",
                "StoredBLIKPaymentMethod",
                "StoredACHDirectDebitPaymentMethod",
                "StoredPayToPaymentMethod",
                "StoredPayByBankUSPaymentMethod",
                "StoredInstantPaymentMethod"
            ]
        )
        (paymentMethods.regular + paymentMethods.stored).forEach {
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

    func testNoDisclaimerWithoutUsableMessage() throws {
        let paymentMethods = try decode(
            regular: [
                paymentMethod(type: "klarna"),
                paymentMethod(type: "klarna", configuration: [:]),
                paymentMethod(type: "klarna", configuration: ["merchantId": "merchant"]),
                paymentMethod(type: "klarna", configuration: ["disclaimerLinkText": linkText, "disclaimerLink": link]),
                paymentMethod(type: "klarna", configuration: ["disclaimerMessage": ""]),
                paymentMethod(type: "klarna", configuration: ["disclaimerMessage": "  \n "]),
                paymentMethod(type: "klarna", configuration: ["disclaimerMessage": 42]),
                paymentMethod(type: "klarna", configuration: ["disclaimerMessage": "%{linkText}"])
            ]
        )

        XCTAssertEqual(paymentMethods.regular.count, 8)
        paymentMethods.regular.forEach { XCTAssertNil($0.disclaimer) }
        XCTAssertNil(MerchantPaymentMethod().disclaimer)
    }

    // MARK: - Display

    func testDisplayTextAndLink() throws {
        let blankLinkText = "Achtung! Kreditaufnahme kostet Geld. Es gelten die ."
        let cases: [DisplayCase] = [
            .init(message, linkText, link, displays: expectedDisplayText, isLinked: true),
            .init(message, linkText, "HTTP://adyen.com", displays: expectedDisplayText, isLinked: true),
            .init(message, linkText, "https://adyen.com/a?b=c", displays: expectedDisplayText, isLinked: true),
            .init("👍🏽 Für %{linkText} hier", "Bedingungen 📄", link, displays: "👍🏽 Für Bedingungen 📄 hier", isLinked: true),
            .init("Plain message.", nil, nil, displays: "Plain message.", isLinked: false),
            .init("Plain message.", linkText, link, displays: "Plain message.", isLinked: false),
            .init(message, linkText, nil, displays: expectedDisplayText, isLinked: false),
            .init(message, " ", link, displays: blankLinkText, isLinked: false),
            .init(message, linkText, "tel:+31201234567", displays: expectedDisplayText, isLinked: false),
            .init(message, linkText, "myapp://terms", displays: expectedDisplayText, isLinked: false),
            .init(message, linkText, "javascript:alert(1)", displays: expectedDisplayText, isLinked: false),
            .init(message, linkText, "file:///etc/hosts", displays: expectedDisplayText, isLinked: false),
            .init(message, linkText, "https://", displays: expectedDisplayText, isLinked: false)
        ]

        for testCase in cases {
            let info = "\(testCase)"
            let disclaimer = try XCTUnwrap(
                PaymentMethodDisclaimer(message: testCase.message, linkText: testCase.linkText, link: testCase.link),
                info
            )

            // The returned values are kept as they are, even when they are not displayed.
            XCTAssertEqual(disclaimer.message, testCase.message, info)
            XCTAssertEqual(disclaimer.linkText, testCase.linkText, info)
            XCTAssertEqual(disclaimer.link?.absoluteString, testCase.link, info)
            XCTAssertEqual(disclaimer.displayText, testCase.displayText, info)

            if testCase.isLinked {
                let displayLink = try XCTUnwrap(disclaimer.displayLink, info)
                XCTAssertEqual(displayLink.url, disclaimer.link, info)
                XCTAssertEqual((disclaimer.displayText as NSString).substring(with: displayLink.range), testCase.linkText, info)
            } else {
                XCTAssertNil(disclaimer.displayLink, info)
            }
        }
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

    func testDisclaimerIsEncodedAsReturnedAndSurvivesDecoding() throws {
        let unsupportedLinkConfiguration = ["disclaimerMessage": "Plain message.", "disclaimerLink": "myapp://terms"]
        let paymentMethods = try decode(
            regular: [
                paymentMethod(type: "klarna", configuration: fullConfiguration),
                paymentMethod(type: "klarna", configuration: unsupportedLinkConfiguration),
                paymentMethod(type: "ideal")
            ],
            stored: [
                storedCard(configuration: fullConfiguration),
                storedBcmcDictionary.merging(["configuration": fullConfiguration]) { $1 },
                storedCard()
            ]
        )

        let json = try encodeToJSON(paymentMethods)
        let regular = try XCTUnwrap(json["paymentMethods"] as? [[String: Any]])
        let stored = try XCTUnwrap(json["storedPaymentMethods"] as? [[String: Any]])

        XCTAssertEqual(regular[0]["configuration"] as? [String: String], fullConfiguration as? [String: String])
        XCTAssertEqual(regular[1]["configuration"] as? [String: String], unsupportedLinkConfiguration)
        XCTAssertNil(regular[2]["configuration"])
        XCTAssertEqual(stored[0]["configuration"] as? [String: String], fullConfiguration as? [String: String])
        XCTAssertEqual(stored[1]["configuration"] as? [String: String], fullConfiguration as? [String: String])
        XCTAssertNil(stored[2]["configuration"])

        let decoded = try JSONDecoder().decode(PaymentMethods.self, from: JSONEncoder().encode(paymentMethods))
        XCTAssertEqual(decoded.regular.map(\.disclaimer), paymentMethods.regular.map(\.disclaimer))
        XCTAssertEqual(decoded.stored.map(\.disclaimer), paymentMethods.stored.map(\.disclaimer))
    }

    func testDisclaimerIsMergedWithConfigurationEncodedByThePaymentMethod() throws {
        let data = try JSONEncoder().encode(AnyPaymentMethod.cashAppPay(cashAppPayWithDisclaimer()))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])

        XCTAssertEqual(json["type"] as? String, "cashapp")
        XCTAssertEqual(
            json["configuration"] as? [String: String],
            (fullConfiguration as? [String: String])?.merging(["clientId": "client", "scopeId": "scope"]) { $1 }
        )
    }

    func testPaymentMethodConfigurationWinsWithEncodersThatReplaceNestedContainers() throws {
        let json = try ReplacingNestedContainerEncoder.encode(AnyPaymentMethod.cashAppPay(cashAppPayWithDisclaimer()))

        XCTAssertEqual(json["type"] as? String, "cashapp")
        XCTAssertEqual(json["configuration"] as? [String: String], ["clientId": "client", "scopeId": "scope"])
    }

    func testDisclaimerIsKeptWithEncodersThatReplaceNestedContainers() throws {
        let paymentMethods = try decode(regular: [paymentMethod(type: "klarna", configuration: fullConfiguration)])

        let json = try ReplacingNestedContainerEncoder.encode(paymentMethods.regular[0].toAnyPaymentMethod)

        XCTAssertEqual(json["type"] as? String, "klarna")
        XCTAssertEqual(json["configuration"] as? [String: String], fullConfiguration as? [String: String])
    }

    // MARK: - Helpers

    private struct DisplayCase: CustomStringConvertible {
        let message: String
        let linkText: String?
        let link: String?
        let displayText: String
        let isLinked: Bool

        init(_ message: String, _ linkText: String?, _ link: String?, displays displayText: String, isLinked: Bool) {
            self.message = message
            self.linkText = linkText
            self.link = link
            self.displayText = displayText
            self.isLinked = isLinked
        }

        var description: String {
            "message: \(message), linkText: \(linkText ?? "nil"), link: \(link ?? "nil")"
        }
    }

    private func cashAppPayWithDisclaimer() throws -> CashAppPayPaymentMethod {
        var paymentMethod = try JSONDecoder().decode(
            CashAppPayPaymentMethod.self,
            from: JSONSerialization.data(withJSONObject: cashAppPay)
        )
        paymentMethod.sharedConfiguration.disclaimer = PaymentMethodDisclaimer(message: message, linkText: linkText, link: link)
        return paymentMethod
    }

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
