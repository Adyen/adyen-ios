//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// The settings to log in to a server protected with Netlify password protection.
///
/// Stored in `UserDefaults` instead of `DemoAppSettings`, so they survive `-config` and older saved settings still decode.
internal struct NetlifyAuthenticationSettings {

    private enum Keys {
        static let isEnabled = "netlify_authentication_enabled"
        static let password = "netlify_password"
    }

    private let userDefaults: UserDefaults

    internal init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    /// Whether to log in and send the session cookie. Off when never set.
    internal var isEnabled: Bool {
        get { userDefaults.bool(forKey: Keys.isEnabled) }
        nonmutating set { userDefaults.set(newValue, forKey: Keys.isEnabled) }
    }

    /// The server password. Setting a blank value removes it.
    internal var password: String? {
        get { userDefaults.string(forKey: Keys.password) }
        nonmutating set {
            if let newValue, !newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                userDefaults.set(newValue, forKey: Keys.password)
            } else {
                userDefaults.removeObject(forKey: Keys.password)
            }
        }
    }

    /// The password to log in with, or `nil` when authentication is off or no password is set.
    internal var activePassword: String? {
        isEnabled ? password : nil
    }
}
