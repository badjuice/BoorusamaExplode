// Package imports:
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../search/selected_tags/types.dart';
import '../types/favorite_tag.dart';
import 'providers.dart';

final favoriteTagsProvider =
    NotifierProvider<FavoriteTagsNotifier, List<FavoriteTag>>(
      FavoriteTagsNotifier.new,
      dependencies: [
        favoriteTagRepoProvider,
      ],
    );

final favoriteTagLabelsProvider = Provider<List<String>>((ref) {
  final tags = ref.watch(favoriteTagsProvider);
  final tagLabels = tags.expand((e) => e.labels ?? <String>[]).toSet();

  final labels = tagLabels.toList()..sort();

  return labels;
});

/// Saved tags of the current profile. Tags keep the profiles they were saved
/// from; removing one here only takes it off this profile while others
/// still have it.
class FavoriteTagsNotifier extends Notifier<List<FavoriteTag>> {
  int? _profile;

  @override
  List<FavoriteTag> build() {
    _profile = ref.watch(
      favoriteTagProfilesProvider.select((p) => p.current),
    );
    load();
    return [];
  }

  Future<FavoriteTagRepository> get repo =>
      ref.read(favoriteTagRepoProvider.future);

  List<int>? get _newTagProfiles => switch (_profile) {
    final id? => [id],
    null => null,
  };

  Future<void> load() => _refresh(null);

  /// Adds this profile to a tag saved from other profiles.
  Future<bool> _share(FavoriteTagRepository repo, FavoriteTag tag) async {
    final id = _profile;
    if (id == null || tag.visibleIn(id)) return false;
    await repo.updateFirst(
      tag.name,
      tag.copyWith(profileIds: () => {...?tag.profileIds, id}.toList()),
    );
    return true;
  }

  Future<bool> add(
    String tag, {
    List<String>? labels,
    void Function(String tag)? onDuplicate,
    bool? isRaw,
  }) async {
    if (tag.isEmpty) return false;

    // If a tag length is larger than 255 characters, we will not add it.
    // This is a limitation of Hive.
    if (tag.length > 255) return false;

    final repo = await this.repo;
    final existing = await repo.getFirst(tag);

    if (existing != null) {
      if (await _share(repo, existing)) {
        await _refresh(repo);
        return true;
      }
      onDuplicate?.call(existing.name);
      return false;
    }

    await repo.create(
      name: tag,
      labels: labels != null && labels.isNotEmpty
          ? labels
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toSet()
                .toList()
          : null,
      queryType: (isRaw ?? false) ? QueryType.simple : null,
      profileIds: _newTagProfiles,
    );

    await _refresh(repo);
    return true;
  }

  Future<bool> update(String tag, FavoriteTag newTag) async {
    if (tag.isEmpty || newTag.name.isEmpty || newTag.name.length > 255) {
      return false;
    }

    final duplicate = state.firstWhereOrNull(
      (e) => e.name == newTag.name && e.name != tag,
    );
    if (duplicate != null) return false;

    final repo = await this.repo;
    final targetTag = await repo.getFirst(tag);
    if (newTag.name != tag && await repo.getFirst(newTag.name) != null) {
      return false;
    }

    if (targetTag != null) {
      await repo.updateFirst(
        tag,
        newTag.copyWith(profileIds: () => targetTag.profileIds).ensureValid(),
      );

      await _refresh(repo);
      return true;
    }

    return false;
  }

  Future<FavoriteTag?> remove(String name) async {
    if (name.isEmpty) return null;

    final repo = await this.repo;
    final tag = await repo.getFirst(name);

    final others = switch ((tag, _profile)) {
      (final t?, final id?) => [
        for (final p
            in t.profileIds ?? ref.read(favoriteTagProfilesProvider).all)
          if (p != id) p,
      ],
      _ => const <int>[],
    };
    if (tag != null && others.isNotEmpty) {
      await repo.updateFirst(tag.name, tag.copyWith(profileIds: () => others));
      await _refresh(repo);
      return tag;
    }

    if (tag != null) {
      final deleted = await repo.deleteFirst(tag.name);

      if (deleted != null) {
        await _refresh(repo);
        return deleted;
      }
    }

    return null;
  }

  Future<bool> restore(FavoriteTag tag) async {
    final repo = await this.repo;
    // Removed from this profile only: the same record is still there for
    // the others, so put this profile back on it.
    if (await repo.getFirst(tag.name) case final current?
        when _profile != null &&
            !current.visibleIn(_profile) &&
            current.createdAt == tag.createdAt) {
      await repo.updateFirst(tag.name, tag);
      await _refresh(repo);
      return true;
    }
    final restored = await repo.restore(tag);
    await _refresh(repo);
    return restored != null;
  }

  Future<void> renameLabel(String oldLabel, String newLabel) async {
    final normalized = newLabel.trim();
    if (oldLabel.isEmpty || normalized.isEmpty || oldLabel == normalized) {
      return;
    }

    await _replaceLabel(oldLabel, normalized);
  }

  Future<void> mergeLabel(String sourceLabel, String targetLabel) async {
    final normalized = targetLabel.trim();
    if (sourceLabel.isEmpty ||
        normalized.isEmpty ||
        sourceLabel == normalized) {
      return;
    }

    await _replaceLabel(sourceLabel, normalized);
  }

  Future<void> removeLabelFromAll(String label) async {
    if (label.isEmpty) return;

    final repo = await this.repo;
    final affected = state.where((tag) => tag.labels?.contains(label) ?? false);

    for (final tag in affected) {
      final labels = [...?tag.labels]..removeWhere((e) => e == label);
      await repo.updateFirst(
        tag.name,
        tag.copyWith(labels: () => labels.isEmpty ? null : labels),
      );
    }

    await _refresh(repo);
  }

  Future<void> _replaceLabel(String oldLabel, String newLabel) async {
    final repo = await this.repo;
    final affected = state.where(
      (tag) => tag.labels?.contains(oldLabel) ?? false,
    );

    for (final tag in affected) {
      final labels = {
        for (final label in tag.labels ?? const <String>[])
          if (label == oldLabel) newLabel else label,
      }.toList();

      await repo.updateFirst(
        tag.name,
        tag.copyWith(labels: () => labels),
      );
    }

    await _refresh(repo);
  }

  Future<void> import(String tagString) async {
    if (tagString.isEmpty) return;

    final repo = await this.repo;
    final tags = tagString.split(' ').where((t) => t.isNotEmpty);
    for (final t in tags) {
      switch (await repo.getFirst(t)) {
        case final existing?:
          await _share(repo, existing);
        case null:
          await repo.create(name: t, profileIds: _newTagProfiles);
      }
    }

    await _refresh(repo);
  }

  Future<void> export({
    required void Function(String tagString) onDone,
  }) async {
    final tagString = state.map((e) => e.name).join(' ');

    onDone(tagString);
  }

  Future<void> _refresh(FavoriteTagRepository? repo) async {
    final tags = await (repo ?? await this.repo).getAll();
    state = [
      for (final t in tags)
        if (t.visibleIn(_profile)) t,
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<void> removeAll(Iterable<FavoriteTag> tags) async {
    for (final tag in tags) {
      await remove(tag.name);
    }
  }
}
