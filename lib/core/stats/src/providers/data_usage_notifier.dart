// Dart imports:
import 'dart:io';

// Package imports:
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../foundation/networking/network_provider.dart';
import '../../../cache/misc_data_store.dart';
import '../types/data_usage.dart';
import '../types/download_stats.dart';

const _kDataUsageKey = 'stats_data_usage';

final dataUsageProvider = NotifierProvider<DataUsageNotifier, DataUsage>(
  DataUsageNotifier.new,
);

class DataUsageNotifier extends Notifier<DataUsage> {
  @override
  DataUsage build() => DataUsage.fromJsonString(
    ref.watch(miscDataStoreProvider).get(_kDataUsageKey),
  );

  /// Adds a finished download's file to this month's tally, under the
  /// connection in use as it finished.
  Future<void> recordFile(String? path) async {
    if (path == null) return;

    final bytes = await _lengthOf(path);
    if (bytes == null) return;

    final connection = switch (await _connections()) {
      final c
          when c.contains(ConnectivityResult.wifi) ||
              c.contains(ConnectivityResult.ethernet) =>
        ConnectionKind.wifi,
      final c when c.contains(ConnectivityResult.mobile) =>
        ConnectionKind.mobile,
      _ => ConnectionKind.other,
    };

    state = state.add(monthKey(DateTime.now()), connection, bytes);
    await ref
        .read(miscDataStoreProvider)
        .put(
          _kDataUsageKey,
          state.toJsonString(),
        );
  }

  Future<List<ConnectivityResult>> _connections() async {
    try {
      return await ref.read(currentConnectivityProvider.future);
    } catch (_) {
      return const [];
    }
  }
}

Future<int?> _lengthOf(String path) async {
  try {
    return await File(path).length();
  } on FileSystemException {
    return null;
  }
}
