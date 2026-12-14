//
// Copyright (c) 2019 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

@_spi(AdyenInternal) @testable import Adyen
@testable import AdyenDropIn
import SafariServices
import XCTest

class PaymentMethodListComponentTests: XCTestCase {

    lazy var method1 = StoredPaymentMethodMock(identifier: "identifier", supportedShopperInteractions: [.shopperNotPresent], type: .other("test_stored_type_1"), name: "test_stored_name_1")
    lazy var method2 = PaymentMethodMock(type: .other("test_stored_type_2"), name: "test_stored_name_2")
    lazy var storedComponent = PaymentComponentMock(paymentMethod: method1)
    lazy var regularComponent = PaymentComponentMock(paymentMethod: method2)

    override func run() {
        AdyenDependencyValues.runTestWithValues {
            $0.imageLoader = ImageLoaderMock()
        } perform: {
            super.run()
        }
    }
    
    func testRequiresKeyboardInput() throws {
        let section = ComponentsSection(components: [storedComponent])
        let sectionedComponents = [section]
        let sut = PaymentMethodListComponent(context: Dummy.context, components: sectionedComponents)

        let navigationViewController = DropInNavigationController(rootComponent: sut, style: NavigationStyle(), cancelHandler: { _, _ in })

        XCTAssertFalse(try XCTUnwrap((navigationViewController.topViewController as? WrapperViewController)?.requiresKeyboardInput))
    }
    
    func testLocalizationWithCustomTableName() {
        let storedSection = ComponentsSection(components: [storedComponent])
        let regularSectionHeader = ListSectionHeader(title: "title", style: ListSectionHeaderStyle())
        let regularSection = ComponentsSection(header: regularSectionHeader, components: [regularComponent])
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [storedSection, regularSection])
        sut.localizationParameters = LocalizationParameters(tableName: "AdyenUIHost", keySeparator: nil)
        
        let listViewController = sut.listViewController
        XCTAssertEqual(listViewController.title, localizedString(.paymentMethodsTitle, sut.localizationParameters))
        XCTAssertEqual(listViewController.sections.count, 2)
        XCTAssertEqual(listViewController.sections[1].header?.title, "title")
    }
    
    func testLocalizationWithCustomKeySeparator() {
        let storedSection = ComponentsSection(components: [storedComponent])
        let regularSectionHeader = ListSectionHeader(title: "title", style: ListSectionHeaderStyle())
        let regularSection = ComponentsSection(header: regularSectionHeader, components: [regularComponent])
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [storedSection, regularSection])
        sut.localizationParameters = LocalizationParameters(tableName: "AdyenUIHostCustomSeparator", keySeparator: "_")
        
        let listViewController = sut.listViewController
        XCTAssertEqual(listViewController.title, localizedString(LocalizationKey(key: "adyen_paymentMethods_title"), sut.localizationParameters))
        XCTAssertEqual(listViewController.sections.count, 2)
        XCTAssertEqual(listViewController.sections[1].header?.title, "title")
    }

    func testStartStopLoading() throws {
        let section = ComponentsSection(components: [storedComponent])
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [section])

        setupRootViewController(sut.listViewController)
        
        let cell = try XCTUnwrap(sut.listViewController.tableView.visibleCells[0] as? ListCell)
        XCTAssertFalse(cell.showsActivityIndicator)
        sut.startLoading(for: self.storedComponent)
        XCTAssertTrue(cell.showsActivityIndicator)
        sut.stopLoadingIfNeeded()
        XCTAssertFalse(cell.showsActivityIndicator)
    }

    func testStoredCardLogoCentersWithTitleAndExpiry() throws {
        let paymentMethod = StoredCardPaymentMethod(
            type: .card,
            name: "Visa",
            identifier: "stored-card",
            fundingSource: .credit,
            supportedShopperInteractions: [.shopperPresent],
            brand: .visa,
            lastFour: "1142",
            expiryMonth: "03",
            expiryYear: "30",
            holderName: nil
        )
        let storedCard = PaymentComponentMock(paymentMethod: paymentMethod)
        let sut = PaymentMethodListComponent(
            context: Dummy.context,
            components: [
                ComponentsSection(header: .init(title: "Stored", style: .init()), components: [storedCard]),
                ComponentsSection(header: .init(title: "Others", style: .init()), components: [regularComponent])
            ]
        )
        setupRootViewController(sut.listViewController)

        let tableView = try XCTUnwrap(sut.listViewController.tableView)
        tableView.layoutIfNeeded()

        func content(in section: Int) throws -> (logo: UIImageView, title: UILabel, text: UIStackView) {
            let cell = try XCTUnwrap(tableView.cellForRow(at: IndexPath(row: 0, section: section)) as? ListCell)
            let itemView = try XCTUnwrap(cell.contentView.subviews.first { $0 is ListItemView } as? ListItemView)
            let stack = try XCTUnwrap(itemView.subviews.first { $0 is UIStackView } as? UIStackView)
            let logo = try XCTUnwrap(stack.arrangedSubviews.first as? UIImageView)
            let text = try XCTUnwrap(stack.arrangedSubviews[1] as? UIStackView)
            let title = try XCTUnwrap(text.arrangedSubviews.first as? UILabel)
            return (logo, title, text)
        }

        let stored = try content(in: 0)
        let regular = try content(in: 1)
        let storedLogo = stored.logo.convert(stored.logo.bounds, to: tableView)
        let regularLogo = regular.logo.convert(regular.logo.bounds, to: tableView)
        let storedTitle = stored.title.convert(stored.title.bounds, to: tableView)
        let regularTitle = regular.title.convert(regular.title.bounds, to: tableView)

        XCTAssertNotNil(tableView.window)
        XCTAssertFalse(stored.text.arrangedSubviews[1].isHidden)
        XCTAssertTrue(regular.text.arrangedSubviews[1].isHidden)
        XCTAssertEqual(storedLogo.minX, regularLogo.minX, accuracy: 0.5)
        XCTAssertEqual(storedTitle.minX, regularTitle.minX, accuracy: 0.5)
        let storedText = stored.text.convert(stored.text.bounds, to: tableView)
        XCTAssertEqual(storedLogo.midY, storedText.midY, accuracy: 0.5)
        XCTAssertGreaterThan(storedLogo.midY - storedTitle.midY, 1)
        XCTAssertEqual(regularLogo.midY, regularTitle.midY, accuracy: 0.5)
    }

    func testDeletionSuccess() throws {
        let section = ComponentsSection(
            header: .init(
                title: "title",
                editingStyle: .delete,
                style: ListSectionHeaderStyle()
            ),
            components: [storedComponent],
            footer: nil
        )
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [section, ComponentsSection(components: [regularComponent])])

        setupRootViewController(sut.listViewController)
        
        let sectionHeader = try XCTUnwrap(sut.listViewController.tableView.headerView(forSection: 0) as? ListHeaderView)
        sectionHeader.trailingButton.sendActions(for: .touchUpInside)
        
        wait(for: .seconds(1))
        
        let allCells = sut.listViewController.tableView.visibleCells
        
        XCTAssertTrue(allCells[0].isEditing)
        XCTAssertFalse(allCells[1].isEditing)
        
        let delegateMock = PaymentMethodListComponentDelegateMock()
        delegateMock.onDidDelete = { paymentMethod, listComponent, completion in
            XCTAssertTrue(listComponent === sut)
            XCTAssertEqual(paymentMethod.identifier, self.method1.identifier)
            completion(true)
        }
        sut.delegate = delegateMock
        
        sut.listViewController.tableView.dataSource?.tableView?(
            sut.listViewController.tableView,
            commit: .delete,
            forRowAt: IndexPath(item: 0, section: 0)
        )
        
        wait(for: .milliseconds(300))
        
        XCTAssertEqual(sut.listViewController.tableView.visibleCells.count, 1)
        XCTAssertEqual(sut.componentSections.count, 1)
        XCTAssertEqual(sut.componentSections.flatMap(\.components).map(\.paymentMethod.name).reduce("") { result, element in result + element }, regularComponent.paymentMethod.name)

    }
    
    func testDeletionFailure() throws {
        let section = ComponentsSection(
            header: .init(
                title: "title",
                editingStyle: .delete,
                style: ListSectionHeaderStyle()
            ),
            components: [storedComponent],
            footer: nil
        )
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [section, ComponentsSection(components: [regularComponent])])

        setupRootViewController(sut.listViewController)
        
        let sectionHeader = try XCTUnwrap(sut.listViewController.tableView.headerView(forSection: 0) as? ListHeaderView)
        sectionHeader.trailingButton.sendActions(for: .touchUpInside)
        
        wait(for: .milliseconds(300))
        
        let allCells = sut.listViewController.tableView.visibleCells
        
        XCTAssertTrue(allCells[0].isEditing)
        XCTAssertFalse(allCells[1].isEditing)
        
        let delegateMock = PaymentMethodListComponentDelegateMock()
        delegateMock.onDidDelete = { paymentMethod, listComponent, completion in
            XCTAssertTrue(listComponent === sut)
            XCTAssertEqual(paymentMethod.identifier, self.method1.identifier)
            completion(false)
        }
        sut.delegate = delegateMock
        
        sut.listViewController.tableView.dataSource?.tableView?(
            sut.listViewController.tableView,
            commit: .delete,
            forRowAt: IndexPath(item: 0, section: 0)
        )
        
        wait(for: .milliseconds(300))
        
        XCTAssertEqual(sut.listViewController.tableView.visibleCells.count, 2)
        XCTAssertEqual(sut.componentSections.count, 2)
        XCTAssertEqual(sut.componentSections.flatMap(\.components).map(\.paymentMethod.name).reduce("") { result, element in result + element }, storedComponent.paymentMethod.name + regularComponent.paymentMethod.name)

    }

    // MARK: - Disclaimer

    private func instantPaymentMethod(type: String, configuration: [String: Any]? = nil) throws -> PaymentMethod {
        var dictionary: [String: Any] = ["type": type, "name": "Name of \(type)"]
        dictionary["configuration"] = configuration
        let paymentMethods = try AdyenCoder.decode(["paymentMethods": [dictionary]]) as PaymentMethods
        return try XCTUnwrap(paymentMethods.regular.first)
    }

    private var disclaimerConfiguration: [String: Any] {
        [
            "disclaimerMessage": "Achtung! Kreditaufnahme kostet Geld. Bitte lesen Sie vor dem Abschluss sorgfältig die %{linkText}.",
            "disclaimerLinkText": "AGB",
            "disclaimerLink": "https://www.adyen.com/terms"
        ]
    }

    func testDisclaimerIsShownForPaymentMethodsThatReturnOne() throws {
        let klarna = try PaymentComponentMock(paymentMethod: instantPaymentMethod(type: "klarna", configuration: disclaimerConfiguration))
        let ideal = try PaymentComponentMock(paymentMethod: instantPaymentMethod(type: "ideal"))
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [ComponentsSection(components: [klarna, ideal])])

        let items = sut.listViewController.sections.flatMap(\.items)
        XCTAssertEqual(
            items[0].disclaimer?.displayText,
            "Achtung! Kreditaufnahme kostet Geld. Bitte lesen Sie vor dem Abschluss sorgfältig die AGB."
        )
        XCTAssertEqual(items[0].disclaimer?.displayLink?.url, URL(string: "https://www.adyen.com/terms"))
        XCTAssertNil(items[1].disclaimer)

        setupRootViewController(sut.listViewController)
        let tableView = try XCTUnwrap(sut.listViewController.tableView)
        tableView.layoutIfNeeded()

        let klarnaCell = try XCTUnwrap(tableView.cellForRow(at: IndexPath(row: 0, section: 0)) as? ListCell)
        let idealCell = try XCTUnwrap(tableView.cellForRow(at: IndexPath(row: 1, section: 0)) as? ListCell)
        let klarnaItemView = try XCTUnwrap(klarnaCell.contentView.subviews.first { $0 is ListItemView } as? ListItemView)
        let idealItemView = try XCTUnwrap(idealCell.contentView.subviews.first { $0 is ListItemView } as? ListItemView)

        XCTAssertFalse(klarnaItemView.disclaimerView.isHidden)
        XCTAssertTrue(idealItemView.disclaimerView.isHidden)

        // The row grows to fit the disclaimer, while rows without one keep their height.
        XCTAssertEqual(idealCell.frame.height, 48, accuracy: 0.5)
        XCTAssertGreaterThan(klarnaCell.frame.height, 60)
        let disclaimerFrame = klarnaItemView.disclaimerView.convert(klarnaItemView.disclaimerView.bounds, to: klarnaCell)
        XCTAssertGreaterThan(disclaimerFrame.height, 20)
        XCTAssertGreaterThanOrEqual(disclaimerFrame.minY, 0)
        XCTAssertLessThanOrEqual(disclaimerFrame.maxY, klarnaCell.bounds.maxY)
    }

    func testSelectingRowWithDisclaimerStillSelectsPaymentMethod() throws {
        let klarna = try PaymentComponentMock(paymentMethod: instantPaymentMethod(type: "klarna", configuration: disclaimerConfiguration))
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [ComponentsSection(components: [klarna])])
        let delegateMock = PaymentMethodListComponentDelegateMock()
        var selectedComponents: [PaymentComponent] = []
        delegateMock.onDidSelect = { component, _ in selectedComponents.append(component) }
        sut.delegate = delegateMock

        setupRootViewController(sut.listViewController)
        let tableView = try XCTUnwrap(sut.listViewController.tableView)
        tableView.layoutIfNeeded()

        // A touch on the disclaimer text outside of the link ends up on the cell, not on the disclaimer.
        let cell = try XCTUnwrap(tableView.cellForRow(at: IndexPath(row: 0, section: 0)) as? ListCell)
        let itemView = try XCTUnwrap(cell.contentView.subviews.first { $0 is ListItemView } as? ListItemView)
        let disclaimerView = itemView.disclaimerView
        let textPoint = disclaimerView.convert(CGPoint(x: 1, y: 4), to: tableView)
        let hitView = try XCTUnwrap(tableView.hitTest(textPoint, with: nil))
        XCTAssertFalse(hitView === disclaimerView)
        XCTAssertTrue(hitView.isDescendant(of: cell))

        tableView.delegate?.tableView?(tableView, didSelectRowAt: IndexPath(row: 0, section: 0))
        XCTAssertEqual(selectedComponents.count, 1)
        XCTAssertTrue(selectedComponents.first === klarna)
        XCTAssertNil(sut.listViewController.presentedViewController)
    }

    func testDisclaimerLinkOpensInSafariViewController() throws {
        let klarna = try PaymentComponentMock(paymentMethod: instantPaymentMethod(type: "klarna", configuration: disclaimerConfiguration))
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [ComponentsSection(components: [klarna])])
        let delegateMock = PaymentMethodListComponentDelegateMock()
        delegateMock.onDidSelect = { _, _ in XCTFail("Opening the link must not select the payment method") }
        sut.delegate = delegateMock

        setupRootViewController(sut.listViewController)

        let item = try XCTUnwrap(sut.listViewController.sections.first?.items.first)
        let url = try XCTUnwrap(item.disclaimer?.displayLink?.url)
        item.disclaimerLinkHandler?(url)

        wait(until: { sut.listViewController.presentedViewController is SFSafariViewController }, timeout: 5)

        let dismissExpectation = expectation(description: "Safari view controller dismissed")
        sut.listViewController.dismiss(animated: false) { dismissExpectation.fulfill() }
        wait(for: [dismissExpectation], timeout: 5)
    }

    func testDisclaimerLinkWithUnsupportedSchemeIsNotOpened() throws {
        let sut = PaymentMethodListComponent(context: Dummy.context, components: [ComponentsSection(components: [regularComponent])])
        setupRootViewController(sut.listViewController)

        try ["tel:+31201234567", "myapp://terms", "file:///etc/hosts"].forEach {
            try sut.presentDisclaimerLink(XCTUnwrap(URL(string: $0)))
        }

        wait(for: .milliseconds(300))
        XCTAssertNil(sut.listViewController.presentedViewController)
    }

    func testDropInShowsDisclaimerInAdvancedFlow() throws {
        let paymentMethods = try AdyenCoder.decode([
            "paymentMethods": [
                ["type": "klarna", "name": "Klarna", "configuration": disclaimerConfiguration],
                ["type": "paypal", "name": "PayPal"]
            ]
        ]) as PaymentMethods

        let dropIn = DropInComponent(paymentMethods: paymentMethods, context: Dummy.context, configuration: .init())
        let listComponent = try XCTUnwrap(dropIn.rootComponent as? PaymentMethodListComponent)
        let items = listComponent.listViewController.sections.flatMap(\.items)

        XCTAssertEqual(items.map(\.title), ["Klarna", "PayPal"])
        XCTAssertEqual(
            items[0].disclaimer?.displayText,
            "Achtung! Kreditaufnahme kostet Geld. Bitte lesen Sie vor dem Abschluss sorgfältig die AGB."
        )
        XCTAssertNotNil(items[0].disclaimer?.displayLink)
        XCTAssertNil(items[1].disclaimer)
    }

    func testDisclaimerIsNotShownForStoredPaymentMethods() throws {
        let paymentMethods = try AdyenCoder.decode([
            "paymentMethods": [
                ["type": "klarna", "name": "Klarna", "configuration": disclaimerConfiguration]
            ],
            "storedPaymentMethods": [
                storedCreditCardDictionary.merging(["configuration": disclaimerConfiguration]) { $1 }
            ]
        ]) as PaymentMethods
        let storedCard = try XCTUnwrap(paymentMethods.stored.first)
        XCTAssertNotNil(storedCard.disclaimer, "The disclaimer is still available on the payment method")

        let stored = PaymentComponentMock(paymentMethod: storedCard)
        let klarna = try PaymentComponentMock(paymentMethod: XCTUnwrap(paymentMethods.regular.first))
        let sut = PaymentMethodListComponent(
            context: Dummy.context,
            components: [ComponentsSection(components: [stored]), ComponentsSection(components: [klarna])]
        )

        let items = sut.listViewController.sections.flatMap(\.items)
        XCTAssertNil(items[0].disclaimer)
        XCTAssertNotNil(items[1].disclaimer)
    }
}
