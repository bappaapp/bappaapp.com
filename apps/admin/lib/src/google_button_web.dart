import 'package:google_sign_in_web/web_only.dart' as web;
import 'package:material_ui/material_ui.dart';

Widget googleWebButton() => web.renderButton(
  configuration: web.GSIButtonConfiguration(
    size: web.GSIButtonSize.large,
    text: web.GSIButtonText.signinWith,
    minimumWidth: 300,
  ),
);
