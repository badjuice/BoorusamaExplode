// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../foundation/loggers.dart';
import '../posts/details/routes.dart';
import '../router.dart';

const _kMaxForwardEntries = 20;

/// Stacks the user went back from, most recent first, so they can be
/// reopened like a browser's forward button. Any new navigation clears it.
final navigationForwardProvider =
    NotifierProvider<NavigationForwardNotifier, List<RouteMatchList>>(
      NavigationForwardNotifier.new,
    );

class NavigationForwardNotifier extends Notifier<List<RouteMatchList>> {
  RouteMatchList? _last;
  int? _pendingRestore;

  @override
  List<RouteMatchList> build() {
    final delegate = ref.watch(routerProvider).routerDelegate;
    _last = delegate.currentConfiguration;

    // The delegate also notifies while the router builds its pages, and a
    // provider can't change during a build.
    var disposed = false;
    void listener() {
      final current = delegate.currentConfiguration;
      Future.microtask(() {
        if (!disposed) _onChanged(current);
      });
    }

    delegate.addListener(listener);
    ref.onDispose(() {
      disposed = true;
      delegate.removeListener(listener);
    });

    return const [];
  }

  void _onChanged(RouteMatchList current) {
    final previous = _last;
    _last = current;
    if (previous == null || identical(previous, current)) return;

    if (_pendingRestore case final consumed?) {
      _pendingRestore = null;
      state = state.sublist(consumed);
      return;
    }

    switch (_compare(previous, current)) {
      case _StackChange.popped:
        state = [previous, ...state].take(_kMaxForwardEntries).toList();
      case _StackChange.navigated when state.isNotEmpty:
        state = const [];
      case _StackChange.navigated || _StackChange.same:
        break;
    }
  }

  void goForward(int index) {
    if (index < 0 || index >= state.length) return;

    _pendingRestore = index + 1;
    ref.read(routerProvider).restore(state[index]);
  }

  void goBack(int levels) {
    final router = ref.read(routerProvider);
    for (var i = 0; i < levels && router.canPop(); i++) {
      router.pop();
    }
  }
}

/// How many screens sit under the current one, kept by
/// [NavigationDepthObserver].
final navigationDepthProvider = NotifierProvider<NavigationDepthNotifier, int>(
  NavigationDepthNotifier.new,
);

class NavigationDepthNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void _set(int depth) {
    if (depth == state) return;
    state = depth;
  }
}

/// Counts the full-screen routes on the root navigator (dialogs, sheets and
/// menus don't count) and logs each change with the app's memory use, to see
/// what a deep trail costs.
class NavigationDepthObserver extends NavigatorObserver {
  NavigationDepthObserver(this._ref);

  final Ref Function() _ref;
  var _pages = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) _changed(_pages + 1);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) _changed(_pages - 1);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) _changed(_pages - 1);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final added = newRoute is PageRoute ? 1 : 0;
    final removed = oldRoute is PageRoute ? 1 : 0;
    if (added != removed) _changed(_pages + added - removed);
  }

  void _changed(int pages) {
    _pages = pages < 0 ? 0 : pages;
    final depth = _pages > 0 ? _pages - 1 : 0;
    // Observers are called while the navigator updates; providers can't
    // change during a build.
    Future.microtask(() {
      final ref = _ref();
      if (ref.read(navigationDepthProvider) == depth) return;
      ref.read(navigationDepthProvider.notifier)._set(depth);
      _logMemory(ref, depth);
    });
  }
}

void _logMemory(Ref ref, int depth) {
  final images = PaintingBinding.instance.imageCache;
  final rss = switch (Platform.isAndroid || Platform.isIOS) {
    true => ' · app memory ${ProcessInfo.currentRss ~/ (1024 * 1024)} MB',
    false => '',
  };
  ref
      .read(loggerProvider)
      .info(
        'Navigation',
        'Depth $depth$rss · image cache '
            '${images.currentSizeBytes ~/ (1024 * 1024)} MB in '
            '${images.currentSize} images, ${images.liveImageCount} on screen',
      );
}

enum _StackChange { popped, same, navigated }

_StackChange _compare(RouteMatchList previous, RouteMatchList current) {
  final before = previous.matches;
  final after = current.matches;
  final shared = after.length < before.length ? after.length : before.length;

  for (var i = 0; i < shared; i++) {
    if (before[i].pageKey != after[i].pageKey) return _StackChange.navigated;
  }

  return switch (after.length - before.length) {
    < 0 => _StackChange.popped,
    0 => _StackChange.same,
    _ => _StackChange.navigated,
  };
}

/// Long-press target for back buttons: lists pages to jump back to and pages
/// the user went back from.
Future<void> showNavigationHistorySheet(BuildContext context, WidgetRef ref) {
  final router = ref.read(routerProvider);
  final forward = ref.read(navigationForwardProvider);
  final backMatches = router.routerDelegate.currentConfiguration.matches;
  final back = [
    for (var i = backMatches.length - 2; i >= 0; i--) backMatches[i],
  ];

  if (forward.isEmpty && back.isEmpty) return Future.value();

  final here = switch (backMatches.lastOrNull) {
    final match? => _describeMatch(context, match, null),
    null => null,
  };

  return Kurumi.showAppModalBottomSheet(
    context: context,
    builder: (sheetContext) {
      void close() => Navigator.of(sheetContext).pop();

      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                context.t.navigation_history.depth(n: back.length),
                style: Kurumi.themeOf(context).textTheme.titleMedium,
              ),
            ),
            if (forward.isNotEmpty) ...[
              _SectionHeader(context.t.navigation_history.forward),
              for (final (index, entry) in forward.indexed)
                ListTile(
                  leading: const Icon(Symbols.arrow_forward),
                  title: Text(_describeList(context, entry)),
                  onTap: () {
                    close();
                    ref
                        .read(navigationForwardProvider.notifier)
                        .goForward(index);
                  },
                ),
            ],
            if (here != null) ...[
              _SectionHeader(context.t.navigation_history.here),
              ListTile(
                leading: const Icon(Symbols.my_location),
                title: Text(here),
                trailing: Text('${back.length}'),
                enabled: false,
              ),
            ],
            if (back.isNotEmpty) ...[
              _SectionHeader(context.t.navigation_history.back),
              for (final (index, match) in back.indexed)
                ListTile(
                  leading: const Icon(Symbols.arrow_back),
                  title: Text(_describeMatch(context, match, null)),
                  // The level each step sits at, counting home as 0.
                  trailing: Text('${back.length - index - 1}'),
                  onTap: () {
                    close();
                    ref
                        .read(navigationForwardProvider.notifier)
                        .goBack(index + 1);
                  },
                ),
            ],
          ],
        ),
      );
    },
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        label,
        style: Kurumi.themeOf(context).textTheme.labelLarge,
      ),
    );
  }
}

String _describeList(BuildContext context, RouteMatchList list) =>
    switch (list.lastOrNull) {
      null => list.uri.path,
      final match => _describeMatch(context, match, list),
    };

String _describeMatch(
  BuildContext context,
  RouteMatchBase match,
  RouteMatchList? owner,
) {
  if (match is ImperativeRouteMatch) {
    return _describeList(context, match.matches);
  }

  final name = match is RouteMatch ? match.route.name : null;
  final uri = owner?.uri ?? Uri.parse(match.matchedLocation);
  final extra = owner?.extra;
  final query =
      uri.queryParameters[kInitialQueryKey] ?? uri.queryParameters['tags'];

  return switch (name) {
    '/details' || '/posts' => switch (extra) {
      DetailsRouteContext(:final posts, :final initialIndex)
          when initialIndex < posts.length =>
        '${context.t.navigation_history.post} #${posts[initialIndex].id}',
      _ => context.t.navigation_history.post,
    },
    '/search' || '/search_result' => switch (query) {
      final q? when q.isNotEmpty =>
        '${context.t.navigation_history.search}: $q',
      _ => context.t.navigation_history.search,
    },
    null || '/' => context.t.navigation_history.home,
    final n => _titleCase(n.split('/').last.replaceAll('_', ' ')),
  };
}

String _titleCase(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

/// Puts the number of screens under this one on a back button, from two
/// levels deep. The badge overlays the button, so nothing moves.
class NavigationDepthBadge extends ConsumerWidget {
  const NavigationDepthBadge({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final depth = ref.watch(navigationDepthProvider);

    return Badge(
      isLabelVisible: depth >= 2,
      label: Text('$depth'),
      offset: const Offset(4, -4),
      child: child,
    );
  }
}
