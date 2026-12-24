import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/material.dart';

/// Opens a path with the router of the running app.
typedef OpenPath = void Function(BuildContext context, String path);

/// The pages of the demo. Every router shows exactly these.
Widget pageFor(String path, OpenPath open) => switch (path) {
      '/details' => DetailsPage(open: open),
      '/details/form' => const FormPage(),
      '/blocked' => const BlockedPage(),
      _ => HomePage(open: open),
    };

/// Puts one [BackButtonHandler] around the app. All demos use it as `builder`.
Widget withBackButtonHandler(BuildContext context, Widget? child) {
  return BackButtonHandler(
    atRoot: AtRoot.doubleBackToExit,
    onFirstBackAtRoot: (context) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Press back again to exit'),
            duration: Duration(seconds: 2),
          ),
        );
    },
    child: child!,
  );
}

ThemeData demoTheme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E), brightness: brightness),
    );

/// The same back button on every page. It does what system back does.
AppBar _appBar(String title) => AppBar(
      title: Text(title),
      leading: IconButton(
        icon: const BackButtonIcon(),
        tooltip: 'Back',
        onPressed: BackButtonHandler.back,
      ),
    );

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.open});

  final OpenPath open;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: ListView(
        children: [
          const ListTile(
            title: Text('Go back in any way you like'),
            subtitle: Text('System back, edge swipe, browser back or the arrow: all do the same.'),
          ),
          ListTile(
            leading: const Icon(Icons.article_outlined),
            title: const Text('Details'),
            subtitle: const Text('A normal page: back returns here'),
            onTap: () => open(context, '/details'),
          ),
          ListTile(
            leading: const Icon(Icons.block),
            title: const Text('Blocked'),
            subtitle: const Text('Back does nothing until the work is done'),
            onTap: () => open(context, '/blocked'),
          ),
        ],
      ),
    );
  }
}

/// A normal page. Nothing to set up.
class DetailsPage extends StatelessWidget {
  const DetailsPage({super.key, required this.open});

  final OpenPath open;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Details'),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit form'),
            subtitle: const Text('Back asks before it throws changes away'),
            onTap: () => open(context, '/details/form'),
          ),
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline),
            title: const Text('Open dialog'),
            subtitle: const Text('Back closes the dialog first'),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const AlertDialog(title: Text('A dialog')),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks before leaving, but only when there is something to lose.
class FormPage extends StatefulWidget {
  const FormPage({super.key});

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  bool _changed = false;

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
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
    if (leave == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BackScope(
      enabled: _changed,
      onBack: _confirmLeave,
      child: Scaffold(
        appBar: _appBar('Form'),
        body: SwitchListTile(
          title: const Text('I changed something'),
          value: _changed,
          onChanged: (value) => setState(() => _changed = value),
        ),
      ),
    );
  }
}

/// Back does nothing while the work is not done.
class BlockedPage extends StatefulWidget {
  const BlockedPage({super.key});

  @override
  State<BlockedPage> createState() => _BlockedPageState();
}

class _BlockedPageState extends State<BlockedPage> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return BackScope.blocked(
      enabled: !_done,
      child: Scaffold(
        appBar: _appBar('Blocked'),
        body: SwitchListTile(
          title: const Text('Work is done'),
          value: _done,
          onChanged: (value) => setState(() => _done = value),
        ),
      ),
    );
  }
}
