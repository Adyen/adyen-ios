//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenCard
@testable import AdyenEncryption
@testable import AdyenSession
import XCTest

final class SessionRequestEncodingTests: XCTestCase {

    // MARK: - PaymentDetailsRequest

    func test_paymentDetailsRequest_withRedirectDetails_shouldEncodeExactBody() throws {
        // Given
        let returnURL = try XCTUnwrap(URL(string: "app://return?redirectResult=result%3D%3D"))
        let request = try PaymentDetailsRequest(
            sessionId: "session_id",
            sessionData: "session_data",
            paymentData: "payment_data",
            details: RedirectDetails(returnURL: returnURL)
        )

        // When
        let json = try encodedDictionary(request)

        // Then
        let expected: NSDictionary = [
            "details": ["redirectResult": "result=="],
            "paymentData": "payment_data",
            "sessionData": "session_data"
        ]
        XCTAssertEqual(json, expected)
    }

    func test_paymentDetailsRequest_withAwaitActionDetailsAndNoPaymentData_shouldEncodeExactBody() throws {
        // Given
        let request = PaymentDetailsRequest(
            sessionId: "session_id",
            sessionData: "session_data",
            paymentData: nil,
            details: AwaitActionDetails(payload: "await_payload")
        )

        // When
        let json = try encodedDictionary(request)

        // Then
        let expected: NSDictionary = [
            "details": ["payload": "await_payload"],
            "sessionData": "session_data"
        ]
        XCTAssertEqual(json, expected)
    }

    func test_paymentDetailsRequest_withThreeDSResult_shouldUseCustomEncoding() throws {
        // Given
        let request = PaymentDetailsRequest(
            sessionId: "session_id",
            sessionData: "session_data",
            paymentData: nil,
            details: ThreeDSResult(payload: "three_ds_payload")
        )

        // When
        let json = try encodedDictionary(request)

        // Then
        let expected: NSDictionary = [
            "details": ["threeDSResult": "three_ds_payload"],
            "sessionData": "session_data"
        ]
        XCTAssertEqual(json, expected)
    }

    // MARK: - PaymentsRequest

    func test_paymentsRequest_shouldEncodePaymentMethodLikeConcreteDetails() throws {
        // Given
        let cardDetails = makeCardDetails()
        let request = PaymentsRequest(
            sessionId: "session_id",
            sessionData: "session_data",
            data: PaymentComponentData(paymentMethodDetails: cardDetails, order: nil)
        )

        // When
        let json = try encodedDictionary(request)

        // Then
        XCTAssertEqual(json["paymentMethod"] as? NSDictionary, try encodedDictionary(cardDetails))
        XCTAssertEqual((json["paymentMethod"] as? NSDictionary)?["encryptedCardNumber"] as? String, "encrypted_number")
        XCTAssertEqual(json["sessionData"] as? String, "session_data")
    }

    // MARK: - BalanceCheckRequest

    func test_balanceCheckRequest_shouldEncodePaymentMethodLikeConcreteDetails() throws {
        // Given
        let cardDetails = makeCardDetails()
        let request = BalanceCheckRequest(
            sessionId: "session_id",
            sessionData: "session_data",
            data: PaymentComponentData(paymentMethodDetails: cardDetails, order: nil)
        )

        // When
        let json = try encodedDictionary(request)

        // Then
        let expected: NSDictionary = try [
            "paymentMethod": encodedDictionary(cardDetails),
            "sessionData": "session_data"
        ]
        XCTAssertEqual(json, expected)
        XCTAssertEqual((json["paymentMethod"] as? NSDictionary)?["encryptedCardNumber"] as? String, "encrypted_number")
    }

    // MARK: - Helpers

    private func encodedDictionary(_ value: some Encodable) throws -> NSDictionary {
        let data = try JSONEncoder().encode(value)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? NSDictionary)
    }

    private func makeCardDetails() -> CardDetails {
        let paymentMethod = CardPaymentMethodMock(
            fundingSource: .credit,
            type: PaymentMethodType(rawValue: "scheme"),
            name: "Card",
            brands: [.visa, .masterCard]
        )
        let encryptedCard = CheckoutEncryptedCard(
            number: "encrypted_number",
            securityCode: "encrypted_code",
            expiryMonth: "encrypted_month",
            expiryYear: "encrypted_year"
        )
        return CardDetails(paymentMethod: paymentMethod, encryptedCard: encryptedCard, holderName: "J. Smith")
    }
}
