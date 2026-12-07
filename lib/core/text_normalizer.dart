// Text normalisation for the offline search.
//
// The same function is used (1) by tool/build_network.dart to precompute a
// search key for every place, and (2) on the phone for what the user types,
// so both sides are compared in exactly the same form.

const Map<String, String> _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'á': 'a',
  'ã': 'a',
  'ç': 'c',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'í': 'i',
  'ô': 'o',
  'ö': 'o',
  'ó': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ú': 'u',
  'ÿ': 'y',
  'œ': 'oe',
  'æ': 'ae',
};

/// Abbreviations expanded so "Av. Habib" matches "avenue habib".
const Map<String, String> _abbreviations = {
  'av': 'avenue',
  'bd': 'boulevard',
  'pl': 'place',
  'st': 'saint',
  'ste': 'sainte',
  'cte': 'cite',
  'univ': 'universite',
  'hop': 'hopital',
  'fac': 'faculte',
};

/// Words that carry no meaning for matching (articles, direction markers).
const Set<String> _stopWords = {'el', 'al', 'le', 'la', 'les', 'de', 'du', 'des', 'd', 'l', 'et', 'aller', 'retour'};

/// Step 1 — "display-level" cleaning: lowercase, no accents, no punctuation,
/// abbreviations expanded, single spaces. Keeps every word.
String basicNormalize(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final mapped = _accents[ch] ?? ch;
    // Keep latin letters and digits; everything else becomes a space.
    if (RegExp(r'[a-z0-9]').hasMatch(mapped)) {
      buffer.write(mapped);
    } else {
      buffer.write(' ');
    }
  }
  final words = buffer.toString().split(' ').where((w) => w.isNotEmpty).map((w) => _abbreviations[w] ?? w);
  return words.join(' ');
}

/// Step 2 — "phonetic" key that folds the common variants of Tunisian place
/// names written in Latin letters:
///   ou/oo → u, ch/sh → s, kh → k, dh → d, gh → g, q → k, y → i,
///   ph → f, w → u, doubled letters → single, e → a, articles removed.
/// Examples (see test/text_normalizer_test.dart):
///   "El Menzah" and "Menzeh" → "manza";  "Bab Saâdoun" and "bab sadoun" →
///   "bab sadun". The key is only used for matching, never displayed.
String searchKey(String input) {
  final words = basicNormalize(input).split(' ').where((w) => !_stopWords.contains(w));
  return words.map(_foldWord).where((w) => w.isNotEmpty).join(' ');
}

String _foldWord(String word) {
  var w = word;
  // Attached Arabic article: "elmenzah" → "menzah", "ennasr" stays (too risky).
  if (w.length > 5 && (w.startsWith('el') || w.startsWith('al'))) {
    // only when the rest looks like a separate word, e.g. "elmenzah"
    final rest = w.substring(2);
    if (_looksLikeKnownStart(rest)) w = rest;
  }
  w = w
      .replaceAll('ou', 'u')
      .replaceAll('oo', 'u')
      .replaceAll('sh', 's')
      .replaceAll('ch', 's')
      .replaceAll('kh', 'k')
      .replaceAll('dh', 'd')
      .replaceAll('gh', 'g')
      .replaceAll('ph', 'f')
      .replaceAll('q', 'k')
      .replaceAll('y', 'i')
      .replaceAll('w', 'u');
  // Collapse doubled letters: "hammam" → "hamam", "saadoun" → "sadun".
  final out = StringBuffer();
  for (var i = 0; i < w.length; i++) {
    if (i > 0 && w[i] == w[i - 1]) continue;
    out.write(w[i]);
  }
  w = out.toString();
  // Final "e"/"a"/"h" vowel noise: "menzeh" ≈ "menzah" ≈ "menza".
  w = w.replaceAll(RegExp(r'(ah|eh|e)$'), 'a');
  // Inner "e" and "a" are often interchangeable in transliteration.
  w = w.replaceAll('e', 'a');
  return w;
}

bool _looksLikeKnownStart(String rest) => rest.length >= 4 && !rest.startsWith('a') && !rest.startsWith('e');
