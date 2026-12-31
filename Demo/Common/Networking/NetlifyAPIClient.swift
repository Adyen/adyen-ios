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
internal final class NetlifyAPIClient: APIClientProtocol, AsyncAPIClientProtocol {

    private enum Constants {
        static let cookieHeader = "Cookie"
        static let unauthorizedStatusCode = 401
    }

    private let apiClient: APIClientProtocol & AsyncAPIClientProtocol
    private let authManager: NetlifyAuthManager
    private let settings: () async -> NetlifySettings?
    private let matchesLoginHost: Bool

    /// - Parameters:
    ///   - apiContext: The API context of the server.
    ///   - configuration: The session configuration. Cookie handling is turned off on it, so only the manual header is sent.
    ///   - authManager: Keeps the session cookie across clients. The cookie is only sent when its login host is the server host.
    ///   - settings: Returns the authentication settings. Read on every request.
    internal init(
        apiContext: AnyAPIContext = DemoAPIContext(),
        configuration: URLSessionConfiguration = .ephemeral,
        authManager: NetlifyAuthManager = .shared,
        settings: @escaping () async -> NetlifySettings? = { await MainActor.run { ConfigurationConstants.current.netlifySettings } }
    ) {
        configuration.httpShouldSetCookies = false
        self.apiClient = APIClient(apiContext: apiContext, configuration: configuration)
        self.authManager = authManager
        self.settings = settings
        self.matchesLoginHost = authManager.host != nil && apiContext.environment.baseURL.host == authManager.host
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
        guard matchesLoginHost else { return try await send(request) }
        guard let password = await settings()?.activePassword else {
            await authManager.clear()
            return try await send(request)
        }

        let cookie = try await authManager.cookie(for: password)
        do {
            return try await send(request.withHeader(Constants.cookieHeader, value: cookie))
        } catch let error as HTTPErrorResponse<EmptyErrorResponse> where error.statusCode == Constants.unauthorizedStatusCode {
            let newCookie = try await authManager.cookie(for: password, rejecting: cookie)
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

extension Request {
    fileprivate func withHeader(_ name: String, value: String) -> Self {
        var copy = self
        copy.headers[name] = value
        return copy
    }
}
