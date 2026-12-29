import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let splashVC = storyBoard.instantiateViewController(withIdentifier: "splashVC")
        let navController = UINavigationController(rootViewController: splashVC)
        navController.setNavigationBarHidden(true, animated: false)

        let window = UIWindow(windowScene: windowScene)
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = navController
        window.makeKeyAndVisible()
        self.window = window
    }

    /// Replaces everything on screen, for example after a wallet is created or removed.
    static func show(_ viewController: UIViewController, from view: UIView?) {
        guard let window = view?.window else { return }
        let navController = UINavigationController(rootViewController: viewController)
        navController.setNavigationBarHidden(true, animated: false)
        window.rootViewController = navController
        UIView.transition(with: window, duration: 0.25, options: .transitionCrossDissolve, animations: nil)
    }
}
