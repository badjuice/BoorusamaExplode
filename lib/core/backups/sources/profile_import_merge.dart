// Project imports:
import '../../configs/config/types.dart';

enum ProfileImportMode { add, replace }

/// Profiles from [incoming] that are not already in [existing], with new ids
/// after the highest existing one. A profile counts as present when another
/// one has the same engine and site address.
List<BooruConfig> profilesToAdd(
  List<BooruConfig> existing,
  List<BooruConfig> incoming,
) {
  final seen = {for (final c in existing) _key(c)};
  var nextId = existing.fold(0, (max, c) => c.id > max ? c.id : max) + 1;

  return [
    for (final c in incoming)
      if (seen.add(_key(c)))
        BooruConfig.fromJson({...c.toJson(), 'id': nextId++}),
  ];
}

String _key(BooruConfig c) {
  final uri = Uri.tryParse(c.url.trim().toLowerCase());
  final host = (uri?.host ?? c.url).replaceFirst(RegExp(r'^www\.'), '');
  return '${c.booruId}|$host${uri?.path.replaceAll(RegExp(r'/+$'), '') ?? ''}';
}
