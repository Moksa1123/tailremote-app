import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.collectionBehavior.insert(.fullScreenPrimary)

    // RemoGate：讓 Flutter 端切換全螢幕。
    let channel = FlutterMethodChannel(
      name: "remogate/window",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let window = self else {
        result(false)
        return
      }
      switch call.method {
      case "toggleFullScreen":
        window.toggleFullScreen(nil)
        result(true)
      case "isFullScreen":
        result(window.styleMask.contains(.fullScreen))
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
