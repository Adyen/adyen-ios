//
// Copyright (c) 2024 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenCard
@testable import AdyenComponents
import Foundation
import XCTest

@MainActor
class SecuredViewControllerUITests: XCTestCase {
    
    override func setUp() async throws {
        try await super.setUp()
        AdyenDependencyValues.overrideTestValues {
            $0.imageLoader = ImageLoaderMock()
        }
    }
    
    override func tearDown() async throws {
        AdyenDependencyValues.resetTestValues()
        try await super.tearDown()
    }
    
    func testBlur() {
        // temp deleted
    }
}
