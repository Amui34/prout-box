import UIKit
import Capacitor
import StoreKit
import UserNotifications

/// Demande de note App Store : la fenêtre native d'iOS (« Vous aimez Prout Box ? »).
/// Appelée par la page (askReview() dans www/index.html) via Capacitor.Plugins.Review.request().
/// iOS décide seul de l'afficher ou non (trois fois par an au plus par personne).
@objc(ReviewPlugin)
class ReviewPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ReviewPlugin"
    let jsName = "Review"
    let pluginMethods: [CAPPluginMethod] = [CAPPluginMethod(name: "request", returnType: CAPPluginReturnPromise)]

    @objc func request(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            if let scene = self.bridge?.viewController?.view.window?.windowScene {
                if #available(iOS 16.0, *) { AppStore.requestReview(in: scene) } else { SKStoreReviewController.requestReview(in: scene) }
            }
            call.resolve()
        }
    }
}

/// Rappel du défi du jour : des notifications locales (rien ne passe par un serveur), que le joueur active lui-même
/// dans Exploits. La page (remindSync() dans www/index.html) envoie les prochains rappels : { id: "defi-n", at: ms, title, body }.
/// set() demande l'autorisation la première fois, retire les anciens rappels et planifie les nouveaux ; clear() les retire.
@objc(ReminderPlugin)
class ReminderPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ReminderPlugin"
    let jsName = "Reminder"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "set", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "clear", returnType: CAPPluginReturnPromise)
    ]
    private let prefix = "defi-"

    private func removeAll(_ done: @escaping () -> Void) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { reqs in
            center.removePendingNotificationRequests(withIdentifiers: reqs.map { $0.identifier }.filter { $0.hasPrefix(self.prefix) })
            done()
        }
    }

    @objc func set(_ call: CAPPluginCall) {
        let items = call.getArray("items", JSObject.self) ?? []
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { call.resolve(["granted": false]); return }
            self.removeAll {
                var count = 0
                for item in items {
                    guard let id = item["id"] as? String, id.hasPrefix(self.prefix), let at = (item["at"] as? NSNumber)?.doubleValue else { continue }
                    let delay = at / 1000 - Date().timeIntervalSince1970
                    if delay < 5 { continue }
                    let content = UNMutableNotificationContent()
                    content.title = (item["title"] as? String) ?? "Prout Box"
                    content.body = (item["body"] as? String) ?? ""
                    content.sound = .default
                    center.add(UNNotificationRequest(identifier: id, content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)))
                    count += 1
                }
                call.resolve(["granted": true, "count": count])
            }
        }
    }

    @objc func clear(_ call: CAPPluginCall) {
        removeAll { call.resolve() }
    }
}

/// Lien d'invitation https://proutbox.com/i/#ABCDEF (lien universel : voir App.entitlements et, sur le site,
/// .well-known/apple-app-site-association). Le code du groupe est gardé ici jusqu'à ce que la page le prenne.
enum InviteLink {
    static var pending: String?
    static func code(from url: URL?) -> String? {
        guard let url = url, url.host == "proutbox.com", url.path.hasPrefix("/i") else { return nil }
        let letters = (url.fragment ?? "").uppercased().filter { ("A"..."Z").contains($0) }
        return letters.count == 6 ? letters : nil
    }
}

/// La page demande le code en attente (au lancement, ou quand l'app l'appelle : window.proutboxInvite()).
@objc(InvitePlugin)
class InvitePlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "InvitePlugin"
    let jsName = "Invite"
    let pluginMethods: [CAPPluginMethod] = [CAPPluginMethod(name: "take", returnType: CAPPluginReturnPromise)]

    @objc func take(_ call: CAPPluginCall) {
        let code = InviteLink.pending ?? ""
        InviteLink.pending = nil
        call.resolve(["code": code])
    }
}

/// Le contrôleur de la page, avec les modules ci-dessus enregistrés (ils vivent dans l'app, pas dans un paquet npm).
class MainViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(ReviewPlugin())
        bridge?.registerPluginInstance(ReminderPlugin())
        bridge?.registerPluginInstance(InvitePlugin())
    }
}

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        // app lancée par un lien d'invitation : la page prendra le code à son démarrage
        for activity in connectionOptions.userActivities where activity.activityType == NSUserActivityTypeBrowsingWeb {
            if let code = InviteLink.code(from: activity.webpageURL) { InviteLink.pending = code }
        }

        window = UIWindow(windowScene: windowScene)
        window?.rootViewController = MainViewController()
        window?.makeKeyAndVisible()

        SceneDelegateProxy.shared.scene(scene, willConnectTo: session, options: connectionOptions)
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        SceneDelegateProxy.shared.scene(scene, openURLContexts: URLContexts)
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        // app déjà ouverte : on prévient la page, qui vient prendre le code
        if userActivity.activityType == NSUserActivityTypeBrowsingWeb, let code = InviteLink.code(from: userActivity.webpageURL) {
            InviteLink.pending = code
            (window?.rootViewController as? CAPBridgeViewController)?.bridge?.webView?.evaluateJavaScript("window.proutboxInvite && window.proutboxInvite()", completionHandler: nil)
        }
        SceneDelegateProxy.shared.scene(scene, continue: userActivity)
    }
}
