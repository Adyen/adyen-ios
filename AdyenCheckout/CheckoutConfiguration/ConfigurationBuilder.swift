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
/// When the same configuration type appears more than once, the last one is used.
@resultBuilder
public struct CheckoutConfigurationBuilder {
    /// Collects the configurations of a builder block.
    public static func buildBlock(_ components: CheckoutConfigurable...) -> [CheckoutConfigurable] {
        components
    }
    
    /// Builds the result of an optional branch.
    public static func buildOptional(_ component: CheckoutConfigurable?) -> CheckoutConfigurable? {
        component
    }
    
    /// Builds the result of the first branch of a conditional statement.
    public static func buildEither(first component: CheckoutConfigurable) -> CheckoutConfigurable {
        component
    }
    
    /// Builds the result of the second branch of a conditional statement.
    public static func buildEither(second component: CheckoutConfigurable) -> CheckoutConfigurable {
        component
    }
    
    /// Combines the collected configurations into the content of a `CheckoutConfiguration`.
    public static func buildFinalResult(_ components: [CheckoutConfigurable]) -> CheckoutConfigurable {
        CompositeCheckoutConfiguration(configurations: components)
    }
}
