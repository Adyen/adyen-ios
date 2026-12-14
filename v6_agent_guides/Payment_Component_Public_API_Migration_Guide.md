# Integrating Payment Components with AdyenCheckout

This internal guide explains how to migrate or add a payment component using the v6 public API pattern. Use ACH Direct Debit as the full reference; adapt its behavior rather than copying placeholder types.

## Overview

Integrators select an entry from `checkout.paymentMethods.regular` or `.stored`, check `checkout.isPaymentMethodAvailable(for:)`, and call `try checkout.createPaymentComponent(for:)`. These APIs accept `any PaymentMethod`, not decoded SDK models. Creation returns `CheckoutPaymentComponent`.

```text
Checkout.createPaymentComponent(for: any PaymentMethod)
    │
    └── CheckoutCore: modelLookup[paymentMethod.id]
            │
            └── CheckoutComponentBuilder.build(for:...)
                    │
                    ├── Regular/stored model dispatch
                    ├── resolveConfiguration
                    │     ├── Integrator configuration or factory default
                    │     ├── applying(sessionConfiguration), when present
                    │     ├── Checkout theme and resolved localization parameters
                    │     └── applying(policy)
                    └── factory.create(with:context:configuration:callbacks:)
                            → PaymentComponent
                            → CheckoutCore sets delegate and wraps it
```

`CheckoutConfiguration` stores component configurations as `[CheckoutComponentType: CheckoutComponentConfiguration]`. Model lookup is by id only, allowing separate entries with the same payment method type.

**References:** `AdyenCheckout/Flows/Checkout+Payment.swift`, `AdyenCheckout/Core/CheckoutCore.swift`, `AdyenCheckout/Component/CheckoutComponentBuilder.swift`.

---

## Access Level Strategy

**Components and factories are `package`; standalone configurations are `public` when integrators need to configure them.**

- Use `package` for cross-module implementation APIs and configuration requirements.
- Keep configuration properties non-public; expose integrator settings through public builder methods.
- Prefer `package` over `@_spi(AdyenInternal)` where safe. Remove obsolete SPI attributes from members and conformances.
- Use plain imports for package APIs. When a symbol still requires SPI, narrow the import to that symbol. ACH currently uses:

```swift
import Adyen
import AdyenUI
@_spi(AdyenInternal) import class AdyenUI.FormViewController
```

The ACH component is an `@MainActor package final class`. Its configuration also conforms to the package protocol `AnyPersonalInformationConfiguration`.

---

## Part 1: Main Codebase Changes

### Step 1: Create a Standalone Public Configuration

Name the type without "Component": `ACHDirectDebitConfiguration`, not a nested component configuration. Put it in its own file.

The `public init` takes only values with no sensible default. ACH has `public init()`; Apple Pay requires `public init(paymentRequest: PKPaymentRequest) throws`. Do not assume every configuration can have a no-argument initializer.

**References:** `AdyenComponents/ACH Direct Debit/ACHDirectDebitConfiguration.swift`, `AdyenComponents/Apple Pay/ApplePayConfiguration.swift`.

### Step 2: Conform to PaymentComponentConfiguration

`PaymentComponentConfiguration` is a package protocol in `AdyenUI/CheckoutConfiguration/CheckoutConfigurable.swift`. It inherits `CheckoutComponentConfiguration` and requires:

- `componentType: CheckoutComponentType { get }`
- `theme: CheckoutTheme { get set }`
- `localizationParameters: LocalizationParameters? { get set }`
- `localizationProvider: (any CheckoutLocalizationProvider)? { get set }`
- `showsSubmitButton: Bool { get set }`
- `validate(_ callbacks: AdditionalCallbacksStore) throws`
- `applying(_ session: SessionComponentConfiguration) -> Self`

Provide package-access properties for these requirements. ACH uses `package let componentType: CheckoutComponentType = .payment(.achDirectDebit)` and package mutable runtime settings.

The default `validate(_:)` does nothing; override it when configuration requires additional callbacks. The default `applying(_:)` returns `self`; override it for session-owned settings. ACH applies `session.showStorePaymentMethod` through `showStorePaymentMethod(_:)`.

Public builder methods return `Self` and document the parameter and return value. For example, this existing ACH method belongs in its configuration extension:

```swift
/// Sets whether the billing address should be displayed.
/// - Parameter showBillingAddress: A Boolean value indicating whether to show the billing address.
/// - Returns: A modified configuration with the updated setting.
public func showBillingAddress(_ showBillingAddress: Bool) -> Self {
    var config = self
    config.showBillingAddress = showBillingAddress
    return config
}
```

Do not add a per-component `localizationParameters(_:)` or `showsSubmitButton(_:)` public builder:

- Integrators use `CheckoutConfiguration.localizationProvider(_:)`. During creation, the builder assigns resolved runtime localization parameters, merging existing parameters with the checkout-wide provider when one exists. It does not use the component's `localizationProvider` as an override source.
- `ComponentBuildPolicy` overwrites `showsSubmitButton`. `.components(configuration)` follows `CheckoutConfiguration.showsSubmitButton(_:)`; `.dropIn` forces `true`.

Methods with no public configuration use package `BasicComponentConfiguration`, as BLIK does. See `AdyenUI/Components/Base/BasicComponentConfiguration.swift` and `AdyenComponents/BLIK/BLIKComponentFactory.swift`.

### Step 3: Create a Package Component and Factory

Keep the component package-access and pass its resolved configuration to its UI. The factory conforms to `PaymentComponentFactory` in `Adyen/Core/Components/ComponentFactory.swift`.

Use `@MainActor package struct` with plain `import Adyen`. The existing ACH factory establishes the concrete types:

```swift
@MainActor
package struct ACHDirectDebitComponentFactory: PaymentComponentFactory {
    package typealias Configuration = ACHDirectDebitConfiguration
    package typealias Method = ACHDirectDebitPaymentMethodModel
    package typealias Component = ACHDirectDebitComponent

    package init() {}

    package func create(
        with paymentMethod: ACHDirectDebitPaymentMethodModel,
        context: AdyenContext,
        configuration: ACHDirectDebitConfiguration,
        callbacks _: Never?
    ) -> ACHDirectDebitComponent {
        ACHDirectDebitComponent(
            paymentMethod: paymentMethod,
            context: context,
            configuration: configuration
        )
    }

    package func defaultConfiguration() -> ACHDirectDebitConfiguration {
        ACHDirectDebitConfiguration()
    }

    package func isAvailable(for _: Method, configuration _: Configuration) -> Bool {
        true
    }
}
```

The protocol requires `create(with:context:configuration:callbacks:) throws -> Component` and `defaultConfiguration() throws -> Configuration`; nonthrowing implementations such as ACH satisfy them. Apple Pay's default throws because required configuration must be supplied.

Every factory explicitly implements synchronous, side-effect-free `isAvailable(for:configuration:) -> Bool`. If it can return `false`, creation must enforce the same prerequisites: availability is only a snapshot and callers can skip the check.

`associatedtype Callbacks = Never` is the default. Factories with callbacks declare their callback type. The default `callbacks(from:)` selects the last matching entry from `AdditionalCallbacksStore`; override only when combining callback types.

**References:** `AdyenComponents/ACH Direct Debit/ACHDirectDebitComponentFactory.swift`, `AdyenComponents/Apple Pay/ApplePayComponentFactory.swift`.

### Step 4: Register Both Builder Switches

In `AdyenCheckout/Component/CheckoutComponentBuilder.swift`, add the regular model case to `private buildRegular(for:...)` in the correct per-module `#if canImport` block. The existing ACH creation case calls:

```swift
return try createComponent(
    using: ACHDirectDebitComponentFactory(),
    paymentMethod: achPaymentMethod,
    configuration: configuration,
    policy: policy,
    sessionConfiguration: sessionConfiguration,
    additionalCallbacks: additionalCallbacks,
    context: context
)
```

Also register the factory in `isAvailable(for:configuration:)`. **Keep the `buildRegular(for:...)` and `isAvailable(for:configuration:)` switches in sync.** Add the model family to the dispatch parity test in `Tests/UnitTests/AdyenCheckout/CheckoutComponentBuilderAvailabilityTests.swift`.

The package `build(for:...)` entry point routes regular models to `private buildRegular(for:...)` and stored models to `private buildStored(for:...)`; both helpers are throwing. The stored path does not forward `additionalCallbacks`. Stored methods use a separate switch: stored cards use `StoredCardComponentFactory`; other stored models use `StoredPaymentMethodComponent`. Stored methods always report available in this builder.

Availability resolves the supplied configuration or factory default only. Session, theme, localization, and build policy are applied during creation, not availability.

Drop-in already uses this same builder with `policy: .dropIn` in `AdyenCheckout/Core/CheckoutCore+DropIn.swift`. No per-component Drop-in assembly step is needed.

### Step 5: Pass Theme and Localization to the Form

ACH creates its form with:

```swift
let formViewController = FormViewController(
    scrollEnabled: configuration.showsSubmitButton,
    localizationParameters: configuration.localizationParameters,
    theme: configuration.theme
)
```

Pass the theme to nested themed UI too, as ACH does for `FormAddressPickerItem`. Use `ViewIdentifierBuilder` for form item and view accessibility identifiers.

**Reference:** `AdyenComponents/ACH Direct Debit/ACHDirectDebitComponent.swift`.

### Step 6: Internal and Public Configuration Usage

Internal SDK code can set package properties directly. Public builder methods are the integrator API, not a requirement for internal assignment.

```swift
let configuration = ACHDirectDebitConfiguration()
    .showBillingAddress(false)
    .showStorePaymentMethod(true)
```

Checkout-wide settings remain on `CheckoutConfiguration`, not on component-specific public builders.

### Step 7: Decide Whether a Dedicated Public Payment Method Is Needed

`PaymentMethod` in `AdyenCheckout/PaymentMethods/PaymentMethod.swift` exposes `id`, `type`, and `name`; `RegularPaymentMethod` and `StoredPaymentMethod` distinguish the lists.

`PaymentMethodMapper` in `AdyenCheckout/PaymentMethods/PaymentMethodMapper.swift` maps unmatched regular models to `GenericPaymentMethod` and unmatched stored models to `GenericStoredPaymentMethod`. A new non-card model therefore does not automatically need a new public payment method type.

Add a dedicated public type only when integrators need extra fields. Update the mapper case, `Tests/UnitTests/AdyenCheckout/PaymentMethodMapperTests.swift`, and `MIGRATION.md` in the same change. Keep decoded `*PaymentMethodModel` types package-only in the internal creation flow; integrations use `Checkout.paymentMethods` and the public `PaymentMethod` types instead.

---

## Part 2: Testing

### Unit Tests for the Factory

Use `Tests/UnitTests/AdyenCheckout/Component Factory Tests/ACHDirectDebitComponentFactoryTests.swift` as the reference. New factory tests use `@MainActor final class` and plain `@testable import Adyen`, `AdyenComponents`, and `AdyenUI` as needed.

Decode representative API models with `AdyenCoder.decode`, as the ACH factory tests do. Pass `callbacks: nil` when creating through a no-callback factory. Cover default configuration, supplied settings, theme propagation, and availability prerequisites.

### Unit Tests for CheckoutComponentBuilder

Use the ACH sections of `Tests/UnitTests/AdyenCheckout/CheckoutComponentBuilderTests.swift`. Its private `makeCheckoutConfiguration(configurations:)` helper constructs the internal configuration with `apiContext`, `analyticsApiContext`, and `analyticsConfiguration`; there is no `CheckoutConfiguration(context:)` initializer.

The build call requires `try`, a policy, and a context:

```swift
let component = try CheckoutComponentBuilder.build(
    for: paymentMethod,
    configuration: checkoutConfiguration,
    policy: .components(checkoutConfiguration),
    context: context
)
```

Verify component-specific settings and checkout-wide overrides separately. A component-level `showsSubmitButton = false` is not preserved when the policy says `true`. Cover `.components(configuration)`, `.dropIn`, and session overrides where applicable. Update availability parity and failure cases alongside creation tests.

---

## Part 3: CheckoutTheme Testing

### Theme Propagation Tests

Construct a real theme with `CheckoutTheme(colors: CheckoutColors(primary: .systemPink))`. Verify the checkout theme reaches the component configuration through the builder, then test the rendered UI.

### UI Integration Tests with Shared Helpers

Do not recreate helpers. Reuse:

- `Tests/Common/Helpers/TestTheme.swift`: `TestTheme.distinctive()`, `expectedTextFieldStyle`, and `expectedButtonStyle`.
- `Tests/Common/Helpers/FormViewExtractor.swift`: throwing `assertTextFieldsUseTheme(_:style:file:line:)` and `assertButtonUsesTheme(_:style:file:line:)`.

Follow `test_formItems_withCustomTheme_shouldApplyThemeStyling` in `Tests/IntegrationTests/Components Tests/ACH Direct Debit/ACHDirectDebitComponentTests.swift`. It sets the configuration theme, presents the component using `setupRootViewController`, and uses `try` for both assertions with identifiers rooted at `AdyenComponents.ACHDirectDebitComponent`.

The text-field helper checks title/text colors and fonts, background color, and corner radius. The actual `AdyenTextFieldStyle` property is `backgroundColor`; `containerColor` is the helper's expected-value field. Text-field corner radius is not theme-customisable; the helper expects the fixed default. The button helper checks background color, text color, and corner radius. `TestTheme` also supplies test-only theme extensions; do not present those as public integrator builders.

---

## Checklist

### Main Codebase
- [ ] Standalone public configuration named without "Component", when needed
- [ ] Payment configuration conforms to `PaymentComponentConfiguration`
- [ ] Non-public properties and minimal `public init` with only required values
- [ ] Public builders return `Self` with parameter and return documentation
- [ ] Localization, submit-button policy, callbacks, and session settings follow the shared flow
- [ ] Package component and `@MainActor package` factory
- [ ] Both regular builder switches and availability parity test updated
- [ ] Theme reaches forms and nested themed UI
- [ ] Dedicated public payment method type and mapper changes only if extra fields are needed
- [ ] `MIGRATION.md` updated for any public API change
- [ ] Public docs are concise and integrator-facing
- [ ] Extensible public values use `RawRepresentable` structs rather than enums
- [ ] Explicit access control; prefer `package` over SPI and narrow necessary SPI imports
- [ ] Accessibility identifiers use `ViewIdentifierBuilder`
- [ ] Layout values live in a private `Constants` or `Layout` enum; no SDK SwiftUI previews

### Testing and Review
- [ ] Factory behavior and availability prerequisites covered
- [ ] Builder policy, configuration, session, and theme propagation covered
- [ ] UI theme assertions reuse shared helpers with `try`
- [ ] New tests follow `test_<subject>_<condition>_<expectedBehavior>` from `TESTING.md`
- [ ] Run relevant tests and SwiftLint
- [ ] Run SwiftFormat on edited Swift files and verify the diff
- [ ] Run the `ios-review` skill before handing off

---

## References

- **Repository conventions:** `AGENTS.md`, `TESTING.md`, `MIGRATION.md`
- **ACH Configuration:** `AdyenComponents/ACH Direct Debit/ACHDirectDebitConfiguration.swift`
- **ACH Component:** `AdyenComponents/ACH Direct Debit/ACHDirectDebitComponent.swift`
- **ACH Factory:** `AdyenComponents/ACH Direct Debit/ACHDirectDebitComponentFactory.swift`
- **ACH Factory Tests:** `Tests/UnitTests/AdyenCheckout/Component Factory Tests/ACHDirectDebitComponentFactoryTests.swift`
- **ACH UI Tests:** `Tests/IntegrationTests/Components Tests/ACH Direct Debit/ACHDirectDebitComponentTests.swift`
- **Configuration Protocols:** `AdyenUI/CheckoutConfiguration/CheckoutConfigurable.swift`
- **Factory Protocol:** `Adyen/Core/Components/ComponentFactory.swift`
- **Builder and Policy:** `AdyenCheckout/Component/CheckoutComponentBuilder.swift`, `AdyenCheckout/Component/ComponentBuildPolicy.swift`
- **Builder Tests:** `Tests/UnitTests/AdyenCheckout/CheckoutComponentBuilderTests.swift`, `Tests/UnitTests/AdyenCheckout/CheckoutComponentBuilderAvailabilityTests.swift`
- **Public Payment Methods:** `AdyenCheckout/PaymentMethods/PaymentMethod.swift`, `AdyenCheckout/PaymentMethods/PaymentMethodMapper.swift`
- **Mapper Tests:** `Tests/UnitTests/AdyenCheckout/PaymentMethodMapperTests.swift`
- **Test Helpers:** `Tests/Common/Helpers/TestTheme.swift`, `Tests/Common/Helpers/FormViewExtractor.swift`
