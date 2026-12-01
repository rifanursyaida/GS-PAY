import 'package:flutter/material.dart';

import 'view/login_page.dart';

/// Frontend-only sign out: goes back to the login screen.
void signOut(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const LoginPage()),
    (route) => false,
  );
}
