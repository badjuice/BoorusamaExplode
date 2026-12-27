const _kPostsPerPageSteps = [10, 20, 30, 40, 50, 60, 80, 100, 120, 150, 200];

/// Choices for posts per page; a saved value from the old one-by-one picker is
/// kept in the list so it still shows as selected.
List<int> getPostsPerPagePossibleValue([int? current]) => [
  ...{..._kPostsPerPageSteps, ?current},
]..sort();
