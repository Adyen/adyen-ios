//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import Foundation

/// Logs in to a server protected with Netlify password protection and returns the session cookie.
///
/// Relies on the Netlify password page, which is not a documented API.
internal final class NetlifyAuthService {

    internal struct LoginError: LocalizedError {
        internal let statusCode: Int?

        internal var errorDescription: String? {
            "Server login failed with HTTP \(statusCode.map(String.init) ?? "-"). Check the server password in the settings."
        }
    }

    private enum Constants {
        static let formName = "form 1"
        static let unreservedCharacters = CharacterSet(charactersIn: "a"..."z")
            .union(CharacterSet(charactersIn: "A"..."Z"))
            .union(CharacterSet(charactersIn: "0"..."9"))
            .union(CharacterSet(charactersIn: "-._~"))
    }

    internal let loginURL: URL
    private let urlSession: URLSession

    /// - Parameters:
    ///   - loginURL: The root URL of the protected site.
    ///   - configuration: The session configuration. Cookie handling is turned off on it.
    internal init(loginURL: URL, configuration: URLSessionConfiguration = .ephemeral) {
        self.loginURL = loginURL
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        self.urlSession = URLSession(configuration: configuration, delegate: RedirectBlocker(), delegateQueue: nil)
    }

    /// Posts the password to the Netlify password form.
    /// - Returns: The `name=value` part of the session cookie.
    internal func login(password: String) async throws -> String {
        var request = URLRequest(url: loginURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("form-name=\(Self.encode(Constants.formName))&password=\(Self.encode(password))".utf8)

        let (_, response) = try await urlSession.data(for: request)
        let httpResponse = response as? HTTPURLResponse
        guard httpResponse?.statusCode == 302,
              let cookie = httpResponse?.value(forHTTPHeaderField: "Set-Cookie")?
              .components(separatedBy: ";").first?
              .trimmingCharacters(in: .whitespaces),
              !cookie.isEmpty
        else { throw LoginError(statusCode: httpResponse?.statusCode) }

        return cookie
    }

    private static func encode(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: Constants.unreservedCharacters) ?? value
    }
}

/// Stops the session from following the redirect, so the `Set-Cookie` header of the 302 can be read.
private final class RedirectBlocker: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        nil
    }
}
