import Flutter
import UIKit
import UserNotifications
import flutter_local_notifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var importChannel: FlutterMethodChannel?
  private var inbox: URL? {
    (FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.example.flutterflashcard.import") ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first)?.appendingPathComponent("Imports", isDirectory: true)
  }

  override func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
    guard url.isFileURL, url.pathExtension.lowercased() == "txt" else {
      return super.application(app, open: url, options: options)
    }
    let access = url.startAccessingSecurityScopedResource()
    defer { if access { url.stopAccessingSecurityScopedResource() } }
    do {
      guard let directory = inbox else { return false }
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      let data = try Data(contentsOf: url)
      guard data.count <= 10 * 1024 * 1024 else { return false }
      let content = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .utf16)
      guard let text = content else { return false }
      let payload: [String: String] = ["name": url.deletingPathExtension().lastPathComponent, "content": text]
      try JSONSerialization.data(withJSONObject: payload).write(to: directory.appendingPathComponent(UUID().uuidString + ".json"), options: .atomic)
      importChannel?.invokeMethod("pendingImport", arguments: nil)
      return true
    } catch { return false }
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    GeneratedPluginRegistrant.register(with: self)
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    if let controller = window?.rootViewController as? FlutterViewController {
      importChannel = FlutterMethodChannel(name: "flashcards/txt_import", binaryMessenger: controller.binaryMessenger)
      importChannel?.setMethodCallHandler { [weak self] call, reply in
        guard let directory = self?.inbox else { reply(FlutterError(code: "APP_GROUP", message: "App Groups ch?a ???c k?/c?p quy?n", details: nil)); return }
        do {
          if call.method == "nextImport" {
            let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
            guard let file = files.filter({ $0.pathExtension == "json" }).sorted(by: { $0.lastPathComponent < $1.lastPathComponent }).first else { reply(nil); return }
            var payload = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as! [String: Any]
            payload["id"] = file.lastPathComponent
            reply(payload)
          } else if call.method == "ackImport", let id = call.arguments as? String, id == URL(fileURLWithPath: id).lastPathComponent {
            try FileManager.default.removeItem(at: directory.appendingPathComponent(id)); reply(nil)
          } else { reply(FlutterMethodNotImplemented) }
        } catch { reply(FlutterError(code: "IMPORT", message: error.localizedDescription, details: nil)) }
      }
    }
    if let url = launchOptions?[.url] as? URL, url.isFileURL {
      _ = self.application(application, open: url, options: [:])
    }
    return result
  }
}
