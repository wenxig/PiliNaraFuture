#include "flutter_window.h"

#include <optional>
#include <sstream>
#include <winhttp.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include "utils.h"

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());

  flutter::MethodChannel<flutter::EncodableValue> proxy_channel(
      flutter_controller_->engine()->messenger(), "PiliNaraFuture/networkProxy",
      &flutter::StandardMethodCodec::GetInstance());
  proxy_channel.SetMethodCallHandler([](const auto& call, auto result) {
    if (call.method_name() != "read") {
      result->NotImplemented();
      return;
    }
    using Value = flutter::EncodableValue;
    flutter::EncodableMap values;
    WINHTTP_CURRENT_USER_IE_PROXY_CONFIG config{};
    if (WinHttpGetIEProxyConfigForCurrentUser(&config)) {
      if (config.lpszProxy) {
        std::istringstream proxies(Utf8FromUtf16(config.lpszProxy));
        std::string entry;
        while (std::getline(proxies, entry, ';')) {
          auto pos = entry.find('=');
          if (pos == std::string::npos) {
            values[Value("http")] = values[Value("https")] = Value(entry);
          } else {
            values[Value(entry.substr(0, pos))] = Value(entry.substr(pos + 1));
          }
        }
        if (config.lpszProxyBypass) {
          values[Value("bypass")] = Value(Utf8FromUtf16(config.lpszProxyBypass));
        }
      }
      GlobalFree(config.lpszAutoConfigUrl);
      GlobalFree(config.lpszProxy);
      GlobalFree(config.lpszProxyBypass);
    }
    result->Success(Value(values));
  });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // flutter_controller_->engine()->SetNextFrameCallback([&]() {
  //   this->Show();
  // });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
