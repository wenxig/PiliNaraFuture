import WebKit
import Network
import CFNetwork
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    application.applicationSupportsShakeToEdit = false // Disable shake to undo
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    FlutterMethodChannel(name: "PiliNaraFuture/networkProxy", binaryMessenger: engineBridge.applicationRegistrar.messenger())
      .setMethodCallHandler { call, result in
        if call.method == "webView" {
          if #available(iOS 17, macOS 14, *) {
            var proxies = [ProxyConfiguration]()
            if let args = call.arguments as? [String: Any],
               let host = args["host"] as? String,
               let number = args["port"] as? UInt16,
               let port = NWEndpoint.Port(rawValue: number) {
              let endpoint = NWEndpoint.hostPort(host: .init(host), port: port)
              var proxy = args["scheme"] as? String == "socks5"
                ? ProxyConfiguration(socksv5Proxy: endpoint)
                : ProxyConfiguration(httpCONNECTProxy: endpoint)
              proxy.allowFailover = false
              proxy.excludedDomains = args["bypass"] as? [String] ?? []
              if let user = args["username"] as? String, let password = args["password"] as? String {
                proxy.applyCredential(username: user, password: password)
              }
              proxies.append(proxy)
            }
            WKWebsiteDataStore.default().proxyConfigurations = proxies
          }
          result(nil)
          return
        }
        guard call.method == "read" else { result(FlutterMethodNotImplemented); return }
        var values = [String: String]()
        if let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any] {
          for key in ["HTTP", "HTTPS"] {
            if (settings[key + "Enable"] as? NSNumber)?.boolValue == true,
               let host = settings[key + "Proxy"] as? String,
               let port = settings[key + "Port"] as? Int {
              values[key.lowercased()] = host.contains(":") ? "[\(host)]:\(port)" : "\(host):\(port)"
            }
          }
          #if os(iOS)
          if values["https"] == nil { values["https"] = values["http"] }
          #endif
          if !values.isEmpty {
            var bypass = settings["ExceptionsList"] as? [String] ?? []
            if (settings["ExcludeSimpleHostnames"] as? NSNumber)?.boolValue == true {
              bypass.append("<local>")
            }
            values["bypass"] = bypass.joined(separator: ",")
          }
        }
        result(values)
      }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PipPlugin") {
      PipPlugin.register(with: registrar)
    }
  }
}
