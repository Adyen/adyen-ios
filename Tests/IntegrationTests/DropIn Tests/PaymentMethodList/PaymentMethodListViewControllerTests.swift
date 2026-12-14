//
// Copyright (c) 2026 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenDropIn
@_spi(AdyenInternal) @testable import AdyenUI
import Combine
import Testing
import UIKit

@MainActor
struct PaymentMethodListViewControllerTests {

    // MARK: - viewDidLoad Tests

    @Test
    func viewDidLoad_shouldEnableIsModalInPresentation() {
        // Given
        let (sut, _) = makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.isModalInPresentation)
    }

    @Test
    func viewDidLoad_shouldShowHeaderTitleAsLargeNavigationItemTitle() {
        // Given
        let headerTitle = "€10.00"
        let (sut, _) = makeSUT(headerTitle: headerTitle)

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.navigationItem.title == headerTitle)
        #expect(sut.navigationItem.largeTitleDisplayMode == .always)
    }

    @Test
    func viewDidLoad_givenNavigationController_shouldPreferLargeTitles() {
        // Given
        let (sut, _) = makeSUT()
        let navigationController = UINavigationController(rootViewController: sut)

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(navigationController.navigationBar.prefersLargeTitles)
    }

    @Test
    func layout_givenShownInNavigationController_shouldIndentLargeTitleToContent() throws {
        // Given
        let theme = CheckoutTheme()
        let contentLeading: CGFloat = 22
        let (sut, _) = makeSUT()
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = CheckoutNavigationController(rootViewController: sut, theme: theme)

        // When
        window.isHidden = false
        window.layoutIfNeeded()

        // Then - the bar places the large title at the system margin, which is only known once the list is in a window
        let systemMargin = sut.systemMinimumLayoutMargins.leading
        try #require(systemMargin > 0)
        let attributes = try #require(sut.navigationItem.standardAppearance?.largeTitleTextAttributes)
        let paragraphStyle = try #require(attributes[.paragraphStyle] as? NSParagraphStyle)
        #expect(paragraphStyle.firstLineHeadIndent == contentLeading - systemMargin)
        #expect(attributes[.font] as? UIFont == theme.elements.labels.title.font)
        #expect(sut.navigationItem.scrollEdgeAppearance == nil)
        window.isHidden = true
    }

    @Test
    func layout_givenNavigationBarScrollEdgeAppearance_shouldIndentLargeTitleAtScrollEdge() throws {
        // Given
        let contentLeading: CGFloat = 22
        let (sut, _) = makeSUT()
        let navigationController = CheckoutNavigationController(rootViewController: sut, theme: CheckoutTheme())
        let scrollEdgeAppearance = UINavigationBarAppearance()
        scrollEdgeAppearance.backgroundColor = .cyan
        navigationController.navigationBar.scrollEdgeAppearance = scrollEdgeAppearance
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = navigationController

        // When
        window.isHidden = false
        window.layoutIfNeeded()

        // Then - the bar shows its scroll edge appearance at the top of the content, where the large title is
        let systemMargin = sut.systemMinimumLayoutMargins.leading
        try #require(systemMargin > 0)
        let appearance = try #require(sut.navigationItem.scrollEdgeAppearance)
        let paragraphStyle = try #require(appearance.largeTitleTextAttributes[.paragraphStyle] as? NSParagraphStyle)
        #expect(paragraphStyle.firstLineHeadIndent == contentLeading - systemMargin)
        #expect(appearance.backgroundColor == .cyan)
        window.isHidden = true
    }

    @Test
    func viewDidLoad_shouldUseGenericBackButtonTitle() {
        // Given
        let (sut, _) = makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then - screens pushed from the list must not show the amount in their back button
        #expect(sut.navigationItem.backButtonDisplayMode == .generic)
    }

    @Test
    func viewDidLoad_shouldSetupCancelButton() {
        // Given
        let (sut, _) = makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.navigationItem.leftBarButtonItem != nil)
    }

    @Test
    func viewDidLoad_shouldCallViewModelDidLoad() {
        // Given
        let (sut, viewModelMock) = makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(viewModelMock.didLoadCallsCount == 1)
    }

    @Test
    func viewDidLoad_shouldSetupScrollView() {
        // Given
        let (sut, _) = makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then - verify view hierarchy is set up (scrollView is added to view)
        #expect(sut.view.subviews.contains { $0 is UIScrollView })
    }

    // MARK: - Cancel Button Tests

    @Test
    func cancelTapped_shouldCallViewModelCancel() throws {
        // Given
        let (sut, viewModelMock) = makeSUT()
        sut.loadViewIfNeeded()

        // When
        try sut.navigationItem.leftBarButtonItem?.tap()

        // Then
        #expect(viewModelMock.cancelCallsCount == 1)
    }

    // MARK: - State Observation Tests

    @Test
    func stateLoaded_shouldUpdateUI() async {
        // Given
        let (sut, viewModelMock) = makeSUT()
        sut.loadViewIfNeeded()

        let logoURLProvider = LogoURLProvider(environment: Dummy.apiContext.environment)
        let item = PaymentMethodItem(
            title: "Test Item",
            logoURLProvider: logoURLProvider,
            theme: .init()
        )
        let section = PaymentMethodSection(items: [item], theme: .init())

        // When
        viewModelMock.setState(.loaded(sections: [section]))

        // Allow state to propagate on main queue
        await Task.yield()

        // Then - verify section view is added to the UI
        let sectionViews: [UIView] = sut.view.findAllViews(by: ".sectionView")
        #expect(sectionViews.count == 1, "Expected 1 section view after loading state")
    }

    @Test
    func viewDidLoad_shouldApplyThemeBackgroundColor() {
        // Given
        let (sut, _) = makeSUT()
        let expectedBackgroundColor = CheckoutTheme.default.colors.background

        // When
        sut.loadViewIfNeeded()

        // Then - background color should match theme's background color
        #expect(sut.view.backgroundColor == expectedBackgroundColor)
    }

    @Test
    func viewDidLoad_shouldSetupHeaderView() {
        // Given
        let (sut, _) = makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then - header view should be in the view hierarchy
        let headerView: UIView? = sut.view.findView(by: ".headerView")
        #expect(headerView != nil, "Header view should be present in the view hierarchy")
    }

    @Test
    func stateLoaded_shouldPopulatePaymentMethodSections() async {
        // Given
        let (sut, viewModelMock) = makeSUT()
        sut.loadViewIfNeeded()

        let logoURLProvider = LogoURLProvider(environment: Dummy.apiContext.environment)
        let item1 = PaymentMethodItem(
            title: "Card",
            logoURLProvider: logoURLProvider,
            theme: .init()
        )
        let item2 = PaymentMethodItem(
            title: "iDEAL",
            logoURLProvider: logoURLProvider,
            theme: .init()
        )
        let section1 = PaymentMethodSection(items: [item1], theme: .init())
        let section2 = PaymentMethodSection(items: [item2], theme: .init())

        // When
        viewModelMock.setState(.loaded(sections: [section1, section2]))
        await Task.yield()

        // Then - section views should be added
        let sectionViews: [UIView] = sut.view.findAllViews(by: ".sectionView")
        #expect(sectionViews.count == 2, "Expected 2 section views but found \(sectionViews.count)")
    }

    @Test
    func stateLoaded_shouldClearPreviousSectionsBeforeReloading() async {
        // Given
        let (sut, viewModelMock) = makeSUT()
        sut.loadViewIfNeeded()

        let logoURLProvider = LogoURLProvider(environment: Dummy.apiContext.environment)
        let item = PaymentMethodItem(
            title: "Card",
            logoURLProvider: logoURLProvider,
            theme: .init()
        )
        let section = PaymentMethodSection(items: [item], theme: .init())

        // Load initial sections
        viewModelMock.setState(.loaded(sections: [section, section, section]))
        await Task.yield()

        // When - reload with fewer sections
        viewModelMock.setState(.loaded(sections: [section]))
        await Task.yield()

        // Then - only the new sections should be present
        let sectionViews: [UIView] = sut.view.findAllViews(by: ".sectionView")
        #expect(sectionViews.count == 1, "Expected 1 section view after reload but found \(sectionViews.count)")
    }

    // MARK: - Section Header Trailing Button Tests

    @Test
    func stateLoaded_givenSectionHeaderTrailingButton_shouldRenderTappableButton() async {
        await assertSectionHeaderTrailingButtonIsRendered(headerTitle: "Favorites")
    }

    @Test
    func stateLoaded_givenSectionHeaderTrailingButtonWithoutTitle_shouldRenderTappableButton() async {
        await assertSectionHeaderTrailingButtonIsRendered(headerTitle: nil)
    }

    @Test
    func stateLoaded_givenLongHeaderTitle_shouldAllowMultipleLines() async {
        // Given
        let (sut, viewModelMock) = makeSUT()
        sut.loadViewIfNeeded()

        let title = "A long Favorites title that requires additional vertical space"
        let section = PaymentMethodSection(
            headerTitle: title,
            headerTrailingButton: .init(title: "Manage") {},
            items: [makePaymentMethodItem()],
            theme: .init()
        )

        // When
        viewModelMock.setState(.loaded(sections: [section]))
        await Task.yield()

        // Then
        let headerLabel: UILabel? = sut.view.findView(by: title)
        #expect(headerLabel?.numberOfLines == 0)
        #expect(headerLabel?.lineBreakMode == .byWordWrapping)
        #expect(headerLabel?.adjustsFontForContentSizeCategory == true)
    }

    @Test
    func stateLoaded_givenNoSectionHeaderTrailingButton_shouldNotRenderButton() async {
        // Given
        let (sut, viewModelMock) = makeSUT()
        sut.loadViewIfNeeded()

        let section = PaymentMethodSection(
            headerTitle: "Favorites",
            items: [makePaymentMethodItem()],
            theme: .init()
        )

        // When
        viewModelMock.setState(.loaded(sections: [section]))
        await Task.yield()

        // Then
        let trailingHeaderButton: UIButton? = sut.view.findView(by: "headerTrailingButton")
        #expect(trailingHeaderButton == nil)
    }

    // MARK: - Helper

    private func assertSectionHeaderTrailingButtonIsRendered(headerTitle: String?) async {
        let (sut, viewModelMock) = makeSUT()
        sut.loadViewIfNeeded()

        var headerTrailingButtonCallsCount = 0
        let section = PaymentMethodSection(
            headerTitle: headerTitle,
            headerTrailingButton: .init(title: "Manage") { headerTrailingButtonCallsCount += 1 },
            items: [makePaymentMethodItem()],
            theme: .init()
        )

        viewModelMock.setState(.loaded(sections: [section]))
        await Task.yield()

        let trailingHeaderButton: UIButton? = sut.view.findView(by: "headerTrailingButton")
        #expect(trailingHeaderButton?.isHidden == false)
        #expect(trailingHeaderButton?.currentTitle == "Manage")
        #expect(trailingHeaderButton?.titleLabel?.font == CheckoutTheme.default.elements.labels.body.font)
        #expect(trailingHeaderButton?.titleColor(for: .normal) == CheckoutTheme.default.colors.highlight)

        trailingHeaderButton?.sendActions(for: .touchUpInside)
        #expect(headerTrailingButtonCallsCount == 1)
    }

    private func makePaymentMethodItem(title: String = "Card") -> PaymentMethodItem {
        PaymentMethodItem(
            title: title,
            logoURLProvider: LogoURLProvider(environment: Dummy.apiContext.environment),
            theme: .init()
        )
    }

    private func makeSUT(headerTitle: String = "€1.00") -> (
        sut: PaymentMethodListViewController,
        viewModelMock: TestablePaymentMethodListViewModel
    ) {
        AdyenDependencyValues.runTestWithValues {
            $0.imageLoader = ImageLoaderMock()
        } perform: {
            // Empty - just setting up dependencies
        }

        let viewModelMock = TestablePaymentMethodListViewModel(headerTitle: headerTitle)
        let sut = PaymentMethodListViewController(viewModel: viewModelMock)

        return (sut, viewModelMock)
    }
}

// MARK: - Test Helper

private class TestablePaymentMethodListViewModel: PaymentMethodListViewModelProtocol {

    let context: AdyenContext = Dummy.context
    let paymentMethodSections: [PaymentMethodsSection] = []
    let theme: CheckoutTheme = .init()
    let headerTitle: String
    let subtitle: String = "Select your preferred payment option"
    let applePayViewController: UIViewController? = nil

    @Published private var state: PaymentMethodListState = .idle
    var statePublisher: Published<PaymentMethodListState>.Publisher {
        $state
    }

    private(set) var cancelCallsCount = 0
    private(set) var didLoadCallsCount = 0

    init(headerTitle: String) {
        self.headerTitle = headerTitle
    }

    func setState(_ newState: PaymentMethodListState) {
        state = newState
    }

    func cancel() {
        cancelCallsCount += 1
    }

    func didLoad() {
        didLoadCallsCount += 1
    }
}
