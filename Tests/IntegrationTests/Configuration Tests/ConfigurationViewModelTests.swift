//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@testable import AdyenUIHost
import XCTest

final class ConfigurationViewModelTests: XCTestCase {

    private func makeSettings(netlifySettings: NetlifySettings? = nil) -> DemoAppSettings {
        DemoAppSettings(
            countryCode: "NL",
            value: 17408,
            currencyCode: "EUR",
            merchantAccount: "merchantAccount",
            cardSettings: DemoAppSettings.defaultCardSettings,
            dropInSettings: DemoAppSettings.defaultDropInSettings,
            threeDSConfigurationSettings: DemoAppSettings.threeDSConfigurationSettings,
            applePaySettings: ApplePaySettings(merchantIdentifier: "demo"),
            analyticsSettings: DemoAppSettings.defaultAnalyticsSettings,
            themeSettings: DemoAppSettings.defaultThemeSettings,
            netlifySettings: netlifySettings
        )
    }

    func test_init_whenNoNetlifySettingsAreSaved_shouldTurnAuthenticationOff() {
        let sut = ConfigurationViewModel(configuration: makeSettings(), onDone: { _ in })

        XCTAssertFalse(sut.isServerAuthenticationEnabled)
        XCTAssertEqual(sut.serverPassword, "")
    }

    func test_doneTapped_shouldPassNetlifySettingsToOnDone() {
        var saved: DemoAppSettings?
        let sut = ConfigurationViewModel(configuration: makeSettings(), onDone: { saved = $0 })
        sut.isServerAuthenticationEnabled = true
        sut.serverPassword = "secret"

        sut.doneTapped()

        XCTAssertEqual(saved?.netlifySettings?.isEnabled, true)
        XCTAssertEqual(saved?.netlifySettings?.activePassword, "secret")
    }

    func test_doneTapped_whenPasswordIsBlank_shouldSaveNoPassword() {
        var saved: DemoAppSettings?
        let sut = ConfigurationViewModel(
            configuration: makeSettings(netlifySettings: NetlifySettings(isEnabled: true, password: "secret")),
            onDone: { saved = $0 }
        )
        sut.serverPassword = "  "

        sut.doneTapped()

        XCTAssertNil(saved?.netlifySettings?.password)
        XCTAssertNil(saved?.netlifySettings?.activePassword)
    }
}
