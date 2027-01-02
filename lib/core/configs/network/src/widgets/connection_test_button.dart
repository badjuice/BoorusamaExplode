// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../errors/types.dart';
import '../../../../posts/post/providers.dart';
import '../../../../posts/post/types.dart';
import '../../../config/data.dart';
import '../../../config/types.dart';
import '../../../create/providers.dart';

const _kTimeout = Duration(seconds: 20);

sealed class ConnectionTestResult {
  const ConnectionTestResult();
}

final class ConnectionOk extends ConnectionTestResult {
  const ConnectionOk({required this.elapsed, required this.hasPosts});

  final Duration elapsed;
  final bool hasPosts;
}

final class ConnectionHttpError extends ConnectionTestResult {
  const ConnectionHttpError({required this.elapsed, required this.code});

  final Duration elapsed;
  final int code;
}

final class ConnectionFailed extends ConnectionTestResult {
  const ConnectionFailed(this.error);

  final String error;
}

final class ConnectionTimedOut extends ConnectionTestResult {
  const ConnectionTimedOut();
}

/// Asks the site for one post with [config], the way browsing would, so the
/// address, login, proxy and protocol settings are all part of the test.
Future<ConnectionTestResult> testConnection(
  Ref ref,
  BooruConfig config,
) async {
  final watch = Stopwatch()..start();
  try {
    final result = await ref
        .read(postRepoProvider(config.search))
        .getPosts('', 1, limit: 1)
        .run()
        .timeout(_kTimeout);

    return switch (result) {
      Right(value: PostResult(:final posts)) => ConnectionOk(
        elapsed: watch.elapsed,
        hasPosts: posts.isNotEmpty,
      ),
      Left(value: ServerError(httpStatusCode: final code?)) =>
        ConnectionHttpError(elapsed: watch.elapsed, code: code),
      Left(:final value) => ConnectionFailed(value.message),
    };
  } on TimeoutException {
    return const ConnectionTimedOut();
  } catch (e) {
    return ConnectionFailed(e.toString());
  }
}

final connectionTestProvider =
    AsyncNotifierProvider.autoDispose<
      ConnectionTestNotifier,
      ConnectionTestResult?
    >(ConnectionTestNotifier.new);

class ConnectionTestNotifier
    extends AutoDisposeAsyncNotifier<ConnectionTestResult?> {
  @override
  Future<ConnectionTestResult?> build() async => null;

  Future<void> run(BooruConfig config) async {
    state = const AsyncLoading();
    state = AsyncData(await testConnection(ref, config));
  }
}

class ConnectionTestButton extends ConsumerWidget {
  const ConnectionTestButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.t.booru.network.connection_test;
    final state = ref.watch(connectionTestProvider);
    final testing = state is AsyncLoading;
    final colorScheme = Kurumi.themeOf(context).colorScheme;

    final (text, color) = switch (state) {
      AsyncData(value: ConnectionOk(:final elapsed, hasPosts: true)) => (
        strings.ok(ms: elapsed.inMilliseconds),
        colorScheme.primary,
      ),
      AsyncData(value: ConnectionOk(:final elapsed, hasPosts: false)) => (
        strings.empty(ms: elapsed.inMilliseconds),
        colorScheme.tertiary,
      ),
      AsyncData(value: ConnectionHttpError(:final elapsed, :final code)) => (
        strings.http_error(code: code, ms: elapsed.inMilliseconds),
        colorScheme.error,
      ),
      AsyncData(value: ConnectionFailed(:final error)) => (
        strings.failed(error: error),
        colorScheme.error,
      ),
      AsyncData(value: ConnectionTimedOut()) => (
        strings.timeout(s: _kTimeout.inSeconds),
        colorScheme.error,
      ),
      _ => ('', colorScheme.onSurfaceVariant),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.tonal(
          onPressed: testing ? null : () => _run(ref),
          child: Text(testing ? strings.testing : strings.action),
        ),
        // Two lines are kept for the result, so it appearing doesn't move
        // the settings below.
        SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(color: color),
            ),
          ),
        ),
      ],
    );
  }

  void _run(WidgetRef ref) {
    final id = ref.read(editBooruConfigIdProvider);
    final config = switch (ref
        .read(editBooruConfigProvider(id))
        .toBooruConfig(id: id.id)) {
      final edited? => edited,
      null => ref.read(initialBooruConfigProvider),
    };
    unawaited(ref.read(connectionTestProvider.notifier).run(config));
  }
}
