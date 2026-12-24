import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/notes.dart';
import '../app/pages.dart';
import '../app/shell.dart';

void _open(BuildContext _, String path) => Get.toNamed<void>(path);

GetPage<void> _page(String path) => GetPage(name: path, page: () => pageFor(path, _open));

/// The demo with GetX.
class GetXApp extends StatelessWidget {
  const GetXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'GetX',
      theme: demoTheme(Brightness.light),
      darkTheme: demoTheme(Brightness.dark),
      initialRoute: '/',
      getPages: [
        _page('/'),
        for (final note in Note.values) ...[_page(note.path), _page(note.editPath)],
        _page('/backup'),
      ],
      builder: withBackButtonHandler,
    );
  }
}
