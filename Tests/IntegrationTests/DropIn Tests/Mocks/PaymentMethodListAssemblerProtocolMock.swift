//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import AdyenDropIn

@MainActor
final class PaymentMethodListAssemblerProtocolMock: PaymentMethodListAssemblerProtocol {

    // MARK: - resolvePaymentMethodListRouter

    var resolvePaymentMethodListRouterCallsCount = 0
    var resolvePaymentMethodListRouterCalled: Bool {
        resolvePaymentMethodListRouterCallsCount > 0
    }

    var resolvePaymentMethodListRouterReturnValue: Router = RouterMock()

    func resolvePaymentMethodListRouter() -> Router {
        resolvePaymentMethodListRouterCallsCount += 1
        return resolvePaymentMethodListRouterReturnValue
    }
}
