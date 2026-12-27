// Dart imports:
import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

// Package imports:
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One per site: every post lookup of every bulk download and link import
/// for that site goes through it, so they share one request budget.
final siteLookupGateProvider = Provider.family<SiteLookupGate, String>(
  (ref, siteUrl) => SiteLookupGate(),
);

/// Thrown by a lookup when the site answered that it is busy, so the gate
/// waits and tries it again.
class SiteBusyException implements Exception {
  const SiteBusyException({this.retryAfter});

  final Duration? retryAfter;
}

const _kBusyCodes = {429, 503};
const kMaxBusyRetries = 6;

Duration? busyRetryAfter(Object error) => switch (error) {
  SiteBusyException(:final retryAfter) => retryAfter ?? Duration.zero,
  DioException(:final response?)
      when _kBusyCodes.contains(
        response.statusCode,
      ) =>
    parseRetryAfter(response.headers.value('retry-after')) ?? Duration.zero,
  _ => null,
};

bool isBusyStatus(int? code) => _kBusyCodes.contains(code);

Duration? parseRetryAfter(String? value) => switch (int.tryParse(
  value?.trim() ?? '',
)) {
  final s? when s >= 0 => Duration(seconds: s),
  _ => null,
};

/// 15 s, 30 s, 1 min... capped at 5 min, or longer if the site asked.
Duration busyBackoff(int attempt, Duration asked) {
  final ours = Duration(
    seconds: math.min(15 * math.pow(2, attempt).toInt(), 300),
  );
  return asked > ours ? asked : ours;
}

class SiteLookupGate {
  var _active = 0;
  final _waiting = Queue<Completer<void>>();
  var _resumeAt = DateTime.fromMillisecondsSinceEpoch(0);
  var _lastStart = DateTime.fromMillisecondsSinceEpoch(0);

  /// Runs [lookup] with at most [slots] lookups at once and [spacing]
  /// between starts. When the site says it is busy, every lookup of the
  /// site pauses, then this one is tried again, up to [kMaxBusyRetries].
  Future<T> run<T>(
    Future<T> Function() lookup, {
    required int slots,
    required Duration spacing,
    void Function(Duration wait, int attempt)? onBusy,
  }) async {
    for (var attempt = 0; ; attempt++) {
      await _acquire(math.max(slots, 1));
      try {
        await _waitTurn(spacing);
        return await lookup();
      } catch (e) {
        final asked = busyRetryAfter(e);
        if (asked == null || attempt >= kMaxBusyRetries) rethrow;
        final wait = busyBackoff(attempt, asked);
        final until = clock.now().add(wait);
        if (until.isAfter(_resumeAt)) _resumeAt = until;
        onBusy?.call(wait, attempt + 1);
      } finally {
        _release();
      }
    }
  }

  Future<void> _acquire(int slots) async {
    while (_active >= slots) {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    }
    _active++;
  }

  void _release() {
    _active--;
    if (_waiting.isNotEmpty) _waiting.removeFirst().complete();
  }

  Future<void> _waitTurn(Duration spacing) async {
    while (true) {
      final next = _lastStart.add(spacing);
      final at = next.isAfter(_resumeAt) ? next : _resumeAt;
      final wait = at.difference(clock.now());
      if (wait <= Duration.zero) break;
      await Future<void>.delayed(wait);
    }
    _lastStart = clock.now();
  }
}
