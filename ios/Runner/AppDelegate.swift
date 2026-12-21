import Flutter
import UserNotifications
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let deepLinkChannelName = "dk.kopa.app/deep_links"
  private let deepLinkEventChannelName = "dk.kopa.app/deep_link_events"
  private var initialDeepLink: String?
  private var deepLinkEventSink: FlutterEventSink?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    application.registerForRemoteNotifications()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // With the UIScene lifecycle the Flutter engine is created by the scene, so
  // plugins and app-level channels are registered here instead of in
  // didFinishLaunchingWithOptions.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    FlutterMethodChannel(
      name: deepLinkChannelName,
      binaryMessenger: messenger
    ).setMethodCallHandler { [weak self] call, result in
      guard call.method == "getInitialLink" else {
        result(FlutterMethodNotImplemented)
        return
      }

      result(self?.initialDeepLink)
      self?.initialDeepLink = nil
    }

    FlutterEventChannel(
      name: deepLinkEventChannelName,
      binaryMessenger: messenger
    ).setStreamHandler(self)
  }

  /// Called by SceneDelegate for URLs and universal links. Returns true when
  /// the link is a Kopa invite link and has been handled.
  func handleKopaDeepLink(_ url: URL) -> Bool {
    guard isKopaInviteLink(url) else {
      return false
    }

    let link = url.absoluteString
    if let deepLinkEventSink {
      deepLinkEventSink(link)
    } else {
      initialDeepLink = link
    }
    return true
  }

  private func isKopaInviteLink(_ url: URL) -> Bool {
    let path = url.path

    if url.scheme == "https", url.host == "kopa.dk" {
      return path == "/join"
    }

    if url.scheme == "kopa" {
      if url.host == "kopa.dk" {
        return path == "/join"
      }

      return url.host == "join" || path == "/join"
    }

    return false
  }
}

extension AppDelegate: FlutterStreamHandler {
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    deepLinkEventSink = events

    if let initialDeepLink {
      events(initialDeepLink)
      self.initialDeepLink = nil
    }

    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    deepLinkEventSink = nil
    return nil
  }
}
