import Flutter
import UIKit

/// Native side of the Nolmu SDK on iOS: connects the logic in NolmuNative.swift (first-run flag,
/// prompt-free clipboard check, system paste button) to Flutter.
public class NolmuPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "com.nolmu/nolmu", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(NolmuPlugin(), channel: channel)
    registrar.register(
      NolmuPasteButtonFactory(messenger: registrar.messenger()),
      withId: "com.nolmu/paste_button")
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "consumeFirstRun":
      result(NolmuNative.consumeFirstRun())
    case "hasProbableWebURL":
      NolmuNative.hasProbableWebURL { result($0) }
    case "getInstallReferrer":
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}

final class NolmuPasteButtonFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?)
    -> FlutterPlatformView
  {
    NolmuPasteButtonView(
      frame: frame, viewId: viewId, args: args as? [String: Any], messenger: messenger)
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

final class NolmuPasteButtonView: NSObject, FlutterPlatformView {
  private let container: UIView

  init(frame: CGRect, viewId: Int64, args: [String: Any]?, messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.nolmu/paste_button_\(viewId)", binaryMessenger: messenger)
    container = NolmuNative.makePasteButton(
      frame: frame,
      background: UIColor(nolmuHex: args?["background"] as? String),
      foreground: UIColor(nolmuHex: args?["foreground"] as? String),
      onPaste: { text in channel.invokeMethod("pasted", arguments: text) })
    super.init()
  }

  func view() -> UIView { container }
}
