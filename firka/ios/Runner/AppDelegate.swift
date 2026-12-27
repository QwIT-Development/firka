import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // iOS drops notifications posted while the app is open without a delegate
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "firka.app/main",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "set_icon":
        let args = call.arguments as? [String: Any]
        self?.setIcon(args?["icon"] as? String, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// A nil name switches back to the primary AppIcon.
  private func setIcon(_ name: String?, result: @escaping FlutterResult) {
    UIApplication.shared.setAlternateIconName(name) { error in
      DispatchQueue.main.async {
        if let error {
          result(FlutterError(code: "set_icon", message: error.localizedDescription, details: nil))
        } else {
          result(true)
        }
      }
    }
  }
}
