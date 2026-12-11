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
    func viewDidLoad_shouldNotShowNavigationItemTitle() {
        // Given
        let (sut, _) = makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then
        #expect(sut.navigationItem.title == nil)
        #expect(sut.navigationItem.largeTitleDisplayMode == .never)
    }

    @Test
    func viewDidLoad_shouldUseGenericBackButtonTitle() {
        // Given
        let (sut, _) = makeSUT()

        // When
        sut.loadViewIfNeeded()

        // Then - screens pushed from the list must not show the scroll-dependent title in their back button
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

    // MARK: - Navigation Title Tests

    @Test
    func presentation_givenHeaderTitleInView_shouldNotShowNavigationItemTitle() {
        // Given
        let (sut, _) = makeSUT()

        // When
        let (window, _) = present(sut)

        // Then
        #expect(sut.navigationItem.title == nil)
        window.isHidden = true
    }

    @Test
    func scroll_givenHeaderNotLaidOut_shouldNotShowNavigationItemTitle() throws {
        // Given
        let (sut, _) = makeSUT()
        sut.loadViewIfNeeded()
        let scrollView = try scrollView(of: sut)

        // When
        scrollView.delegate?.scrollViewDidScroll?(scrollView)

        // Then
        #expect(sut.navigationItem.title == nil)
    }

    @Test
    func scroll_givenHeaderTitleScrolledOutOfView_shouldShowHeaderTitleInNavigationBar() throws {
        // Given
        let headerTitle = "€10.00"
        let (sut, _) = makeSUT(headerTitle: headerTitle)
        let scrollView = try layoutScrollView(of: sut)
        let headerTitleMaxY = try headerTitleMaxY(in: scrollView, headerTitle: headerTitle)

        // When
        scrollView.contentOffset.y = headerTitleMaxY

        // Then
        #expect(sut.navigationItem.title == headerTitle)
    }

    @Test
    func scroll_givenHeaderTitlePartiallyVisible_shouldNotShowNavigationItemTitle() throws {
        // Given
        let headerTitle = "€10.00"
        let (sut, _) = makeSUT(headerTitle: headerTitle)
        let scrollView = try layoutScrollView(of: sut)
        let headerTitleMaxY = try headerTitleMaxY(in: scrollView, headerTitle: headerTitle)

        // When
        scrollView.contentOffset.y = headerTitleMaxY - 1

        // Then
        #expect(sut.navigationItem.title == nil)
    }

    @Test
    func scroll_givenHeaderTitleScrolledBackIntoView_shouldClearNavigationItemTitle() throws {
        // Given
        let headerTitle = "€10.00"
        let (sut, _) = makeSUT(headerTitle: headerTitle)
        let scrollView = try layoutScrollView(of: sut)
        scrollView.contentOffset.y = try headerTitleMaxY(in: scrollView, headerTitle: headerTitle)

        // When
        scrollView.contentOffset.y = 0

        // Then
        #expect(sut.navigationItem.title == nil)
    }

    @Test
    func scroll_givenHeaderTitleScrolledOutOfView_shouldFadeNavigationBar() throws {
        // Given
        let headerTitle = "€10.00"
        let (sut, _) = makeSUT(headerTitle: headerTitle)
        let (window, navigationController) = present(sut)
        let scrollView = try scrollView(of: sut)

        // When
        scrollView.contentOffset.y = try headerTitleMaxY(in: scrollView, headerTitle: headerTitle)

        // Then
        #expect(sut.navigationItem.title == headerTitle)
        #expect(navigationController.navigationBar.hasFadeTransition)
        window.isHidden = true
    }

    @Test
    func scroll_givenNavigationTransitionInProgress_shouldShowHeaderTitleWithoutFadingNavigationBar() async throws {
        // Given
        let headerTitle = "€10.00"
        let (sut, _) = makeSUT(headerTitle: headerTitle)
        let (window, navigationController) = present(sut)
        let scrollView = try scrollView(of: sut)
        // Before iOS 18, a navigation controller that is still appearing pushes without a transition.
        await waitUntil { navigationController.hasAppeared }
        try #require(navigationController.hasAppeared)
        navigationController.pushViewController(UIViewController(), animated: true)
        try #require(sut.transitionCoordinator != nil)

        // When
        scrollView.contentOffset.y = try headerTitleMaxY(in: scrollView, headerTitle: headerTitle)

        // Then
        #expect(sut.navigationItem.title == headerTitle)
        #expect(navigationController.navigationBar.hasFadeTransition == false)
        window.isHidden = true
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

    /// The window is returned alongside the navigation controller, as the hierarchy only holds while the window does.
    private func present(
        _ sut: PaymentMethodListViewController
    ) -> (window: UIWindow, navigationController: AppearanceTrackingNavigationController) {
        let navigationController = AppearanceTrackingNavigationController(rootViewController: sut)
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = navigationController
        window.isHidden = false
        window.layoutIfNeeded()

        return (window, navigationController)
    }

    private func layoutScrollView(of sut: PaymentMethodListViewController) throws -> UIScrollView {
        sut.loadViewIfNeeded()
        sut.view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        sut.view.layoutIfNeeded()
        return try scrollView(of: sut)
    }

    private func scrollView(of sut: PaymentMethodListViewController) throws -> UIScrollView {
        try #require(sut.view.subviews.compactMap { $0 as? UIScrollView }.first)
    }

    private func headerTitleMaxY(in scrollView: UIScrollView, headerTitle: String) throws -> CGFloat {
        let label = try #require(scrollView.firstLabel(withText: headerTitle))
        return label.convert(label.bounds, to: scrollView).maxY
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

private final class AppearanceTrackingNavigationController: UINavigationController {

    private(set) var hasAppeared = false

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        hasAppeared = true
    }
}

private extension UINavigationBar {

    var hasFadeTransition: Bool {
        (layer.animationKeys() ?? []).contains { layer.animation(forKey: $0) is CATransition }
    }
}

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
