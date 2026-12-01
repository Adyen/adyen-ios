//
// Copyright (c) 2020 Adyen N.V.
//
// This file is open source and available under the MIT license. See the LICENSE file for more info.
//

import AdyenActions
@_spi(AdyenInternal) import Adyen
import Foundation

#if !targetEnvironment(simulator) && canImport(AdyenWeChatPayInternal)

    import AdyenWeChatPayInternal

    /// Action component to handle WeChat Pay SDK action.
    @MainActor
    package final class WeChatPaySDKActionComponent: NSObject,
        AnyWeChatPaySDKActionComponent,
        ActionComponent,
        Component,
        AdyenContextAware,
        DeviceDependent,
        APIContextInitializable {

        private static let universalLink = "https://www.adyen.com/"

        package var context: AdyenContext
    
        package weak var delegate: ActionComponentDelegate?
    
        private var currentlyHandledAction: WeChatPaySDKAction?
        
        /// Initializes a new instance of `WeChatPaySDKActionComponent`
        ///
        /// - Parameter context: The context object.
        package init(context: AdyenContext) {
            self.context = context
        }
    
        package func handle(_ action: WeChatPaySDKAction) {
            guard Self.isDeviceSupported() else {
                delegate?.didFail(with: ComponentError.paymentMethodNotSupported, from: self)
                return
            }

            assert(Thread.isMainThread, "present(actionData:) must be called on the main thread.")
            assert(currentlyHandledAction == nil, """
              Warning: There was a WeChatPaySDKAction already in progress.
             Handling multiple WeChatPaySDKAction's in parallel is not supported.
            """)
        
            Analytics.sendEvent(
                component: PaymentMethodType.weChatPaySDK.rawValue,
                flavor: _isDropIn ? .dropin : .components,
                context: context.apiContext
            )
        
            currentlyHandledAction = action
        
            RedirectListener.registerForURL { url in
                WXApi.handleOpen(url, delegate: self)
            }
        
            WXApi.registerApp(action.sdkData.appIdentifier, universalLink: WeChatPaySDKActionComponent.universalLink)
            WXApi.send(PayReq(actionData: action.sdkData))
        }
    
        /// Checks if the current device supports WeChat Pay.
        package static func isDeviceSupported() -> Bool {
            assertWeChatPayAppSchemeConfigured()
            WXApi.registerApp("", universalLink: WeChatPaySDKActionComponent.universalLink)
            return WXApi.isWXAppInstalled() && WXApi.isWXAppSupport()
        }
    
        private static func assertWeChatPayAppSchemeConfigured() {
            guard Bundle.main.adyen.isSchemeConfigured("weixin") else {
                return AdyenAssertion.assertionFailure(message: """
                You need to ensure that "weixin", "weixinULAPI" and "weixinURLParamsAPI" are configured 
                in the first 50 LSApplicationQueriesSchemes in your Info.plist.
                """)
            }
        }

    }

    extension WeChatPaySDKActionComponent {

        package func onResp(_ resp: BaseResp) {
            guard let currentlyHandledAction else {
                return AdyenAssertion.assertionFailure(message: "no WeChatPaySDKAction were handled")
            }
            let additionalData = WeChatPayAdditionalDetails(resultCode: String(resp.errCode))
            let actionData = ActionComponentData(details: additionalData, paymentData: currentlyHandledAction.paymentData)
            delegate?.didProvide(actionData, from: self)
            self.currentlyHandledAction = nil
        }
    
    }

    #if compiler(>=6.2)
        extension WeChatPaySDKActionComponent: @MainActor WXApiDelegate {}
    #else
        extension WeChatPaySDKActionComponent: WXApiDelegate {}
    #endif

    private extension PayReq {
        
        convenience init(actionData: WeChatPaySDKData) {
            self.init()
        
            openID = actionData.appIdentifier
            partnerId = actionData.partnerIdentifier
            prepayId = actionData.prepayIdentifier
            timeStamp = UInt32(actionData.timestamp)!
            package = actionData.package
            nonceStr = actionData.nonce
            sign = actionData.signature
        }
    }
#else

    /// Action component to handle WeChat Pay SDK action.
    @MainActor
    package final class WeChatPaySDKActionComponent: NSObject,
        AnyWeChatPaySDKActionComponent,
        ActionComponent,
        Component,
        AdyenContextAware,
        DeviceDependent,
        APIContextInitializable {

        package let context: AdyenContext

        package weak var delegate: ActionComponentDelegate?

        /// Initializes a new instance of `WeChatPaySDKActionComponent`
        ///
        /// - Parameter context: The context object.
        package init(context: AdyenContext) {
            self.context = context
        }

        package func handle(_ action: WeChatPaySDKAction) {
            AdyenAssertion.assertionFailure(message: "WeChatPaySDKActionComponent can only work on a real device.")
        }

        /// Checks if the current device supports WeChat Pay.
        package static func isDeviceSupported() -> Bool {
            false
        }

    }

#endif
