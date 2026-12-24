//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import AdyenNetworking
import Foundation

/// An API client that logs in to a server protected with Netlify password protection
/// and sends the session cookie in the `Cookie` header of every request.
///
/// With authentication off or no password set, requests are passed on unchanged.
internal final class NetlifyAuthenticationClient: APIClientProtocol, AsyncAPIClientProtocol {

    private enum Constants {
        static let cookieHeader = "Cookie"
        static let unauthorizedStatusCode = 401
    }

    private let apiClient: APIClientProtocol & AsyncAPIClientProtocol
    private let settings: NetlifyAuthenticationSettings
    private let session: NetlifyAuthenticationSession

    /// - Parameters:
    ///   - apiContext: The API context of the server.
    ///   - configuration: The session configuration. Cookie handling is turned off on it, so only the manual header is sent.
    ///   - settings: The authentication settings, read on every request.
    ///   - session: Keeps the session cookie across clients.
    internal init(
        apiContext: AnyAPIContext = DemoAPIContext(),
        configuration: URLSessionConfiguration = .ephemeral,
        settings: NetlifyAuthenticationSettings = .init(),
        session: NetlifyAuthenticationSession = .shared
    ) {
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.tlsMinimumSupportedProtocolVersion = .TLSv12
        self.apiClient = APIClient(apiContext: apiContext, configuration: configuration)
        self.settings = settings
        self.session = session
    }

    // MARK: - AsyncAPIClientProtocol

    internal func perform<R: Request>(_ request: R) async throws -> HTTPResponse<R.ResponseType> {
        try await authenticated(request) { try await self.apiClient.perform($0) }
    }

    internal func perform<R: Request>(
        _ request: R
    ) async throws -> HTTPResponse<R.ResponseType> where R.ResponseType == DownloadResponse {
        try await authenticated(request) { try await self.apiClient.perform($0) }
    }

    internal func perform<R: AsyncDownloadRequest>(
        _ request: R
    ) async throws -> HTTPResponse<R.ResponseType> where R.ResponseType == DownloadResponse {
        try await authenticated(request) { try await self.apiClient.perform($0) }
    }

    // MARK: - APIClientProtocol

    /// Keeps the behaviour of `APIClient`: calls back on the main queue, returns the response body for HTTP errors
    /// and the underlying error for parsing errors.
    internal func perform<R: Request>(_ request: R, completionHandler: @escaping (Result<R.ResponseType, Error>) -> Void) {
        complete(completionHandler, mapError: { error in
            switch error {
            case let httpError as HTTPErrorResponse<R.ErrorResponseType>:
                return httpError.responseBody
            case let parsingError as ParsingError:
                return parsingError.underlyingError
            default:
                return error
            }
        }, operation: { try await self.perform(request).responseBody })
    }

    internal func perform<R: Request>(
        _ request: R,
        completionHandler: @escaping (Result<R.ResponseType, Error>) -> Void
    ) where R.ResponseType == DownloadResponse {
        complete(completionHandler, operation: { try await self.perform(request).responseBody })
    }

    // MARK: - Private

    private func authenticated<R: Request, T>(_ request: R, send: (R) async throws -> T) async throws -> T {
        guard let password = settings.activePassword else {
            await session.clear()
            return try await send(request)
        }

        let cookie = try await session.cookie(for: password)
        do {
            return try await send(request.withHeader(Constants.cookieHeader, value: cookie))
        } catch let error as HTTPErrorResponse<EmptyErrorResponse> where error.statusCode == Constants.unauthorizedStatusCode {
            let newCookie = try await session.cookie(for: password, rejecting: cookie)
            return try await send(request.withHeader(Constants.cookieHeader, value: newCookie))
        }
    }

    private func complete<T>(
        _ completionHandler: @escaping (Result<T, Error>) -> Void,
        mapError: @escaping (Error) -> Error = { $0 },
        operation: @escaping () async throws -> T
    ) {
        Task {
            let result: Result<T, Error>
            do {
                result = try .success(await operation())
            } catch {
                result = .failure(mapError(error))
            }
            await MainActor.run { completionHandler(result) }
        }
    }
}

/// Keeps the session cookie in memory, together with the password used to get it.
///
/// Also keeps the running login, so parallel requests wait for one login instead of each logging in.
internal actor NetlifyAuthenticationSession {

    internal static let shared = NetlifyAuthenticationSession(
        loginService: NetlifyLoginService(loginURL: rootURL(of: DemoAPIContext().environment.baseURL))
    )

    private let loginService: NetlifyLoginService
    private var current: (password: String, cookie: String)?
    private var pendingLogin: (password: String, task: Task<String, Error>)?

    internal init(loginService: NetlifyLoginService) {
        self.loginService = loginService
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

        let task = Task { [loginService] in try await loginService.login(password: password) }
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

extension Request {
    fileprivate func withHeader(_ name: String, value: String) -> Self {
        var copy = self
        copy.headers[name] = value
        return copy
    }
}
