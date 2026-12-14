//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenDropIn

@MainActor
final class PreselectedPaymentMethodAssemblerProtocolMock: PreselectedPaymentMethodAssemblerProtocol {

    // MARK: - resolvePreselectedPaymentMethodRouter

    var resolvePreselectedPaymentMethodRouterCallsCount = 0
    var resolvePreselectedPaymentMethodRouterCalled: Bool {
        resolvePreselectedPaymentMethodRouterCallsCount > 0
    }

    var resolvePreselectedPaymentMethodRouterReceivedArguments: (component: PaymentComponent, title: String)?
    var resolvePreselectedPaymentMethodRouterReturnValue: Router = RouterMock()

    func resolvePreselectedPaymentMethodRouter(component: PaymentComponent, title: String) -> Router {
        resolvePreselectedPaymentMethodRouterCallsCount += 1
        resolvePreselectedPaymentMethodRouterReceivedArguments = (component: component, title: title)
        return resolvePreselectedPaymentMethodRouterReturnValue
    }
}
