//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import Testing
import UIKit

@MainActor
struct PaymentMethodListHeaderViewTests {

    @Test("The subtitle uses the body font with the secondary text color of the theme.")
    func init_shouldStyleTheSubtitleWithTheTheme() throws {
        // Given
        let theme = CheckoutTheme(colors: CheckoutColors(textSecondary: .magenta))
        let viewModel = PaymentMethodListHeaderViewModel(
            title: "€10.00",
            subtitle: "Choose a payment method",
            applePayView: nil,
            theme: theme
        )

        // When
        let sut = PaymentMethodListHeaderView(viewModel: viewModel)

        // Then
        let subtitleLabel = try #require(sut.firstLabel(withText: viewModel.subtitle))
        #expect(subtitleLabel.textColor == theme.colors.textSecondary)
        #expect(subtitleLabel.font == theme.elements.labels.body.font)
    }

    @Test("The title is a heading for assistive technologies, as the navigation bar has no title until the header scrolls away.")
    func init_shouldMarkTheTitleAsHeader() throws {
        // Given
        let viewModel = PaymentMethodListHeaderViewModel(
            title: "€10.00",
            subtitle: "Choose a payment method",
            applePayView: nil,
            theme: CheckoutTheme()
        )

        // When
        let sut = PaymentMethodListHeaderView(viewModel: viewModel)

        // Then
        let titleLabel = try #require(sut.firstLabel(withText: viewModel.title))
        #expect(titleLabel.accessibilityTraits.contains(.header))
    }
}
