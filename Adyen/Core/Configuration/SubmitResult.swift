//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Result returned by `onSubmit` callback in the advanced flow.
package enum SubmitResult {
    
    /// The `/payments` call completed and carries a final `resultCode`.
    case completion(resultCode: String)
    
    /// The `/payments` call returned an action that must be handled by the SDK.
    case action(Action)
    
    /// The SDK should re-prompt the shopper. Loops back into the next `onSubmit`.
    ///
    /// - Parameter errorMessage: Optional shopper-facing message the SDK can surface before
    ///   re-prompting.
    case retry(errorMessage: String? = nil)
    
    /// A partial-payment continuation is required. The SDK will loop back into `onSubmit`
    /// with the updated order and payment methods.
    case partialPayment(PartialPayment)
}

/// Payload carried on `SubmitResult.partialPayment`, describing the partial-payment continuation.
/// TODO: Revisit whether this should be nested in `SubmitResult` when adding Drop-in support.
package struct PartialPayment {
    
    /// The partial-payment order. `remainingAmount` is reachable via `order.remainingAmount`.
    package let order: PartialPaymentOrder
    
    /// Updated payment methods for the continuation flow. Callers must always provide an updated
    /// list when returning a partial-payment continuation.
    package let paymentMethods: PaymentMethodsModel
    
    package init(order: PartialPaymentOrder, paymentMethods: PaymentMethodsModel) {
        self.order = order
        self.paymentMethods = paymentMethods
    }
}
