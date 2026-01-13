import UIKit
import Flutter

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
    private var blurView: UIVisualEffectView?
    
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        let controller = window?.rootViewController as! FlutterViewController
        let screenProtectionChannel = FlutterMethodChannel(
            name: "com.gyaandoot.app/screenshot",
            binaryMessenger: controller.binaryMessenger
        )
        
        screenProtectionChannel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
            switch call.method {
            case "protectScreen":
                self?.protectScreen()
                result(nil)
            case "unprotectScreen":
                self?.unprotectScreen()
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
        
        // Add screenshot detection
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenshotTaken),
            name: UIApplication.userDidTakeScreenshotNotification,
            object: nil
        )
        
        // Add screen recording detection
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenRecordingChanged),
            name: UIScreen.capturedDidChangeNotification,
            object: nil
        )
        
        GeneratedPluginRegistrant.register(with: self)
        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
    
    private func protectScreen() {
        // Prevent screenshots in recent apps view
        if #available(iOS 13.0, *) {
            let blurEffect = UIBlurEffect(style: .regular)
            let blurView = UIVisualEffectView(effect: blurEffect)
            blurView.frame = window?.bounds ?? .zero
            blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            window?.addSubview(blurView)
            self.blurView = blurView
            blurView.isHidden = false
        }
    }
    
    private func unprotectScreen() {
        blurView?.removeFromSuperview()
        blurView = nil
    }
    
    @objc private func screenshotTaken() {
        // Show alert or log when screenshot is detected
        print("Screenshot detected!")
        // You can show an alert to the user here
    }
    
    @objc private func screenRecordingChanged() {
        if UIScreen.main.isCaptured {
            print("Screen recording started!")
            // Show warning or take action
            showRecordingWarning()
        } else {
            print("Screen recording stopped!")
        }
    }
    
    private func showRecordingWarning() {
        DispatchQueue.main.async {
            if let rootVC = self.window?.rootViewController {
                let alert = UIAlertController(
                    title: "Screen Recording Detected",
                    message: "Screen recording is not allowed in this app for security reasons.",
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "OK", style: .default))
                rootVC.present(alert, animated: true)
            }
        }
    }
    
    override func applicationWillResignActive(_ application: UIApplication) {
        // Show blur when app goes to background
        blurView?.isHidden = false
    }
    
    override func applicationDidBecomeActive(_ application: UIApplication) {
        // Hide blur when app becomes active
        blurView?.isHidden = true
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}