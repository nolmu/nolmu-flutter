import 'package:flutter/material.dart';

import 'nolmu_client.dart';
import 'nolmu_link.dart';
import 'paste_button.dart';

/// A ready-made full screen that brings back the link a person tapped
/// before installing your app (iOS).
///
/// Show it when [Nolmu.checkDeferredLink] returns [DeferredLinkNeedsPaste]:
///
/// ```dart
/// if (await nolmu.checkDeferredLink() is DeferredLinkNeedsPaste) {
///   navigatorKey.currentState?.push(MaterialPageRoute(
///     builder: (_) => NolmuPasteScreen(
///       nolmu: nolmu,
///       onLink: (link) => router.go(link.location),
///       onSkip: () => router.go('/'),
///     ),
///   ));
/// }
/// ```
///
/// It shows a title, a short message, Apple's system Paste button and a
/// Skip button. Every text, color and the space above the title can be
/// changed. The resolved link is passed to [onLink] and also delivered on
/// [Nolmu.links]: open it in one place only.
class NolmuPasteScreen extends StatelessWidget {
  /// Creates the paste screen for [nolmu].
  const NolmuPasteScreen({
    super.key,
    required this.nolmu,
    required this.onLink,
    required this.onSkip,
    this.title = 'Continue where you left off',
    this.message = 'Tap Paste to open what you tapped before installing the app.',
    this.skipLabel = 'Skip',
    this.header,
    this.backgroundColor,
    this.textColor,
    this.buttonColor,
    this.buttonTextColor,
    this.titleStyle,
    this.messageStyle,
  });

  /// The client that resolves the pasted link.
  final Nolmu nolmu;

  /// Called with the resolved link after the person taps Paste.
  final ValueChanged<NolmuLink> onLink;

  /// Called when the person taps Skip, or when the pasted content holds no
  /// link for this app. Usually opens your home screen.
  final VoidCallback onSkip;

  /// The heading.
  final String title;

  /// The text under the heading.
  final String message;

  /// The label of the button that leaves without pasting.
  final String skipLabel;

  /// Shown above the title, for example your app icon or an illustration.
  final Widget? header;

  /// The screen's background. Defaults to the theme's surface color.
  final Color? backgroundColor;

  /// The color of the title, message and Skip. Defaults to the theme's
  /// on-surface color.
  final Color? textColor;

  /// The Paste button's background. Defaults to the system tint.
  final Color? buttonColor;

  /// The Paste button's label and icon color.
  final Color? buttonTextColor;

  /// Replaces the title's text style.
  final TextStyle? titleStyle;

  /// Replaces the message's text style.
  final TextStyle? messageStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = textColor ?? theme.colorScheme.onSurface;
    return Scaffold(
      backgroundColor: backgroundColor ?? theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (header != null) ...[header!, const SizedBox(height: 24)],
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: titleStyle ?? theme.textTheme.headlineSmall?.copyWith(color: color),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: messageStyle ?? theme.textTheme.bodyMedium?.copyWith(color: color),
                ),
                const SizedBox(height: 24),
                NolmuPasteButton(
                  nolmu: nolmu,
                  onLink: onLink,
                  onNoLink: onSkip,
                  backgroundColor: buttonColor,
                  foregroundColor: buttonTextColor,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onSkip,
                  style: TextButton.styleFrom(foregroundColor: color),
                  child: Text(skipLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
