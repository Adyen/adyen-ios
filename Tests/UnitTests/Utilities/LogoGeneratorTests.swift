//
// Copyright (c) 2021 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
import XCTest

class LogoURLProviderTests: XCTestCase {

    let scale = Int(UIScreen.main.scale)

    func testCardLogo() throws {
        let paymentMethod = try AdyenCoder.decode(creditCardDictionary) as CardPaymentMethodModel
        let logo = LogoURLProvider.logoURL(
            withName: paymentMethod.displayInformation(using: nil).logoName,
            environment: Dummy.apiContext.environment
        )
        XCTAssertEqual(logo.absoluteString, "https://checkoutshopper-test.adyen.com/checkoutshopper/images/logos/small/card@\(scale)x.png")
    }

    func testSize() throws {
        let paymentMethod = try AdyenCoder.decode(creditCardDictionary) as CardPaymentMethodModel
        let logo = LogoURLProvider.logoURL(
            withName: paymentMethod.displayInformation(using: nil).logoName,
            environment: Dummy.apiContext.environment,
            size: .large
        )
        XCTAssertEqual(logo.absoluteString, "https://checkoutshopper-test.adyen.com/checkoutshopper/images/logos/large/card@\(scale)x.png")

        let logo2 = LogoURLProvider.logoURL(
            withName: paymentMethod.displayInformation(using: nil).logoName,
            environment: Dummy.apiContext.environment,
            size: .medium
        )
        XCTAssertEqual(logo2.absoluteString, "https://checkoutshopper-test.adyen.com/checkoutshopper/images/logos/medium/card@\(scale)x.png")

        let logo3 = LogoURLProvider.logoURL(
            withName: paymentMethod.displayInformation(using: nil).logoName,
            environment: Dummy.apiContext.environment,
            size: .small
        )
        XCTAssertEqual(logo3.absoluteString, "https://checkoutshopper-test.adyen.com/checkoutshopper/images/logos/small/card@\(scale)x.png")
    }

    func testGiftCardLogo() throws {
        let paymentMethod = try AdyenCoder.decode(giftCard) as GiftCardPaymentMethodModel
        let logo = LogoURLProvider.logoURL(
            withName: paymentMethod.displayInformation(using: nil).logoName,
            environment: Dummy.apiContext.environment
        )
        XCTAssertEqual(logo.absoluteString, "https://checkoutshopper-test.adyen.com/checkoutshopper/images/logos/small/genericgiftcard@\(scale)x.png")
    }

}
