import WebKit
import Network
import CFNetwork
import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private func applyOpaqueWindowAppearance() {
    // 恢复系统默认的不透明窗口背景
    self.isOpaque = true
    self.backgroundColor = .windowBackgroundColor

    // 正常显示标题栏时禁用透明效果
    if self.titleVisibility == .visible {
      self.titlebarAppearsTransparent = false
      self.styleMask.remove(.fullSizeContentView)
    }
  }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController.init()
    // 先不显示窗口
    self.isReleasedWhenClosed = false
    self.contentViewController = flutterViewController
    self.setFrame(self.frame, display: true)

    applyOpaqueWindowAppearance()

    RegisterGeneratedPlugins(registry: flutterViewController)

    FlutterMethodChannel(name: "PiliNaraFuture/networkProxy", binaryMessenger: flutterViewController.engine.binaryMessenger)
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
    // 监听首帧渲染完成再显示窗口
    NotificationCenter.default.addObserver(
      forName: NSNotification.Name("io.flutter.embedding.engine.firstFrame"),
      object: flutterViewController.engine, queue: .main
    ) { [weak self] _ in
      guard let self else { return }
      // window_manager 配置完成后恢复不透明样式
      self.applyOpaqueWindowAppearance()
      self.makeKeyAndOrderFront(nil)
      NSApp.activate(ignoringOtherApps: true)
    }
    // 不在这里调用 makeKeyAndOrderFront
    super.awakeFromNib()
  }
}
