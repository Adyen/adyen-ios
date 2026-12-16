//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Adyen
import UIKit

/// The visual theme of the checkout UI.
///
/// Set the theme on `CheckoutConfiguration` with `theme(_:)`. Payment components, Drop-in and action handling
/// created from that configuration use the same theme.
public struct CheckoutTheme {

    /// The colors of the checkout UI.
    public private(set) var colors: CheckoutColors
    package private(set) var attributes: AdyenAttributes
    package private(set) var elements: AdyenElements

    /// The default theme.
    public static let `default` = CheckoutTheme()

    /// Creates a theme.
    ///
    /// - Parameter colors: The colors of the checkout UI. Defaults to ``CheckoutColors/default``.
    public init(colors: CheckoutColors = .default) {
        self.colors = colors
        self.attributes = .default
        self.elements = AdyenElements(colors: colors)
    }

    /// Sets the colors of the checkout UI.
    ///
    /// - Parameter colors: The colors to apply.
    /// - Returns: A copy of the theme with the new colors.
    public func colors(_ colors: CheckoutColors) -> CheckoutTheme {
        CheckoutTheme(
            colors: colors,
            elements: AdyenElements(colors: colors),
            attributes: attributes
        )
    }

    /// Returns a new theme with the specified corner radius.
    /// - Parameter cornerRadius: The corner radius to apply to UI elements.
    /// - Returns: A new `CheckoutTheme` instance.
    package func cornerRadius(_ cornerRadius: CGFloat) -> CheckoutTheme {
        CheckoutTheme(
            colors: colors,
            elements: elements,
            attributes: AdyenAttributes(cornerRadius: cornerRadius)
        )
    }
}

// MARK: - Package/Internal Methods

extension CheckoutTheme {

    /// Internal initializer that accepts elements (for SDK use).
    internal init(
        colors: CheckoutColors = .default,
        elements: AdyenElements = .default,
        attributes: AdyenAttributes = .default
    ) {
        self.colors = colors
        self.attributes = attributes
        self.elements = elements
    }

    /// Returns a new theme with the specified attributes.
    /// - Parameter attributes: The UI attributes to apply.
    /// - Returns: A new `CheckoutTheme` instance.
    internal func attributes(_ attributes: AdyenAttributes) -> CheckoutTheme {
        CheckoutTheme(
            colors: colors,
            elements: elements,
            attributes: attributes
        )
    }
}
