import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'nolmu_client.dart';
import 'nolmu_link.dart';

/// Apple's system paste button, which hands the copied Nolmu link to your
/// app after install (iOS 16 and later).
///
/// Show it when [Nolmu.checkDeferredLink] returns [DeferredLinkNeedsPaste],
/// for example on a "Continue where you left off" screen. iOS reads the
/// clipboard only when the person taps this button, so no "Allow Paste"
/// prompt appears.
///
/// On Android and on iOS versions before 16 it renders nothing.
class NolmuPasteButton extends StatefulWidget {
  /// Creates a paste button for [nolmu] that calls [onLink] with the
  /// resolved link.
  const NolmuPasteButton({
    super.key,
    required this.nolmu,
    required this.onLink,
    this.onNoLink,
    this.backgroundColor,
    this.foregroundColor,
    this.width = 240,
    this.height = 50,
  });

  /// The client that resolves the pasted link.
  final Nolmu nolmu;

  /// Called with the resolved link after the person taps the button.
  final ValueChanged<NolmuLink> onLink;

  /// Called when the pasted content holds no link for this app.
  final VoidCallback? onNoLink;

  /// The button's background color. Defaults to the system tint.
  final Color? backgroundColor;

  /// The button's label and icon color.
  final Color? foregroundColor;

  /// The button's width in logical pixels.
  final double width;

  /// The button's height in logical pixels.
  final double height;

  @override
  State<NolmuPasteButton> createState() => _NolmuPasteButtonState();
}

class _NolmuPasteButtonState extends State<NolmuPasteButton> {
  MethodChannel? _channel;

  String? _hex(Color? c) {
    if (c == null) return null;
    final argb = c.toARGB32();
    return '#${argb.toRadixString(16).padLeft(8, '0')}';
  }

  void _created(int id) {
    _channel = MethodChannel('com.nolmu/paste_button_$id')
      ..setMethodCallHandler((call) async {
        if (call.method != 'pasted') return;
        final text = call.arguments as String? ?? '';
        final link = await widget.nolmu.handlePastedText(text);
        if (!mounted) return;
        if (link != null) {
          widget.onLink(link);
        } else {
          widget.onNoLink?.call();
        }
      });
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return const SizedBox.shrink();
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: UiKitView(
        viewType: 'com.nolmu/paste_button',
        creationParams: <String, Object?>{
          'background': _hex(widget.backgroundColor),
          'foreground': _hex(widget.foregroundColor),
        },
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _created,
      ),
    );
  }
}
