String pluralizeFrench(int count, String singular, [String? plural]) => '$count ${count > 1 ? (plural ?? '${singular}s') : singular}';

String describeUserInitials(String displayName) {
  final nameWords = displayName.trim().split(RegExp(r'\s+')).where((nameWord) => nameWord.isNotEmpty).toList();
  if (nameWords.isEmpty) {
    return '?';
  }
  return nameWords.take(2).map((nameWord) => nameWord.substring(0, 1).toUpperCase()).join();
}

const Map<String, String> _accentFreeLetters = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', 'æ': 'ae', 'ç': 'c',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e', 'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ñ': 'n', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'œ': 'oe', 'ù': 'u',
  'ú': 'u', 'û': 'u', 'ü': 'u', 'ý': 'y', 'ÿ': 'y',
};

String foldAccentsAndCase(String text) =>
    text.toLowerCase().split('').map((character) => _accentFreeLetters[character] ?? character).join();
