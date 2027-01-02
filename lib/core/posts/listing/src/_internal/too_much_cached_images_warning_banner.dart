// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/filesystem.dart';
import '../../../../../foundation/utils/file_utils.dart';
import '../../../../cache/persistent/providers.dart';
import '../../../../images/providers.dart';
import '../../../../router.dart';

const _kHideImageCacheWarningKey = 'hide_image_cache_warning';
const _kSnoozeImageCacheWarningKey = 'snooze_image_cache_warning_until';
const _kSnooze = Duration(days: 3);

/// Asked at most once per app run, from whichever list opens first.
var _askedThisRun = false;

/// Offers to clear a large image cache in a dialog, once, instead of a
/// banner on every list. Takes no space in the list.
class TooMuchCachedImagesWarningBanner extends ConsumerStatefulWidget {
  const TooMuchCachedImagesWarningBanner({
    required this.threshold,
    super.key,
  });

  final int threshold;

  @override
  ConsumerState<TooMuchCachedImagesWarningBanner> createState() =>
      _TooMuchCachedImagesWarningBannerState();
}

class _TooMuchCachedImagesWarningBannerState
    extends ConsumerState<TooMuchCachedImagesWarningBanner> {
  @override
  void initState() {
    super.initState();
    if (_askedThisRun) return;
    _askedThisRun = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeAsk());
  }

  Future<void> _maybeAsk() async {
    final store = ref.read(persistentCacheStoreProvider);
    if (store.get(_kHideImageCacheWarningKey) == 'true') return;
    final snoozedUntil = DateTime.tryParse(
      store.get(_kSnoozeImageCacheWarningKey) ?? '',
    );
    if (snoozedUntil != null && DateTime.now().isBefore(snoozedUntil)) return;

    final size = (await getImageCacheSize(ref.read(appFileSystemProvider)))
        .size;
    if (size <= widget.threshold || !mounted) return;

    final t = context.t.cache.image.reminder;
    final choice = await showDialog<_Choice>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.title),
        content: Text(t.prompt(size: Filesize.parse(size))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(_Choice.never),
            child: Text(context.t.reminder.dont_show_again),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_Choice.later),
            child: Text(t.later),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_Choice.clear),
            child: Text(context.t.settings.performance.clear_cache),
          ),
        ],
      ),
    );

    switch (choice) {
      case _Choice.never:
        await store.put(_kHideImageCacheWarningKey, 'true');
      case _Choice.later || null:
        await store.put(
          _kSnoozeImageCacheWarningKey,
          DateTime.now().add(_kSnooze).toIso8601String(),
        );
      case _Choice.clear:
        final success = await clearImageCache(
          ref.read(defaultImageCacheManagerProvider),
        );
        final c = ref.read(appNavigationProvider).navigatorKey.currentContext;
        if (c == null || !c.mounted) return;
        if (success) {
          Kurumi.showSuccessToast(c, c.t.cache.image.reminder.cleared);
        } else {
          Kurumi.showErrorToast(c, c.t.cache.image.reminder.failed);
        }
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

enum _Choice { never, later, clear }
