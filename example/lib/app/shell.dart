import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/material.dart';

import 'back_log.dart';
import 'demo_frame.dart';

/// The `builder` of every app in this example: one [BackButtonHandler] around
/// all pages.
Widget withBackButtonHandler(BuildContext context, Widget? child) {
  return BackButtonHandler(
    atRoot: AtRoot.doubleBackToExit,
    onFirstBackAtRoot: (context) {
      logBack(BackRule.first, 'Asked for a second back');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Press back again to exit'),
            duration: Duration(seconds: 2),
          ),
        );
    },
    child: DemoFrame(child: child!),
  );
}

ThemeData demoTheme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E), brightness: brightness),
    );
