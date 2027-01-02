enum FavoriteTagsSortType {
  recentlyAdded,
  oldestAdded,
  recentlyUpdated,
  nameAZ,
  nameZA,
  mostPosts,
  fewestPosts,
  shortestName,
  longestName;

  /// Sorts that need each tag's post count from the site.
  bool get byPostCount => this == mostPosts || this == fewestPosts;
}
