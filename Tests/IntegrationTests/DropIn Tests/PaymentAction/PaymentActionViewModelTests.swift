//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import Adyen
@testable import AdyenActions
@testable import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import Testing
import UIKit

@MainActor
struct PaymentActionViewModelTests {

    // MARK: - Tests

    @Test("The merchant is only informed about the dismissal once the drop in has been dismissed.")
    func cancel_shouldDismissActionAndCallOnDismiss() {
        // Given
        var onDismissCallsCount = 0
        let (sut, routerMock) = makeSUT { onDismissCallsCount += 1 }

        var receivedCompletion: (() -> Void)?
        routerMock.dismissCompletionClosure = { receivedCompletion = $0 }

        // When
        sut.cancel()

        // Then
        #expect(routerMock.dismissCompletionCallsCount == 1)
        #expect(onDismissCallsCount == 0)

        receivedCompletion?()
        #expect(onDismissCallsCount == 1)
    }

    // MARK: - Helpers

    private func makeSUT(
        onDismiss: @escaping () -> Void = {}
    ) -> (
        sut: PaymentActionViewModel,
        routerMock: PaymentActionRoutingMock
    ) {
        let sut = PaymentActionViewModel(theme: CheckoutTheme(), onDismiss: onDismiss)

        let routerMock = PaymentActionRoutingMock()
        sut.router = routerMock

        return (sut, routerMock)
    }
}
