//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenDropIn
import UIKit

@MainActor
final class PaymentActionAssemblerProtocolMock: PaymentActionAssemblerProtocol {

    // MARK: - resolvePaymentActionRouter

    var resolvePaymentActionRouterCallsCount = 0
    var resolvePaymentActionRouterCalled: Bool {
        resolvePaymentActionRouterCallsCount > 0
    }

    var resolvePaymentActionRouterReceivedArguments: (
        actionViewController: UIViewController,
        listener: PaymentActionRouterListener,
        onDismiss: () -> Void
    )?
    var resolvePaymentActionRouterReturnValue: Router = RouterMock()
    var onResolvePaymentActionRouter: ((UIViewController, PaymentActionRouterListener, @escaping () -> Void) -> Router)?

    func resolvePaymentActionRouter(
        for actionViewController: UIViewController,
        listener: PaymentActionRouterListener,
        onDismiss: @escaping () -> Void
    ) -> Router {
        resolvePaymentActionRouterCallsCount += 1
        resolvePaymentActionRouterReceivedArguments = (actionViewController: actionViewController, listener: listener, onDismiss: onDismiss)
        return onResolvePaymentActionRouter?(actionViewController, listener, onDismiss) ?? resolvePaymentActionRouterReturnValue
    }
}
