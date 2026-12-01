//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

@_spi(AdyenInternal)
@MainActor
/// Reference to the Android counterpart: https://github.com/Adyen/adyen-android/blob/main/core/src/main/java/com/adyen/checkout/core/common/internal/helper/CheckoutPlatformParams.kt
public final class CheckoutPlatformParams {

    // MARK: - Types

    public enum Platform: String, Sendable {
        case ios
        case reactNative = "react-native"
        case flutter
    }

    // MARK: - Global shared instance

    public static let shared = CheckoutPlatformParams()

    // MARK: - Properties

    public private(set) var version: String = adyenSdkVersion
    public private(set) var platform: Platform = .ios
    public let channel: String = "ios"

    // MARK: - Initializers

    private init() {}

    /// Internal initializer for testing purposes.
    internal init(version: String, platform: Platform) {
        self.version = version
        self.platform = platform
    }

    // MARK: - Mutation (restricted)

    @_spi(AdyenInternal)
    public func overrideForCrossPlatform(
        platform: Platform,
        version: String
    ) {
        self.version = version
        self.platform = platform
    }
}

@_spi(AdyenInternal)
@MainActor
public let checkoutPlatformParams = CheckoutPlatformParams.shared
