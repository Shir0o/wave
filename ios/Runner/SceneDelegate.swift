import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  private let privacyOverlay = UIView()

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    guard let window = self.window else { return }
    privacyOverlay.frame = window.bounds
    privacyOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    privacyOverlay.backgroundColor = .systemBackground
    if privacyOverlay.superview == nil {
      window.addSubview(privacyOverlay)
    }
    window.bringSubviewToFront(privacyOverlay)
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    privacyOverlay.removeFromSuperview()
  }
}
