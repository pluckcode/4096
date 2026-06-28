import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:game_4096/app.dart';
import 'package:game_4096/game_state.dart';
import 'package:game_4096/tile.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const App());
}

// ─── Tile model ───────────────────────────────────────────────────────────────



// ─── Score Box ────────────────────────────────────────────────────────────────


