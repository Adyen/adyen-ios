//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenActions
@testable import AdyenDropIn
@testable import AdyenEncryption
@_spi(AdyenInternal) @testable import AdyenUI
import Combine
import Testing
import UIKit

@MainActor
struct PaymentMethodListViewModelTests {

    // MARK: - Protocol Conformance Tests

    @Test
    func paymentMethodSections_shouldMatchComponentManagerSections() {
        // Given
        let (sut, _, _) = makeSUT()

        // Then
        #expect(sut.paymentMethodSections.isEmpty == false)
    }

    // MARK: - State Tests

    @Test
    func initialState_shouldBeIdle() {
        // Given
        let (sut, _, _) = makeSUT()

        // Then
        #expect(sut.state == .idle)
    }

    @Test
    func didLoad_shouldTransitionToLoadedState() {
        // Given
        let (sut, _, _) = makeSUT()

        // When
        sut.didLoad()

        // Then
        #expect(sut.state.isLoaded)
    }

    // MARK: - Cancel Tests

    @Test("Cancelling the list closes the whole drop in, including a preselected payment method the list was opened from.")
    func cancel_shouldCancelAndDismissTheDropIn() {
        // Given
        let (sut, dropInFlowManagerMock, _) = makeSUT()

        // When
        sut.cancel()

        // Then
        #expect(dropInFlowManagerMock.cancelAndDismissDropInCallsCount == 1)
    }

    // MARK: - PaymentComponentDelegate Tests

    @Test
    func didSubmit_shouldCallDropInFlowManagerSubmit() {
        // Given
        let (sut, dropInFlowManagerMock, _) = makeSUT()
        let paymentComponentMock = makePaymentComponentMock()
        let data = makePaymentComponentDataMock()

        // When
        sut.didSubmit(data, from: paymentComponentMock)

        // Then
        #expect(dropInFlowManagerMock.submitCallsCount == 1)
        #expect(dropInFlowManagerMock.submitReceivedArguments?.component === paymentComponentMock)
    }

    @Test
    func didFail_givenError_shouldCallDropInFlowManagerFail() {
        // Given
        let (sut, dropInFlowManagerMock, _) = makeSUT()
        let paymentComponentMock = makePaymentComponentMock()
        let error = ErrorMock(errorDescription: "Failure")

        // When
        sut.didFail(with: error, from: paymentComponentMock)

        // Then
        #expect(dropInFlowManagerMock.failCallsCount == 1)
    }

    @Test
    func didFail_givenError_shouldTransitionToIdleState() {
        // Given
        let (sut, _, _) = makeSUT()
        let paymentComponentMock = makePaymentComponentMock()
        let error = ErrorMock(errorDescription: "Failure")

        // When
        sut.didFail(with: error, from: paymentComponentMock)

        // Then
        #expect(sut.state == .idle)
    }

    @Test
    func didFail_givenCancellation_shouldNotCallDropInFlowManagerFail() {
        // Given
        let (sut, dropInFlowManagerMock, _) = makeSUT()
        let paymentComponentMock = makePaymentComponentMock()

        // When
        sut.didFail(with: ComponentError.cancelled, from: paymentComponentMock)

        // Then
        #expect(dropInFlowManagerMock.failCallsCount == 0)
    }

    @Test
    func didFail_givenCancellation_shouldTransitionToIdleState() {
        // Given
        let (sut, _, _) = makeSUT()
        let paymentComponentMock = makePaymentComponentMock()

        // When
        sut.didFail(with: ComponentError.cancelled, from: paymentComponentMock)

        // Then
        #expect(sut.state == .idle)
    }

    // MARK: - FormattedAmount Tests

    @Test
    func headerTitle_shouldReturnFormattedContextAmount() {
        // Given
        let (sut, _, _) = makeSUT()

        // Then
        #expect(sut.headerTitle.isEmpty == false)
    }

    @Test
    func headerTitle_givenNilAmount_shouldReturnPaymentOptions() {
        // Given
        let (sut, _, _) = makeSUT(amount: nil)

        // Then
        #expect(sut.headerTitle == "Payment solutions")
    }

    @Test
    func headerTitle_givenZeroAmount_shouldReturnSaveDetailsLocalizedString() {
        // Given
        let (sut, _, _) = makeSUT(amount: .init(value: 0, currencyCode: "EUR"))

        // Then
        let expected = localizedString(.dropinPaymentMethodListTitleSaveDetails, LocalizationParameters())
        #expect(sut.headerTitle == expected)
    }

    // MARK: - Subtitle Tests

    @Test
    func subtitle_shouldReturnNonEmptyString() {
        // Given
        let (sut, _, _) = makeSUT()

        // Then - verify subtitle is not empty (actual string may change with localization)
        #expect(sut.subtitle.isEmpty == false, "Subtitle should not be empty")
    }

    @Test
    func subtitle_givenZeroAmount_shouldReturnSaveDetailsLocalizedString() {
        // Given
        let (sut, _, _) = makeSUT(amount: .init(value: 0, currencyCode: "EUR"))

        // Then
        let expected = localizedString(.dropinPaymentMethodListDescriptionSaveDetails, LocalizationParameters())
        #expect(sut.subtitle == expected)
    }

    @Test
    func subtitle_givenNonZeroAmount_shouldReturnCompletePaymentLocalizedString() {
        // Given
        let (sut, _, _) = makeSUT(amount: .init(value: 100, currencyCode: "EUR"))

        // Then
        let expected = localizedString(.dropinPaymentMethodListDescriptionCompletePayment, LocalizationParameters())
        #expect(sut.subtitle == expected)
    }

    @Test
    func subtitle_givenNilAmount_shouldReturnCompletePaymentLocalizedString() {
        // Given
        let (sut, _, _) = makeSUT(amount: nil)

        // Then
        let expected = localizedString(.dropinPaymentMethodListDescriptionCompletePayment, LocalizationParameters())
        #expect(sut.subtitle == expected)
    }

    // MARK: - Apple Pay Tests

    @Test
    func applePayViewController_givenNoApplePay_shouldReturnNil() {
        // Given - paymentMethods without Apple Pay
        let (sut, _, _) = makeSUT(includeApplePay: false)

        // Then
        #expect(sut.applePayViewController == nil)
    }

    @Test
    func applePayViewController_givenApplePay_shouldReturnComponentViewController() {
        // Given - paymentMethods with Apple Pay
        let (sut, _, _) = makeSUT(includeApplePay: true)

        // Then
        #expect(sut.applePayViewController != nil)
    }

    @Test
    func applePayViewController_givenMultipleAccesses_shouldReturnSameInstance() {
        // Given
        let (sut, _, _) = makeSUT(includeApplePay: true)

        // When
        let first = sut.applePayViewController
        let second = sut.applePayViewController

        // Then
        #expect(first != nil)
        #expect(first === second)
    }

    @Test
    func applePayViewController_givenCancelledApplePay_shouldKeepSameInstanceAndBeIdle() throws {
        // Given
        let (sut, dropInFlowManagerMock, _) = makeSUT(includeApplePay: true)
        let viewController = try #require(sut.applePayViewController)
        let component = makePaymentComponentMock()

        // When
        sut.didFail(with: ComponentError.cancelled, from: component)

        // Then
        #expect(sut.state == .idle)
        #expect(sut.applePayViewController === viewController)
        #expect(dropInFlowManagerMock.failCallsCount == 0)
    }

    // MARK: - Select Payment Method Tests

    @Test
    func selectPaymentMethod_givenRegularComponent_shouldCallRouterPresent() throws {
        // Given
        let (sut, _, routerMock) = makeSUT()
        sut.didLoad()
        let paymentMethod = try #require(sut.paymentMethodSections.flatMap(\.paymentMethods).first { $0.type == .scheme })

        // When
        sut.select(paymentMethod: paymentMethod)

        // Then
        #expect(routerMock.presentComponentCallsCount == 1)
    }

    // MARK: - GetSections Tests

    @Test
    func didLoad_shouldFilterOutApplePayFromSections() {
        // Given
        let (sut, _, _) = makeSUT(includeApplePay: true)

        // When
        sut.didLoad()

        // Then
        #expect(sut.state.isLoaded)
        if case let .loaded(sections) = sut.state {
            let allItems = sections.flatMap(\.items)
            let hasApplePay = allItems.contains { $0.title.lowercased().contains("apple") }
            #expect(hasApplePay == false, "Apple Pay should be filtered from the main list")
        }
    }

    @Test
    func didLoad_shouldUseSharedStoredPaymentMethodPresentation() {
        // Given
        let (sut, _, _) = makeSUT()

        // When
        sut.didLoad()

        // Then
        #expect(sut.state.isLoaded)
        guard case let .loaded(sections) = sut.state else { return }
        let items = sections.flatMap(\.items)
        let card = items.first { $0.title == String.Adyen.securedString + "1111" }
        let ach = items.first { $0.title == String.Adyen.securedString + "6789" }
        let bancontact = items.first { $0.title == String.Adyen.securedString + "4449" }

        #expect(card?.subtitle == "Expired")
        #expect(card?.subtitleStatus == .warning)
        #expect(ach?.subtitle == "ACH Direct Debit")
        #expect(ach?.subtitleStatus == .normal)
        #expect(bancontact?.subtitle == "Expired")
        #expect(bancontact?.subtitleStatus == .warning)
    }

    @Test
    func remove_givenRemainingStoredMethods_shouldRefreshListAndRetainFavorites() throws {
        // Given
        let (sut, _, _) = makeSUT()
        let paymentMethod = try #require(sut.paymentMethodSections.flatMap(\.paymentMethods).first as? any StoredPaymentMethodModel)
        let favoritesTitle = localizedString(.paymentMethodsStoredMethods, LocalizationParameters())

        // When
        sut.remove(storedPaymentMethod: paymentMethod)

        // Then
        #expect(sut.paymentMethodSections.flatMap(\.paymentMethods).contains(where: { ($0 as? any StoredPaymentMethodModel)?.identifier == paymentMethod.identifier }) == false)
        guard case let .loaded(sections) = sut.state else {
            Issue.record("Expected the refreshed list state")
            return
        }
        #expect(sections.contains { $0.headerTitle == favoritesTitle })
    }

    @Test
    func remove_givenFinalStoredMethod_shouldRemoveFavoritesFromList() throws {
        // Given
        let finalStoredPaymentMethod = try #require(paymentMethods.stored.first)
        let (sut, _, _) = makeSUT(storedPaymentMethods: [finalStoredPaymentMethod])
        let paymentMethod = finalStoredPaymentMethod
        let favoritesTitle = localizedString(.paymentMethodsStoredMethods, LocalizationParameters())

        // When
        sut.remove(storedPaymentMethod: paymentMethod)

        // Then
        #expect(sut.paymentMethodSections.contains { $0.headerTitle == favoritesTitle } == false)
        guard case let .loaded(sections) = sut.state else {
            Issue.record("Expected the refreshed list state")
            return
        }
        #expect(sections.contains { $0.headerTitle == favoritesTitle } == false)
    }

    // MARK: - Stored Payment Method Management Tests

    @Test
    func didLoad_givenManagementSupport_shouldExposeManageButtonOnFavorites() throws {
        // Given
        let (sut, _, _) = makeSUT(supportsStoredPaymentMethodManagement: true)
        let favoritesTitle = localizedString(.paymentMethodsStoredMethods, LocalizationParameters())
        let manageTitle = localizedString(.dropinPaymentMethodListFavoritesSectionActionLabel, LocalizationParameters())

        // When
        sut.didLoad()

        // Then
        let sections = try #require(sut.state.loadedSections)
        let favorites = try #require(sections.first { $0.headerTitle == favoritesTitle })
        #expect(favorites.headerTrailingButton?.title == manageTitle)
        #expect(sections.filter { $0.headerTrailingButton != nil }.count == 1)
    }

    @Test
    func didLoad_withLocalizationProvider_shouldUseOnlyTheFavoritesActionOverrideForManageButton() throws {
        // Given
        let provider = PaymentMethodListLocalizationProviderMock(values: [
            .dropinPaymentMethodListFavoritesSectionActionLabel: "Manage button",
            .dropinStoredPaymentMethodManagementTitle: "Management title"
        ])
        let (sut, _, _) = makeSUT(
            supportsStoredPaymentMethodManagement: true,
            localizationParameters: LocalizationParameters().withProvider(provider)
        )

        // When
        sut.didLoad()

        // Then
        let sections = try #require(sut.state.loadedSections)
        let manageButton = try #require(sections.compactMap(\.headerTrailingButton).first)
        #expect(manageButton.title == "Manage button")
    }

    @Test
    func didLoad_givenNoManagementSupport_shouldNotExposeManageButton() throws {
        // Given
        let (sut, _, _) = makeSUT()

        // When
        sut.didLoad()

        // Then
        let sections = try #require(sut.state.loadedSections)
        #expect(sections.contains { $0.headerTrailingButton != nil } == false)
    }

    @Test
    func didLoad_givenHiddenStoredPaymentMethods_shouldNotExposeFavoritesOrManageButton() throws {
        // Given
        let configuration = DropInConfiguration().hideStoredPaymentMethods(true)
        let (sut, _, _) = makeSUT(
            supportsStoredPaymentMethodManagement: true,
            configuration: configuration
        )
        let favoritesTitle = localizedString(.paymentMethodsStoredMethods, LocalizationParameters())

        // When
        sut.didLoad()

        // Then
        let sections = try #require(sut.state.loadedSections)
        #expect(sections.contains { $0.headerTitle == favoritesTitle } == false)
        #expect(sections.contains { $0.headerTrailingButton != nil } == false)
    }

    @Test
    func didLoad_givenNoStoredPaymentMethods_shouldNotExposeManageButton() throws {
        // Given
        let (sut, _, _) = makeSUT(storedPaymentMethods: [], supportsStoredPaymentMethodManagement: true)

        // When
        sut.didLoad()

        // Then
        let sections = try #require(sut.state.loadedSections)
        #expect(sections.contains { $0.headerTrailingButton != nil } == false)
    }

    @Test
    func manageButton_shouldRouteToStoredPaymentMethodManagement() throws {
        // Given
        let (sut, _, routerMock) = makeSUT(supportsStoredPaymentMethodManagement: true)
        sut.didLoad()
        let sections = try #require(sut.state.loadedSections)
        let manageButton = try #require(sections.compactMap(\.headerTrailingButton).first)

        // When
        manageButton.handler()

        // Then
        #expect(routerMock.presentStoredPaymentMethodManagementCallsCount == 1)
    }

    @Test
    func remove_givenFinalStoredMethod_shouldRemoveManageButton() throws {
        // Given
        let finalStoredPaymentMethod = try #require(paymentMethods.stored.first)
        let (sut, _, _) = makeSUT(
            storedPaymentMethods: [finalStoredPaymentMethod],
            supportsStoredPaymentMethodManagement: true
        )
        sut.didLoad()

        // When
        sut.remove(storedPaymentMethod: finalStoredPaymentMethod)

        // Then
        let sections = try #require(sut.state.loadedSections)
        #expect(sections.contains { $0.headerTrailingButton != nil } == false)
    }

    // MARK: - Card Brand Logos Tests

    @Test
    func didLoad_givenUSDebitCardBrands_shouldExcludeUSDebitLogos() throws {
        // Given
        let cardPaymentMethod = CardPaymentMethodModel(
            type: .scheme,
            name: "Cards",
            fundingSource: .credit,
            brands: [.accel, .visa, .pulse, .masterCard, .star, .nyce]
        )
        let (sut, _, _) = makeSUT(regularPaymentMethods: [cardPaymentMethod])

        // When
        sut.didLoad()

        // Then
        guard case let .loaded(sections) = sut.state else {
            Issue.record("Expected loaded state")
            return
        }
        let cardItem = try #require(sections.flatMap(\.items).first { $0.title == "Cards" })
        let trailingInfoData = try #require(cardItem.trailingInfoData)
        let logoURLProvider = LogoURLProvider(environment: Dummy.apiContext.environment)
        let expectedLogoUrls = [CardBrand.visa, .masterCard].map { logoURLProvider.logoURL(withName: $0.rawValue) }
        #expect(trailingInfoData.logoUrls == expectedLogoUrls)
        #expect(trailingInfoData.text == nil)
    }

    @Test
    func didLoad_givenConfiguredCardBrands_shouldShowConfiguredLogosInsteadOfPaymentMethodBrands() throws {
        // Given
        let cardPaymentMethod = CardPaymentMethodModel(
            type: .scheme,
            name: "Cards",
            fundingSource: .credit,
            brands: [.visa, .masterCard, .americanExpress, .maestro]
        )
        var configuration = DropInConfiguration()
        configuration.supportedCardBrands = [.visa, .masterCard]
        let (sut, _, _) = makeSUT(regularPaymentMethods: [cardPaymentMethod], configuration: configuration)

        // When
        sut.didLoad()

        // Then
        let sections = try #require(sut.state.loadedSections)
        let cardItem = try #require(sections.flatMap(\.items).first { $0.title == "Cards" })
        let trailingInfoData = try #require(cardItem.trailingInfoData)
        let logoURLProvider = LogoURLProvider(environment: Dummy.apiContext.environment)
        let expectedLogoUrls = [CardBrand.visa, .masterCard].map { logoURLProvider.logoURL(withName: $0.rawValue) }
        #expect(trailingInfoData.logoUrls == expectedLogoUrls)
    }

    @Test
    func didLoad_givenEmptyConfiguredCardBrands_shouldNotShowCardLogos() throws {
        // Given
        let cardPaymentMethod = CardPaymentMethodModel(
            type: .scheme,
            name: "Cards",
            fundingSource: .credit,
            brands: [.visa, .masterCard]
        )
        var configuration = DropInConfiguration()
        configuration.supportedCardBrands = []
        let (sut, _, _) = makeSUT(regularPaymentMethods: [cardPaymentMethod], configuration: configuration)

        // When
        sut.didLoad()

        // Then
        let sections = try #require(sut.state.loadedSections)
        let cardItem = try #require(sections.flatMap(\.items).first { $0.title == "Cards" })
        #expect(cardItem.trailingInfoData == nil)
    }

    // MARK: - Helpers

    private func makeSUT(
        includeApplePay: Bool = true,
        storedPaymentMethods: [any StoredPaymentMethodModel]? = nil,
        regularPaymentMethods: [any PaymentMethodModel]? = nil,
        supportsStoredPaymentMethodManagement: Bool = false,
        amount: Amount? = .init(value: 100, currencyCode: "EUR"),
        configuration: DropInConfiguration = .init(),
        localizationParameters: LocalizationParameters = LocalizationParameters()
    ) -> (
        sut: PaymentMethodListViewModel,
        dropInFlowManagerMock: DropInFlowManagingMock,
        routerMock: PaymentMethodListRoutingMock
    ) {
        let context = AdyenContext(
            apiContext: Dummy.apiContext,
            amount: amount,
            publicKey: Dummy.publicKey,
            browserInfo: nil,
            analyticsProvider: AnalyticsProviderMock()
        )

        var methods = includeApplePay ? paymentMethods : paymentMethodsWithoutApplePay
        if let storedPaymentMethods {
            methods.stored = storedPaymentMethods
        }
        if let regularPaymentMethods {
            methods.regular = regularPaymentMethods
        }
        let componentManagerMock = ComponentManager(
            paymentMethods: methods,
            context: context,
            configuration: configuration,
            order: nil,
            paymentComponentProvider: DropInPaymentComponentProvider(
                isAvailable: { _ in true },
                build: { paymentMethod in
                    if paymentMethod is any StoredPaymentMethodModel {
                        return StoredComponentMock(
                            paymentMethod: paymentMethod,
                            viewController: UIViewController()
                        )
                    }
                    return PresentablePaymentComponentMock(
                        paymentMethod: paymentMethod,
                        viewController: UIViewController()
                    )
                }
            )
        )
        let dropInFlowManagerMock = DropInFlowManagingMock()
        let logoURLProvider = LogoURLProvider(environment: context.apiContext.environment)

        let sut = PaymentMethodListViewModel(
            context: context,
            localizationParameters: localizationParameters,
            componentManager: componentManagerMock,
            configuration: configuration,
            dropInFlowManager: dropInFlowManagerMock,
            logoURLProvider: logoURLProvider,
            supportsStoredPaymentMethodManagement: supportsStoredPaymentMethodManagement,
            theme: TestTheme.distinctive()
        )

        let routerMock = PaymentMethodListRoutingMock()
        sut.router = routerMock

        return (sut, dropInFlowManagerMock, routerMock)
    }

    private func makePaymentComponentDataMock() -> PaymentComponentData {
        let encryptedCard = CheckoutEncryptedCard(
            number: "4111111111111111",
            securityCode: "737",
            expiryMonth: "03",
            expiryYear: "30"
        )

        let cardDetails = CardDetails(
            paymentMethod: CardPaymentMethodMock(
                type: .scheme,
                name: "Card",
                brands: [.visa]
            ),
            encryptedCard: encryptedCard,
            holderName: "Katrina del Mar"
        )

        return PaymentComponentData(
            paymentMethodDetails: cardDetails,
            order: nil
        )
    }

    private var paymentMethods: PaymentMethodsModel {
        let paymentMethodsDictionary = PaymentMethodsMock.paymentMethodsDictionary
        return try! AdyenCoder.decode(paymentMethodsDictionary) as PaymentMethodsModel
    }

    private var paymentMethodsWithoutApplePay: PaymentMethodsModel {
        var methods = paymentMethods
        methods.regular = methods.regular.filter { $0.type != .applePay }
        return methods
    }

    private func makePaymentComponentMock() -> PresentablePaymentComponentMock {
        let cardPaymentMethodMock = CardPaymentMethodMock(
            type: .scheme,
            name: "Card",
            brands: [.visa, .masterCard]
        )
        let viewControllerMock = UIViewController()

        return PresentablePaymentComponentMock(
            paymentMethod: cardPaymentMethodMock,
            viewController: viewControllerMock
        )
    }

    private func makeActionComponentMock() -> UIViewController {
        UIViewController()
    }

    private let contextMock = AdyenContext(
        apiContext: Dummy.apiContext,
        amount: .init(value: 100, currencyCode: "EUR"),
        publicKey: Dummy.publicKey,
        browserInfo: nil,
        analyticsProvider: AnalyticsProviderMock()
    )
}

// MARK: - PaymentMethodListState Test Helpers

extension PaymentMethodListState: Equatable {

    public static func == (lhs: PaymentMethodListState, rhs: PaymentMethodListState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle): true
        case (.loaded, .loaded): true
        default: false
        }
    }

    var isLoaded: Bool {
        if case .loaded = self {
            return true
        }
        return false
    }

    var loadedSections: [PaymentMethodSection]? {
        if case let .loaded(sections) = self {
            return sections
        }
        return nil
    }
}

private final class PaymentMethodListLocalizationProviderMock: CheckoutLocalizationProvider {

    private let values: [CheckoutLocalizationKey: String]

    init(values: [CheckoutLocalizationKey: String]) {
        self.values = values
    }

    func localizedString(_ key: CheckoutLocalizationKey, locale: Locale) -> String? {
        values[key]
    }
}
