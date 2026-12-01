import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/view/login_page.dart';

void main() {
  runApp(const GSPayApp());
}

class GSPayApp extends StatelessWidget {
  const GSPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GS-PAY',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const LoginPage(),
    );
  }
}
