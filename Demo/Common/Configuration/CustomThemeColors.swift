//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import AdyenUI
import UIKit

/// A static RGBA color that can be saved with the demo settings.
///
/// `UIColor` isn't `Codable`, and custom theme colors must survive app relaunches,
/// so each picked color is stored as plain RGBA components.
internal struct DemoColor: Codable, Equatable {
    internal var red: Double
    internal var green: Double
    internal var blue: Double
    internal var alpha: Double

    internal init(red: Double, green: Double, blue: Double, alpha: Double) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    /// Resolves dynamic colors with the given trait collection, producing a static color.
    /// Falls back to opaque black (and asserts in debug) if the color has no RGB representation.
    internal init(_ color: UIColor, traitCollection: UITraitCollection) {
        let resolved = color.resolvedColor(with: traitCollection)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            assertionFailure("Color \(resolved) can't be converted to RGB.")
            self.init(red: 0, green: 0, blue: 0, alpha: 1)
            return
        }
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }

    internal var uiColor: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: alpha)
    }
}

/// The colors picked for the Custom theme, one for each `CheckoutColors` color.
///
/// Saved in `ThemeSettings` so the picks persist, and converted to `CheckoutColors` when the theme is applied.
/// Colors are static: the same value is used in light and dark mode.
internal struct CustomThemeColors: Codable, Equatable {
    internal var background: DemoColor
    internal var container: DemoColor
    internal var containerOutline: DemoColor
    internal var primary: DemoColor
    internal var textOnPrimary: DemoColor
    internal var highlight: DemoColor
    internal var destructive: DemoColor
    internal var textOnDestructive: DemoColor
    internal var disabled: DemoColor
    internal var textOnDisabled: DemoColor
    internal var separator: DemoColor
    internal var text: DemoColor
    internal var textSecondary: DemoColor

    internal init(colors: CheckoutColors, traitCollection: UITraitCollection) {
        self.background = DemoColor(colors.background, traitCollection: traitCollection)
        self.container = DemoColor(colors.container, traitCollection: traitCollection)
        self.containerOutline = DemoColor(colors.containerOutline, traitCollection: traitCollection)
        self.primary = DemoColor(colors.primary, traitCollection: traitCollection)
        self.textOnPrimary = DemoColor(colors.textOnPrimary, traitCollection: traitCollection)
        self.highlight = DemoColor(colors.highlight, traitCollection: traitCollection)
        self.destructive = DemoColor(colors.destructive, traitCollection: traitCollection)
        self.textOnDestructive = DemoColor(colors.textOnDestructive, traitCollection: traitCollection)
        self.disabled = DemoColor(colors.disabled, traitCollection: traitCollection)
        self.textOnDisabled = DemoColor(colors.textOnDisabled, traitCollection: traitCollection)
        self.separator = DemoColor(colors.separator, traitCollection: traitCollection)
        self.text = DemoColor(colors.text, traitCollection: traitCollection)
        self.textSecondary = DemoColor(colors.textSecondary, traitCollection: traitCollection)
    }

    internal init(preset: ExampleAppTheme, traitCollection: UITraitCollection) {
        self.init(colors: preset.theme.colors, traitCollection: traitCollection)
    }

    internal var checkoutColors: CheckoutColors {
        CheckoutColors(
            background: background.uiColor,
            container: container.uiColor,
            containerOutline: containerOutline.uiColor,
            primary: primary.uiColor,
            textOnPrimary: textOnPrimary.uiColor,
            highlight: highlight.uiColor,
            destructive: destructive.uiColor,
            textOnDestructive: textOnDestructive.uiColor,
            disabled: disabled.uiColor,
            textOnDisabled: textOnDisabled.uiColor,
            separator: separator.uiColor,
            text: text.uiColor,
            textSecondary: textSecondary.uiColor
        )
    }

    /// The editable colors, so the theme screen can build one color picker per color in a loop.
    ///
    /// Each case provides the row title and the key path used to read and write that color.
    internal enum Token: String, CaseIterable, Identifiable {
        case background = "Background"
        case container = "Container"
        case containerOutline = "Container Outline"
        case primary = "Primary"
        case textOnPrimary = "Text on Primary"
        case highlight = "Highlight"
        case destructive = "Destructive"
        case textOnDestructive = "Text on Destructive"
        case disabled = "Disabled"
        case textOnDisabled = "Text on Disabled"
        case separator = "Separator"
        case text = "Text"
        case textSecondary = "Text Secondary"

        internal var id: String {
            rawValue
        }

        internal var keyPath: WritableKeyPath<CustomThemeColors, DemoColor> {
            switch self {
            case .background: return \.background
            case .container: return \.container
            case .containerOutline: return \.containerOutline
            case .primary: return \.primary
            case .textOnPrimary: return \.textOnPrimary
            case .highlight: return \.highlight
            case .destructive: return \.destructive
            case .textOnDestructive: return \.textOnDestructive
            case .disabled: return \.disabled
            case .textOnDisabled: return \.textOnDisabled
            case .separator: return \.separator
            case .text: return \.text
            case .textSecondary: return \.textSecondary
            }
        }
    }
}
