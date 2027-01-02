// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../configs/config/providers.dart';
import '../../../tag/providers.dart';
import '../providers/favorite_tags_notifier.dart';
import '../types/favorite_tag.dart';

const _kParallelChecks = 4;

/// Searches each saved tag on the site and offers to remove the ones that
/// find no posts. Tags that can't be counted (raw queries, sites without
/// search pages, failed requests) are left alone.
class VerifyFavoriteTagsDialog extends ConsumerStatefulWidget {
  const VerifyFavoriteTagsDialog({required this.tags, super.key});

  final List<FavoriteTag> tags;

  @override
  ConsumerState<VerifyFavoriteTagsDialog> createState() =>
      _VerifyFavoriteTagsDialogState();
}

class _VerifyFavoriteTagsDialogState
    extends ConsumerState<VerifyFavoriteTagsDialog> {
  late final _checkable = [
    for (final t in widget.tags)
      if (t.queryType == null && !t.name.contains(' ')) t,
  ];
  final _empty = <FavoriteTag>[];
  final _selected = <String>{};
  var _checked = 0;
  var _unchecked = 0;
  var _done = false;
  var _cancelled = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final auth = ref.readConfigAuth;
    final counts = ref.read(exactTagCountsProvider.notifier);
    var next = 0;

    Future<void> worker() async {
      while (!_cancelled && next < _checkable.length) {
        final tag = _checkable[next++];
        final count = await counts.fetch(auth, tag.name);
        if (!mounted) return;
        setState(() {
          _checked++;
          switch (count) {
            case 0:
              _empty.add(tag);
              _selected.add(tag.name);
            case null:
              _unchecked++;
            case _:
          }
        });
      }
    }

    await Future.wait([for (var i = 0; i < _kParallelChecks; i++) worker()]);
    if (mounted) setState(() => _done = true);
  }

  Future<void> _remove() async {
    final tags = [
      for (final t in _empty)
        if (_selected.contains(t.name)) t,
    ];
    await ref.read(favoriteTagsProvider.notifier).removeAll(tags);
    if (!mounted) return;
    Navigator.of(context).pop();
    Kurumi.showSimpleSnackBar(
      context: context,
      content: Text(context.t.favorite_tags.verify.removed(n: tags.length)),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.t.favorite_tags.verify;
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final skipped = widget.tags.length - _checkable.length + _unchecked;
    final total = _checkable.length;

    return AlertDialog(
      title: Text(strings.title),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(
              value: total == 0 ? 1 : _checked / total,
            ),
            const SizedBox(height: 12),
            Text(
              _done
                  ? strings.summary(n: _empty.length, skipped: skipped)
                  : strings.checking(n: _checked, total: total),
            ),
            if (_empty.isNotEmpty) ...[
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final tag in _empty)
                      CheckboxListTile(
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _selected.contains(tag.name),
                        title: Text(tag.name),
                        onChanged: (v) => setState(
                          () => v ?? false
                              ? _selected.add(tag.name)
                              : _selected.remove(tag.name),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            _cancelled = true;
            Navigator.of(context).pop();
          },
          child: Text(
            _done
                ? context.t.generic.action.ok
                : context.t.generic.action.cancel,
          ),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
          ),
          icon: const Icon(Symbols.delete),
          label: Text(strings.remove(n: _selected.length)),
          onPressed: _done && _selected.isNotEmpty ? _remove : null,
        ),
      ],
    );
  }
}
