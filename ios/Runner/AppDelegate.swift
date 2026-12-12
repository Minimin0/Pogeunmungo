import Flutter
import Security
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var authStorageChannel: FlutterMethodChannel?
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "pogeunmungo/auth_keychain",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    authStorageChannel = channel
    channel.setMethodCallHandler { call, result in
      guard let arguments = call.arguments as? [String: Any] else {
        result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
        return
      }
      if call.method == "clearLegacy" {
        guard let keys = arguments["keys"] as? [String] else {
          result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
          return
        }
        for key in keys {
          UserDefaults.standard.removeObject(forKey: key)
          UserDefaults.standard.removeObject(forKey: "flutter." + key)
        }
        result(nil)
        return
      }
      guard let account = arguments["account"] as? String, !account.isEmpty else {
        result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
        return
      }
      let service = (Bundle.main.bundleIdentifier ?? "pogeunmungo") + ".auth"
      let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: service,
        kSecAttrAccount as String: account,
      ]
      var status: OSStatus
      switch call.method {
      case "read":
        var item: CFTypeRef?
        var readQuery = query
        readQuery[kSecReturnData as String] = true
        readQuery[kSecMatchLimit as String] = kSecMatchLimitOne
        status = SecItemCopyMatching(readQuery as CFDictionary, &item)
        if status == errSecItemNotFound {
          result(nil)
          return
        }
        if status == errSecSuccess, let data = item as? Data,
           let value = String(data: data, encoding: .utf8) {
          result(value)
          return
        }
      case "write":
        guard let value = arguments["value"] as? String,
              let data = value.data(using: .utf8) else {
          result(FlutterError(code: "invalid_arguments", message: nil, details: nil))
          return
        }
        status = SecItemUpdate(query as CFDictionary,
                               [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
          var newItem = query
          newItem[kSecValueData as String] = data
          newItem[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
          status = SecItemAdd(newItem as CFDictionary, nil)
        }
        if status == errSecSuccess {
          result(nil)
          return
        }
      case "delete":
        status = SecItemDelete(query as CFDictionary)
        if status == errSecSuccess || status == errSecItemNotFound {
          result(nil)
          return
        }
      default:
        result(FlutterMethodNotImplemented)
        return
      }
      result(FlutterError(code: "keychain_failure", message: nil, details: status))
    }
  }
}
