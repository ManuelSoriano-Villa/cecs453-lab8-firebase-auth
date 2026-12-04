import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth/auth_repository.dart';
import 'home_page.dart';
import 'login_page.dart';

/// Chooses the first screen from the global auth state.
/// When the user logs in or out anywhere in the app, this rebuilds and
/// switches between the Login and Home screens automatically.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authRepo = context.watch<AuthRepository>();

    if (authRepo.initializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (authRepo.user == null) {
      return const LoginPage();
    }
    return const HomePage();
  }
}
