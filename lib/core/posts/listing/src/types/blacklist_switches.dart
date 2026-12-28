/// The disabled set after a grid flipped its switches: tags it knows take
/// their new state, tags it never saw keep theirs.
Set<String> applyBlacklistSwitches(
  Set<String> disabled,
  Map<String, bool> filters,
) => {
  for (final tag in disabled)
    if (!filters.containsKey(tag)) tag,
  for (final MapEntry(key: tag, value: active) in filters.entries)
    if (!active) tag,
};
