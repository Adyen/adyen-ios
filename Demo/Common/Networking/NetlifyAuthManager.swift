//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Keeps the session cookie in memory, together with the password used to get it.
///
/// Also keeps the running login, so parallel requests wait for one login instead of each logging in.
internal actor NetlifyAuthManager {

    internal static let shared = NetlifyAuthManager(
        authService: NetlifyAuthService(loginURL: rootURL(of: DemoAPIContext().environment.baseURL))
    )

    /// The host the session cookie belongs to.
    internal nonisolated let host: String?

    private let authService: NetlifyAuthService
    private var current: (password: String, cookie: String)?
    private var pendingLogin: (password: String, task: Task<String, Error>)?

    internal init(authService: NetlifyAuthService) {
        self.authService = authService
        self.host = authService.loginURL.host
    }

    /// Returns the session cookie for the password.
    /// Logs in when there is no cookie yet, the password changed, or the server rejected the cached cookie.
    internal func cookie(for password: String, rejecting rejectedCookie: String? = nil) async throws -> String {
        if let current, current.password == password, current.cookie != rejectedCookie {
            return current.cookie
        }
        if let pendingLogin, pendingLogin.password == password {
            return try await pendingLogin.task.value
        }

        let task = Task { [authService] in try await authService.login(password: password) }
        pendingLogin = (password, task)
        defer { if pendingLogin?.task == task { pendingLogin = nil } }

        let cookie = try await task.value
        current = (password, cookie)
        return cookie
    }

    /// Drops the cached cookie.
    internal func clear() {
        current = nil
        pendingLogin = nil
    }

    /// The root of the site, where the Netlify password form is posted.
    internal static func rootURL(of baseURL: URL) -> URL {
        URL(string: "/", relativeTo: baseURL)?.absoluteURL ?? baseURL
    }
}
