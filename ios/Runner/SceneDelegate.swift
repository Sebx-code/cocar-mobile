import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {

  // ─────────────────────────────────────────────────────────────────────────
  // CUSTOM SCHEME DEEP LINKS — Ouverture via cocar:// ou io.supabase.cocar://
  // Appelé quand l'app est déjà en foreground/background (iOS 13+)
  // ─────────────────────────────────────────────────────────────────────────
  override func scene(
    _ scene: UIScene,
    openURLContexts URLContexts: Set<UIOpenURLContext>
  ) {
    super.scene(scene, openURLContexts: URLContexts)
  }

  // ─────────────────────────────────────────────────────────────────────────
  // UNIVERSAL LINKS — Ouverture via https://cocar.cm/...
  // Appelé quand l'app est en foreground/background (iOS 13+)
  // ─────────────────────────────────────────────────────────────────────────
  override func scene(
    _ scene: UIScene,
    continue userActivity: NSUserActivity
  ) {
    super.scene(scene, continue: userActivity)
  }

  // ─────────────────────────────────────────────────────────────────────────
  // COLD START via Universal Link (app fermée)
  // ─────────────────────────────────────────────────────────────────────────
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }
}
