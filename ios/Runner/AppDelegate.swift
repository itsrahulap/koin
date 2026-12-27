import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private var pending: FlutterResult?
  private var draft: URL?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    FlutterMethodChannel(name: "koin/files", binaryMessenger: engineBridge.applicationRegistrar.messenger()).setMethodCallHandler { [weak self] call, result in
      guard call.method == "save" else { return result(FlutterMethodNotImplemented) }
      self?.save(call.arguments, result)
    }
  }

  private func save(_ arguments: Any?, _ result: @escaping FlutterResult) {
    let root = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }.first { $0.isKeyWindow }?.rootViewController
    guard pending == nil, let root, let args = arguments as? [String: Any], let name = args["name"] as? String, let content = args["content"] as? String else {
      return result(FlutterError(code: "busy", message: nil, details: nil))
    }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
    do {
      try content.write(to: url, atomically: true, encoding: .utf8)
    } catch {
      return result(FlutterError(code: "write", message: error.localizedDescription, details: nil))
    }
    pending = result
    draft = url
    let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
    picker.delegate = self
    root.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finish(true)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(false)
  }

  private func finish(_ saved: Bool) {
    pending?(saved)
    pending = nil
    if let draft { try? FileManager.default.removeItem(at: draft) }
    draft = nil
  }
}
