//
// Copyright (c) 2025 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

#if canImport(AdyenUI)
    import AdyenUI
#endif
import Foundation

/// Builds the configurations passed to `CheckoutConfiguration`.
///
/// List each configuration, such as `CardConfiguration` or `DropInConfiguration`, on its own line.
/// Include configurations conditionally with `if` and `if`/`else`.
/// When the same configuration type appears more than once, the last one is used.
@resultBuilder
public struct CheckoutConfigurationBuilder {
    /// Wraps a single configuration in the builder result.
    public static func buildExpression(_ expression: CheckoutConfigurable) -> [CheckoutConfigurable] {
        [expression]
    }

    /// Combines the configurations of a builder block.
    public static func buildBlock(_ components: [CheckoutConfigurable]...) -> [CheckoutConfigurable] {
        components.flatMap { $0 }
    }

    /// Builds the configurations of an `if` statement without an `else` branch.
    ///
    /// Returns no configurations when the condition is false.
    public static func buildOptional(_ components: [CheckoutConfigurable]?) -> [CheckoutConfigurable] {
        components ?? []
    }

    /// Builds the configurations of the `if` branch of an `if`/`else` statement.
    public static func buildEither(first components: [CheckoutConfigurable]) -> [CheckoutConfigurable] {
        components
    }

    /// Builds the configurations of the `else` branch of an `if`/`else` statement.
    public static func buildEither(second components: [CheckoutConfigurable]) -> [CheckoutConfigurable] {
        components
    }

    /// Combines the collected configurations into the content of a `CheckoutConfiguration`.
    public static func buildFinalResult(_ components: [CheckoutConfigurable]) -> CheckoutConfigurable {
        CompositeCheckoutConfiguration(configurations: components)
    }
}
