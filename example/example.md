# Examples

[Try the live demo](https://alisinaee.github.io/back_button_handler/), or copy this complete app into `lib/main.dart`:

```dart
import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/material.dart';

void main() {
  BackButtonHandler.initialize(); // Browser back. Does nothing outside web.
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: const HomePage(),
      builder: (context, child) => BackButtonHandler(
        atRoot: AtRoot.doubleBackToExit,
        onFirstBackAtRoot: (context) => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Press back again to exit')),
        ),
        child: child!,
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: Center(
        child: FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const FormPage()),
          ),
          child: const Text('Open the form'),
        ),
      ),
    );
  }
}

class FormPage extends StatefulWidget {
  const FormPage({super.key});

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  bool _changed = false;

  Future<void> _confirmLeave(BuildContext context) async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BackScope(
      enabled: _changed,
      onBack: _confirmLeave,
      child: Scaffold(
        appBar: AppBar(title: const Text('Form')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(onChanged: (_) => setState(() => _changed = true)),
        ),
      ),
    );
  }
}
```

## With a router

Only the app widget changes. The `builder` stays the same:

```dart
MaterialApp.router(
  routerConfig: router,
  builder: (context, child) => BackButtonHandler(child: child!),
)
```

Complete setups: [go_router](https://github.com/alisinaee/back_button_handler/blob/main/example/lib/routers/go_router_app.dart), [Navigator](https://github.com/alisinaee/back_button_handler/blob/main/example/lib/routers/navigator_app.dart), [auto_route](https://github.com/alisinaee/back_button_handler/blob/main/example/lib/routers/auto_route_app.dart), [Beamer](https://github.com/alisinaee/back_button_handler/blob/main/example/lib/routers/beamer_app.dart) and [GetX](https://github.com/alisinaee/back_button_handler/blob/main/example/lib/routers/getx_app.dart).

More recipes, such as tabs, search and blocked pages, are in the [README](https://github.com/alisinaee/back_button_handler#recipes).
