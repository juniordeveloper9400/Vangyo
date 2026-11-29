import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme.dart';
import 'widgets/dress.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DressImages.load();
  unawaited(DressRaster.warmAll()); // decode the dresses in the background
  runApp(const VangyoApp());
}

class VangyoApp extends StatelessWidget {
  const VangyoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VANGYO',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const HomeScreen(),
    );
  }
}
