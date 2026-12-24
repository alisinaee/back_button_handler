import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/material.dart';

import 'back_log.dart';
import 'notes.dart';

/// Opens a path with the router of the running app.
typedef OpenPath = void Function(BuildContext context, String path);

/// The page for a path. Every router shows exactly these.
Widget pageFor(String path, OpenPath open) {
  for (final note in Note.values) {
    if (path == note.path) return _LogsPop(child: NotePage(note: note, open: open));
    if (path == note.editPath) return _LogsPop(child: EditPage(note: note));
  }
  if (path == '/backup') return const _LogsPop(child: BackupPage());
  return HomePage(open: open);
}

/// Tells the demo panel that the page was left. An app does not need this.
class _LogsPop extends StatelessWidget {
  const _LogsPop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) logBack(BackRule.behind, 'Went to the page behind');
        },
        child: child,
      );
}

/// Two tabs and a search. Back closes the search, then returns to the first
/// tab, and only then counts as back on the first page.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.open});

  final OpenPath open;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  bool _searching = false;
  String _query = '';

  void _onBack(BuildContext context) {
    logBack(BackRule.page, _searching ? 'Closed the search' : 'Returned to the first tab');
    setState(() {
      if (_searching) {
        _searching = false;
        _query = '';
      } else {
        _tab = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final notes = Note.values.where((n) => n.title.toLowerCase().contains(_query.toLowerCase()));
    return BackScope(
      enabled: _searching || _tab != 0,
      onBack: _onBack,
      child: Scaffold(
        appBar: AppBar(
          title: _searching
              ? TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Find a note',
                    border: InputBorder.none,
                  ),
                  onChanged: (value) => setState(() => _query = value),
                )
              : Text(_tab == 0 ? 'Notes' : 'Settings'),
          actions: [
            if (_tab == 0 && !_searching)
              IconButton(
                icon: const Icon(Icons.search),
                tooltip: 'Search',
                onPressed: () => setState(() => _searching = true),
              ),
          ],
        ),
        body: _tab == 0
            ? ListView(
                children: [
                  for (final note in notes)
                    ListTile(
                      title: Text(note.title),
                      subtitle: Text(note.text, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => widget.open(context, note.path),
                    ),
                  if (notes.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No note has this title.'),
                    ),
                ],
              )
            : ListView(
                children: [
                  ListTile(
                    leading: const Icon(Icons.cloud_upload_outlined),
                    title: const Text('Back up notes'),
                    subtitle: const Text('Back is blocked while it runs'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => widget.open(context, '/backup'),
                  ),
                ],
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (index) => setState(() {
            _tab = index;
            _searching = false;
            _query = '';
          }),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.notes), label: 'Notes'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
          ],
        ),
      ),
    );
  }
}

/// A normal page. It needs nothing for back, and neither does its sheet.
class NotePage extends StatelessWidget {
  const NotePage({super.key, required this.note, required this.open});

  final Note note;
  final OpenPath open;

  Future<void> _share(BuildContext context) async {
    final chosen = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, text) in [
              (Icons.link, 'Copy link'),
              (Icons.mail_outline, 'Send by mail'),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(text),
                onTap: () => Navigator.pop(context, true),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) logBack(BackRule.open, 'Closed the sheet');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const _BackArrow(),
        title: Text(note.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Share',
            onPressed: () => _share(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Text(note.text, style: Theme.of(context).textTheme.bodyLarge),
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Edit'),
        onPressed: () => open(context, note.editPath),
      ),
    );
  }
}

/// Asks before it leaves, but only when there is something to lose.
class EditPage extends StatefulWidget {
  const EditPage({super.key, required this.note});

  final Note note;

  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  late final _text = TextEditingController(text: widget.note.text);
  bool _pinned = false;

  bool get _changed => _pinned || _text.text != widget.note.text;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _confirmLeave(BuildContext context) async {
    logBack(BackRule.page, 'Asked before losing changes');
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
    if (discard == null) logBack(BackRule.open, 'Closed the dialog');
    if (discard == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BackScope(
      enabled: _changed,
      onBack: _confirmLeave,
      child: Scaffold(
        appBar: AppBar(leading: const _BackArrow(), title: const Text('Edit note')),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _text,
                minLines: 3,
                maxLines: 8,
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Text'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            SwitchListTile(
              title: const Text('Pin this note'),
              value: _pinned,
              onChanged: (value) => setState(() => _pinned = value),
            ),
          ],
        ),
      ),
    );
  }
}

/// Back does nothing while the backup runs.
class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
    // This is work, not decoration: it takes as long when animations are off.
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener((_) => setState(() {}));

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = _progress.isAnimating;
    return BackScope.blocked(
      enabled: running,
      child: Scaffold(
        appBar: AppBar(leading: const _BackArrow(), title: const Text('Backup')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedBuilder(
                animation: _progress,
                builder: (_, __) => LinearProgressIndicator(value: _progress.value),
              ),
              const SizedBox(height: 16),
              Text(
                running
                    ? 'Saving your notes. Back does nothing now.'
                    : _progress.isCompleted
                        ? 'Backup done. Back works again.'
                        : 'Start it, then try to go back.',
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: running ? null : () => _progress.forward(from: 0),
                child: const Text('Start backup'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Does exactly what system back does.
class _BackArrow extends StatelessWidget {
  const _BackArrow();

  @override
  Widget build(BuildContext context) => const IconButton(
        icon: BackButtonIcon(),
        tooltip: 'Back',
        onPressed: BackButtonHandler.back,
      );
}
