import 'package:back_button_handler/back_button_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'back_log.dart';
import 'router_choice.dart';

/// Shows what back did: next to the app on a wide screen, as one line below it
/// on a phone. Only for the demo.
class DemoFrame extends StatelessWidget {
  const DemoFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // One tree for both layouts, so that resizing keeps the pages.
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 860 && constraints.maxHeight >= 480;
        final media = MediaQuery.of(context);
        final phone = Size(390, (constraints.maxHeight - 64).clamp(0, 800));
        return Material(
          color: wide ? colors.surfaceContainer : colors.surface,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (wide) const Flexible(child: SizedBox(width: 440, child: _Panel())),
              if (wide) const SizedBox(width: 56),
              SizedBox(
                key: const ValueKey('app'),
                width: wide ? phone.width : constraints.maxWidth,
                height: wide ? phone.height : constraints.maxHeight,
                child: Column(
                  children: [
                    Expanded(
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(wide ? 36 : 0),
                          border: wide ? Border.all(color: colors.outlineVariant, width: 2) : null,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(wide ? 36 : 0),
                          child: MediaQuery(
                            data: wide
                                ? media.copyWith(size: phone)
                                : media.removePadding(removeBottom: true),
                            // Pages hide what is behind them from screen readers. This
                            // keeps that inside the app, so the panel stays readable.
                            child: Semantics(container: true, child: child),
                          ),
                        ),
                      ),
                    ),
                    if (!wide) const _LastBack(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LastBack extends StatelessWidget {
  const _LastBack();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ValueListenableBuilder(
      valueListenable: backLog,
      builder: (context, log, _) {
        final last = log.firstOrNull;
        return Container(
          width: double.infinity,
          color: colors.primaryContainer,
          padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + MediaQuery.paddingOf(context).bottom),
          child: Text(
            last == null ? 'Go back in any way you like' : 'Rule ${last.$1.index + 1}: ${last.$2}',
            style: TextStyle(color: colors.onPrimaryContainer),
          ),
        );
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 24, 0, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kIsWeb ? 'Press your browser’s back button' : 'Go back in any way you like',
              style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Text(
              'Open a note, edit it, share it. Browser back, the arrow in the app and the button '
              'below all follow the same four rules.',
              style: text.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            ValueListenableBuilder(
              valueListenable: backLog,
              builder: (context, log, _) => Column(
                children: [
                  for (final rule in BackRule.values)
                    _Rule(
                      rule: rule,
                      result: log.firstOrNull?.$1 == rule ? log.first.$2 : null,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const FilledButton(
              onPressed: BackButtonHandler.back,
              child: Text('Do the same from code'),
            ),
            const SizedBox(height: 28),
            Text('The same app in five routers', style: text.titleSmall),
            const SizedBox(height: 8),
            const RouterChoice(),
          ],
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.rule, required this.result});

  final BackRule rule;

  /// What the last back did, when this rule decided it.
  final String? result;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final active = result != null;
    final color = active ? colors.onPrimaryContainer : colors.onSurface;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: active ? colors.primaryContainer : colors.primaryContainer.withAlpha(0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text('${rule.index + 1}', style: text.titleMedium?.copyWith(color: color)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rule.title, style: text.titleSmall?.copyWith(color: color)),
                Text(
                  result ?? rule.result,
                  style: text.bodyMedium?.copyWith(
                    color: active ? color : colors.onSurfaceVariant,
                    fontWeight: active ? FontWeight.w600 : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
