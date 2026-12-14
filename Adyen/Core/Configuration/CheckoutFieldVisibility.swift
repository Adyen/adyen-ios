//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

/// The visibility of an input field in a component.
public enum CheckoutFieldVisibility: String, Codable, CaseIterable, Sendable {

    /// Always show the field.
    case show

    /// Never show the field.
    case hide

    /// Show the field when a specific condition is met.
    case auto
}
