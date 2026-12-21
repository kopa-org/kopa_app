import Flutter
import UIKit

/// Under the UIScene lifecycle, URLs and universal links are delivered to the
/// scene delegate rather than the app delegate. Kopa invite links are routed
/// to AppDelegate's deep link channel; everything else goes to Flutter.
class SceneDelegate: FlutterSceneDelegate {
  private var appDelegate: AppDelegate? {
    UIApplication.shared.delegate as? AppDelegate
  }

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)

    // Cold start from a link.
    for context in connectionOptions.urlContexts {
      _ = appDelegate?.handleKopaDeepLink(context.url)
    }
    for activity in connectionOptions.userActivities
    where activity.activityType == NSUserActivityTypeBrowsingWeb {
      if let url = activity.webpageURL {
        _ = appDelegate?.handleKopaDeepLink(url)
      }
    }
  }

  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    let unhandled = URLContexts.filter { appDelegate?.handleKopaDeepLink($0.url) != true }
    if !unhandled.isEmpty {
      super.scene(scene, openURLContexts: unhandled)
    }
  }

  override func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
    if userActivity.activityType == NSUserActivityTypeBrowsingWeb,
       let url = userActivity.webpageURL,
       appDelegate?.handleKopaDeepLink(url) == true {
      return
    }
    super.scene(scene, continue: userActivity)
  }
}
