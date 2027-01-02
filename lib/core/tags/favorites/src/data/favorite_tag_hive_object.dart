// Package imports:
import 'package:hive_ce/hive.dart';

// Project imports:
import '../../../../search/selected_tags/types.dart';
import '../types/favorite_tag.dart';

class FavoriteTagHiveObject extends HiveObject {
  FavoriteTagHiveObject({
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.labels,
    this.queryType,
    this.profileIds,
  });

  String name;
  DateTime createdAt;
  DateTime? updatedAt;
  List<String>? labels;
  String? queryType;
  List<int>? profileIds;
}

FavoriteTag favoriteTagHiveObjectToFavoriteTag(FavoriteTagHiveObject obj) {
  return FavoriteTag(
    name: obj.name,
    createdAt: obj.createdAt,
    updatedAt: obj.updatedAt,
    labels: obj.labels,
    queryType: parseQueryType(obj.queryType),
    profileIds: obj.profileIds,
  );
}

FavoriteTagHiveObject favoriteTagToFavoriteTagHiveObject(FavoriteTag tag) {
  return FavoriteTagHiveObject(
    name: tag.name,
    createdAt: tag.createdAt,
    updatedAt: tag.updatedAt,
    labels: tag.labels,
    queryType: tag.queryType?.name,
    profileIds: tag.profileIds,
  );
}
