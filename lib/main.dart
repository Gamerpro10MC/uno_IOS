import 'package:flutter/material.dart';
import 'logic/store.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  runApp(MaterialApp(title: 'UNO', theme: tema, debugShowCheckedModeBanner: false, home: const LoginScreen()));
}
