import Flutter
import UIKit
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Lets a tapped reminder reach the plugin while the app is foregrounded.
    UNUserNotificationCenter.current().delegate = self
    // Small widgets and controls open their links through OpenLinkIntent, which runs here.
    if #available(iOS 16.0, *) {
      OpenLinkIntent.open = WidgetsChannel.open
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ShareFolder") {
      ShareFolderChannel.register(with: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LanguageSettings") {
      LanguageSettingsChannel.register(with: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "Widgets") {
      WidgetsChannel.register(with: registrar.messenger())
    }
  }
}

/// The folder the app shares with its home screen widgets, their reload, and links from OpenLinkIntent.
enum WidgetsChannel {
  /// A link opened before Flutter listened, held until Flutter takes it with `takeLink`.
  private static var pendingLink: URL?
  private static var isListening = false

  static func open(_ link: URL) {
    if isListening {
      UIApplication.shared.open(link)
    } else {
      pendingLink = link
    }
  }

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "anchor/widgets", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "takeLink":
        isListening = true
        result(pendingLink?.absoluteString)
        pendingLink = nil
      case "folder":
        guard let root = FileManager.default
          .containerURL(forSecurityApplicationGroupIdentifier: ShareFolderChannel.appGroup)?
          .appendingPathComponent("widgets", isDirectory: true)
        else { return result(nil) }
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        result(root.path)
      case "reload":
        WidgetCenter.shared.reloadAllTimelines()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

enum LanguageSettingsChannel {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "anchor/language", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "canOpen":
        result(true)
      case "open":
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return result(nil) }
        UIApplication.shared.open(url)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

enum ShareFolderChannel {
  /// Also in the share extension's ShareFolder.swift and both entitlements files.
  static let appGroup = "group.com.zhfahim.anchor"

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "anchor/share", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "folder" else { return result(FlutterMethodNotImplemented) }
      guard let root = FileManager.default
        .containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
        .appendingPathComponent("share", isDirectory: true)
      else { return result(nil) }
      try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
      result(root.path)
    }
  }
}
