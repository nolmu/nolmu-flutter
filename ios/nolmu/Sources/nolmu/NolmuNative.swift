import UIKit
import UniformTypeIdentifiers

// The iOS logic of the Nolmu SDK, with no Flutter dependency, so it can be built and tested on its own.
// NolmuPlugin.swift connects it to Flutter.

enum NolmuNative {
  static let firstRunKey = "com.nolmu.sdk.first_run_done"

  /// True only on the first call after install, then false forever (until the app is reinstalled).
  static func consumeFirstRun(_ defaults: UserDefaults = .standard) -> Bool {
    if defaults.bool(forKey: firstRunKey) { return false }
    defaults.set(true, forKey: firstRunKey)
    return true
  }

  /// Whether the clipboard probably holds a web URL. `detectPatterns` answers without reading the
  /// clipboard, so iOS shows no "Allow Paste" prompt. Calls back on the main queue.
  static func hasProbableWebURL(_ completion: @escaping (Bool) -> Void) {
    UIPasteboard.general.detectPatterns(for: [\.probableWebURL]) { outcome in
      let found: Bool
      switch outcome {
      case .success(let patterns): found = patterns.contains(\UIPasteboard.DetectedValues.probableWebURL)
      case .failure: found = false
      }
      DispatchQueue.main.async { completion(found) }
    }
  }

  /// Apple's system paste button inside a view that accepts URLs and text. Pasting with it shows no
  /// prompt, because the person tapped a button only iOS can draw. Returns a plain view before iOS 16.
  static func makePasteButton(
    frame: CGRect, background: UIColor?, foreground: UIColor?, onPaste: @escaping (String) -> Void
  ) -> UIView {
    guard #available(iOS 16.0, *) else { return UIView(frame: frame) }
    let target = NolmuPasteTarget(frame: frame, onPaste: onPaste)
    let config = UIPasteControl.Configuration()
    config.displayMode = .iconAndLabel
    config.cornerStyle = .capsule
    if let background { config.baseBackgroundColor = background }
    if let foreground { config.baseForegroundColor = foreground }
    let control = UIPasteControl(configuration: config)
    control.target = target
    control.translatesAutoresizingMaskIntoConstraints = false
    target.addSubview(control)
    NSLayoutConstraint.activate([
      control.leadingAnchor.constraint(equalTo: target.leadingAnchor),
      control.trailingAnchor.constraint(equalTo: target.trailingAnchor),
      control.topAnchor.constraint(equalTo: target.topAnchor),
      control.bottomAnchor.constraint(equalTo: target.bottomAnchor),
    ])
    return target
  }
}

/// The paste target: receives what the person pasted with the system button.
@available(iOS 16.0, *)
final class NolmuPasteTarget: UIView {
  private let onPaste: (String) -> Void

  init(frame: CGRect, onPaste: @escaping (String) -> Void) {
    self.onPaste = onPaste
    super.init(frame: frame)
    pasteConfiguration = UIPasteConfiguration(acceptableTypeIdentifiers: [
      UTType.url.identifier, UTType.plainText.identifier,
    ])
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

  override func paste(itemProviders: [NSItemProvider]) {
    guard let provider = itemProviders.first else { return }
    if provider.canLoadObject(ofClass: URL.self) {
      _ = provider.loadObject(ofClass: URL.self) { [weak self] url, _ in
        self?.deliver(url?.absoluteString)
      }
    } else if provider.canLoadObject(ofClass: String.self) {
      _ = provider.loadObject(ofClass: String.self) { [weak self] text, _ in
        self?.deliver(text)
      }
    }
  }

  private func deliver(_ text: String?) {
    guard let text else { return }
    DispatchQueue.main.async { self.onPaste(text) }
  }
}

extension UIColor {
  /// Parses "#AARRGGBB" (as sent by the Dart side); nil for anything else.
  convenience init?(nolmuHex: String?) {
    guard let hex = nolmuHex, hex.hasPrefix("#"), hex.count == 9,
      let value = UInt32(hex.dropFirst(), radix: 16)
    else { return nil }
    self.init(
      red: CGFloat((value >> 16) & 0xFF) / 255,
      green: CGFloat((value >> 8) & 0xFF) / 255,
      blue: CGFloat(value & 0xFF) / 255,
      alpha: CGFloat((value >> 24) & 0xFF) / 255)
  }
}
