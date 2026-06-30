import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_4096/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const App());
}
