//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import AdyenNetworking
@testable import AdyenUIHost
import XCTest

final class NetlifyAPIClientTests: XCTestCase {

    private var settings = NetlifySettings()
    private var sut: NetlifyAPIClient!

    override func setUp() {
        super.setUp()
        settings = NetlifySettings()
        NetlifyStubURLProtocol.reset()
        sut = makeClient()
    }

    override func tearDown() {
        NetlifyStubURLProtocol.reset()
        sut = nil
        super.tearDown()
    }

    // MARK: - Requests

    func test_perform_whenNeverEnabled_shouldNotLogInOrSendCookie() async throws {
        _ = try await sut.perform(TestRequest())

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 0)
        XCTAssertNil(NetlifyStubURLProtocol.apiRequests.first?.value(forHTTPHeaderField: "Cookie"))
    }

    func test_perform_whenServerHostIsNotLoginHost_shouldNotLogInOrSendCookie() async throws {
        enable(password: "secret")
        sut = makeClient(baseURL: URL(string: "https://other.example.com/api")!)

        _ = try await sut.perform(TestRequest())

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 0)
        XCTAssertEqual(NetlifyStubURLProtocol.apiRequests.count, 1)
        XCTAssertNil(NetlifyStubURLProtocol.apiRequests.first?.value(forHTTPHeaderField: "Cookie"))
    }

    func test_perform_whenDisabled_shouldNotLogInOrSendCookie() async throws {
        settings.password = "secret"

        _ = try await sut.perform(TestRequest())

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 0)
        XCTAssertNil(NetlifyStubURLProtocol.apiRequests.first?.value(forHTTPHeaderField: "Cookie"))
    }

    func test_perform_whenEnabledWithoutPassword_shouldNotLogInOrSendCookie() async throws {
        settings.isEnabled = true

        _ = try await sut.perform(TestRequest())

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 0)
        XCTAssertNil(NetlifyStubURLProtocol.apiRequests.first?.value(forHTTPHeaderField: "Cookie"))
    }

    func test_perform_whenEnabled_shouldLogInOnceAndReuseCookie() async throws {
        enable(password: "secret")

        _ = try await sut.perform(TestRequest())
        _ = try await sut.perform(TestRequest())

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 1)
        XCTAssertEqual(NetlifyStubURLProtocol.sentCookies, ["nf_jwt=token1", "nf_jwt=token1"])
    }

    func test_perform_whenCalledInParallel_shouldLogInOnce() async throws {
        enable(password: "secret")

        async let first = sut.perform(TestRequest())
        async let second = sut.perform(TestRequest())
        async let third = sut.perform(TestRequest())
        _ = try await (first, second, third)

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 1)
        XCTAssertEqual(NetlifyStubURLProtocol.sentCookies, Array(repeating: "nf_jwt=token1", count: 3))
    }

    func test_perform_whenUnauthorized_shouldLogInAgainAndRetryOnce() async throws {
        enable(password: "secret")
        NetlifyStubURLProtocol.apiStatusCodes = [401, 200]

        _ = try await sut.perform(TestRequest())

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 2)
        XCTAssertEqual(NetlifyStubURLProtocol.sentCookies, ["nf_jwt=token1", "nf_jwt=token2"])
    }

    func test_perform_whenUnauthorizedTwice_shouldThrowUnauthorized() async {
        enable(password: "secret")
        NetlifyStubURLProtocol.apiStatusCodes = [401, 401, 401]

        do {
            _ = try await sut.perform(TestRequest())
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual((error as? HTTPErrorResponse<EmptyErrorResponse>)?.statusCode, 401)
        }
        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 2)
        XCTAssertEqual(NetlifyStubURLProtocol.apiRequests.count, 2)
    }

    func test_perform_whenPasswordIsWrong_shouldThrowLoginError() async {
        enable(password: "wrong")
        NetlifyStubURLProtocol.loginStatusCode = 200

        do {
            _ = try await sut.perform(TestRequest())
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual((error as? NetlifyAuthService.LoginError)?.statusCode, 200)
        }
        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 1)
        XCTAssertTrue(NetlifyStubURLProtocol.apiRequests.isEmpty)
    }

    func test_perform_whenPasswordChanges_shouldLogInAgain() async throws {
        enable(password: "secret")
        _ = try await sut.perform(TestRequest())

        settings.password = "new secret"
        _ = try await sut.perform(TestRequest())

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 2)
        XCTAssertEqual(NetlifyStubURLProtocol.sentCookies, ["nf_jwt=token1", "nf_jwt=token2"])
    }

    func test_perform_whenDisabledAfterLogin_shouldDropCookie() async throws {
        enable(password: "secret")
        _ = try await sut.perform(TestRequest())

        settings.isEnabled = false
        _ = try await sut.perform(TestRequest())
        settings.isEnabled = true
        _ = try await sut.perform(TestRequest())

        XCTAssertEqual(NetlifyStubURLProtocol.loginCount, 2)
        XCTAssertEqual(NetlifyStubURLProtocol.sentCookies, ["nf_jwt=token1", nil, "nf_jwt=token2"])
    }

    func test_performWithCompletionHandler_whenPasswordIsWrong_shouldCallBackOnMainQueueWithLoginError() {
        enable(password: "wrong")
        NetlifyStubURLProtocol.loginStatusCode = 200
        let expectation = expectation(description: "Completion handler called")

        sut.perform(TestRequest()) { result in
            XCTAssertTrue(Thread.isMainThread)
            guard case let .failure(error) = result else { return XCTFail("Expected a failure") }
            XCTAssertTrue(error is NetlifyAuthService.LoginError)
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 5)
    }

    // MARK: - Login

    func test_login_shouldPostPercentEncodedFormToSiteRoot() async throws {
        let authService = NetlifyAuthService(loginURL: Self.rootURL, configuration: Self.stubConfiguration())

        let cookie = try await authService.login(password: "a+b&c d=é")

        let request = try XCTUnwrap(NetlifyStubURLProtocol.loginRequests.first)
        XCTAssertEqual(cookie, "nf_jwt=token1")
        XCTAssertEqual(request.url, URL(string: "https://example.com/"))
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/x-www-form-urlencoded")
        XCTAssertEqual(
            NetlifyStubURLProtocol.body(of: request),
            "form-name=form%201&password=a%2Bb%26c%20d%3D%C3%A9"
        )
    }

    func test_rootURL_shouldDropPath() {
        let baseURL = URL(string: "https://example.com/api/checkout/v71")!

        XCTAssertEqual(NetlifyAuthManager.rootURL(of: baseURL), URL(string: "https://example.com/"))
    }

    // MARK: - Helpers

    private static let rootURL = URL(string: "https://example.com/")!

    private static func stubConfiguration() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [NetlifyStubURLProtocol.self]
        return configuration
    }

    private func makeClient(baseURL: URL = URL(string: "https://example.com/api")!) -> NetlifyAPIClient {
        let authService = NetlifyAuthService(loginURL: Self.rootURL, configuration: Self.stubConfiguration())
        return NetlifyAPIClient(
            apiContext: TestAPIContext(baseURL: baseURL),
            configuration: Self.stubConfiguration(),
            authManager: NetlifyAuthManager(authService: authService),
            settings: { [unowned self] in self.settings }
        )
    }

    private func enable(password: String) {
        settings.isEnabled = true
        settings.password = password
    }
}

// MARK: - Test doubles

private struct TestEnvironment: AnyAPIEnvironment {
    let baseURL: URL
}

private struct TestAPIContext: AnyAPIContext {
    let environment: AnyAPIEnvironment
    let headers: [String: String] = [:]
    let queryParameters: [URLQueryItem] = []

    init(baseURL: URL) {
        environment = TestEnvironment(baseURL: baseURL)
    }
}

private struct TestRequest: APIRequest {
    typealias ResponseType = EmptyResponse

    let path = "payments"
    var counter: UInt = 0
    var headers: [String: String] = [:]
    let queryParameters: [URLQueryItem] = []
    let method: HTTPMethod = .get

    private enum CodingKeys: CodingKey {}
}

/// Answers the login form with a 302 and a new `nf_jwt` cookie, and other requests with the next status code.
private final class NetlifyStubURLProtocol: URLProtocol {

    private static let lock = NSLock()
    private static var _loginRequests: [URLRequest] = []
    private static var _apiRequests: [URLRequest] = []

    static var loginStatusCode = 302
    static var apiStatusCodes: [Int] = []

    static var loginRequests: [URLRequest] { lock.withLock { _loginRequests } }
    static var apiRequests: [URLRequest] { lock.withLock { _apiRequests } }
    static var loginCount: Int { loginRequests.count }
    static var sentCookies: [String?] { apiRequests.map { $0.value(forHTTPHeaderField: "Cookie") } }

    static func reset() {
        lock.withLock {
            _loginRequests = []
            _apiRequests = []
            loginStatusCode = 302
            apiStatusCodes = []
        }
    }

    static func body(of request: URLRequest) -> String? {
        guard let stream = request.httpBodyStream else { return request.httpBody.flatMap { String(data: $0, encoding: .utf8) } }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 1024)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            guard count > 0 else { break }
            data.append(buffer, count: count)
        }
        return String(data: data, encoding: .utf8)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let (statusCode, headers): (Int, [String: String]) = Self.lock.withLock {
            if request.url?.path == "/" {
                Self._loginRequests.append(request)
                return (Self.loginStatusCode, ["Set-Cookie": "nf_jwt=token\(Self._loginRequests.count); Path=/; HttpOnly"])
            }
            Self._apiRequests.append(request)
            return (Self.apiStatusCodes.isEmpty ? 200 : Self.apiStatusCodes.removeFirst(), [:])
        }

        let response = HTTPURLResponse(url: request.url!, statusCode: statusCode, httpVersion: nil, headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: statusCode == 401 ? Data("Unauthorized".utf8) : Data())
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
