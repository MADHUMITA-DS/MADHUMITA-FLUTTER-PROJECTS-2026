import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import 'session_controller.dart';

Future<bool> requireAuthentication(BuildContext context) async {
  if (SessionController.instance.isAuthenticated) return true;
  final didAuthenticate = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const LoginScreen(returnToAction: true)),
  );
  return didAuthenticate == true && SessionController.instance.isAuthenticated;
}