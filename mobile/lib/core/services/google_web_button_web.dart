import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

Widget buildGoogleWebButton({double? width}) {
  final double? clampedWidth = width?.clamp(200.0, 400.0).toDouble();
  return web.renderButton(
    configuration: web.GSIButtonConfiguration(
      type: web.GSIButtonType.standard,
      theme: web.GSIButtonTheme.outline,
      size: web.GSIButtonSize.large,
      shape: web.GSIButtonShape.pill,
      text: web.GSIButtonText.continueWith,
      minimumWidth: clampedWidth,
    ),
  );
}
