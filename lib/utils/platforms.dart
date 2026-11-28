/// Puts the user's chosen platforms in a stable, familiar order. Falls back
/// to a default set if none were selected.
List<String> orderedPlatforms(Set<String> selected) {
  const known = [
    'Instagram',
    'TikTok',
    'X / Twitter',
    'YouTube',
    'Facebook',
    'Threads',
  ];
  final list = known.where(selected.contains).toList();
  list.addAll(selected.where((p) => !known.contains(p)));
  return list.isEmpty
      ? ['Instagram', 'TikTok', 'X / Twitter', 'YouTube']
      : list;
}
