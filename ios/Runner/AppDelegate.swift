import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CUSTOM SCHEME DEEP LINKS (cocar:// et io.supabase.cocar://)
  // Appelé quand l'app est ouverte via une URL custom scheme
  // ─────────────────────────────────────────────────────────────────────────
  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    // Laisser Flutter/Supabase gérer le callback d'auth
    return super.application(app, open: url, options: options)
  }

  // ─────────────────────────────────────────────────────────────────────────
  // UNIVERSAL LINKS (https://cocar.cm/...)
  // Appelé quand l'app est ouverte via un lien HTTPS (Universal Link)
  // ─────────────────────────────────────────────────────────────────────────
  override func application(
    _ application: UIApplication,
    continue userActivity: NSUserActivity,
    restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void
  ) -> Bool {
    // Transmettre l'Universal Link à Flutter via go_router
    return super.application(
      application,
      continue: userActivity,
      restorationHandler: restorationHandler
    )
  }
}
