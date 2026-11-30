// Player name filter for the online leaderboard (Turkish + English).
//
// Names are normalized first, so common tricks still match:
// "S1KT1R", "s.i.k.t.i.r", "sssiktir", "ŞİKTİR" → "siktir".
// Two lists: long, distinctive roots are banned anywhere in the name;
// short words (which also occur inside innocent words, e.g. "am" in
// "Kamil") only as a whole word.

abstract final class NameFilter {
  /// Banned anywhere in the name (after normalization).
  static const bannedParts = [
    // Turkish
    // (Roots that also occur in real names stay out of this list, e.g.
    // "anan" in Canan, "nazi" in Nazım, "sikim" in Işıkım.)
    'orospu', 'orspu', 'oruspu', 'kahpe', 'siktir', 'sikis', 'sikik',
    'sikeyim', 'sikiyim', 'sikerim', 'sikdir', 'yarrak', 'yarak',
    'amcik', 'aminak', 'aminako', 'amk', 'pezevenk', 'pezeveng', 'gavat',
    'kavat', 'ibne', 'pust', 'kaltak', 'surtuk', 'fahise', 'kerhane',
    'gotveren', 'gotunu', 'gotune', 'gotlek', 'yavsak', 'serefsiz',
    'dalyarak', 'tasak', 'dasak', 'ananı', 'bacini', 'bacina',
    'avradini', 'sokayim',
    // English
    'fuck', 'shit', 'bitch', 'cunt', 'nigger', 'nigga', 'whore',
    'faggot', 'slut', 'bastard', 'asshole', 'dickhead', 'motherf',
    'retard', 'penis', 'vagina', 'porn', 'hitler',
  ];

  /// Banned only as a whole word.
  static const bannedWords = [
    'sik',
    'am',
    'got',
    'oc',
    'aq',
    'mk',
    'amq',
    'sg',
    'siq',
    'pic',
    'anan',
    'amina',
    'dick',
    'ass',
    'fag',
    'cock',
    'tits',
    'sex',
    'seks',
    'rape',
    'nazi',
  ];

  /// Whether [name] must not be shown to other players.
  static bool isOffensive(String name) {
    final words = _words(name);
    if (words.isEmpty) return false;
    final joined = words.join();
    for (final part in bannedParts) {
      if (joined.contains(_normalize(part))) return true;
    }
    final short = {for (final w in bannedWords) _normalize(w)};
    // Each word, and the name written letter by letter ("s i k").
    return words.any(short.contains) || short.contains(joined);
  }

  static List<String> _words(String name) => [
    for (final w in name.split(RegExp(r'[\s_\-]+')))
      if (_normalize(w).isNotEmpty) _normalize(w),
  ];

  static const _letters = {
    'ç': 'c', 'ğ': 'g', 'ı': 'i', 'i̇': 'i', 'ö': 'o', 'ş': 's', 'ü': 'u',
    'â': 'a', 'î': 'i', 'û': 'u', 'é': 'e', 'è': 'e', 'á': 'a', 'à': 'a',
    // Look-alike digits and symbols.
    '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't', '8': 'b',
    '@': 'a', r'$': 's', '!': 'i', '|': 'i', '€': 'e',
  };

  /// Lowercase (Turkish İ/I aware), look-alikes replaced, only a–z kept,
  /// repeated letters collapsed ("siiiktir" → "siktir").
  static String _normalize(String s) {
    final lower = s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
    final b = StringBuffer();
    String? last;
    for (final ch in lower.split('')) {
      final c = _letters[ch] ?? ch;
      if (!RegExp('[a-z]').hasMatch(c)) continue;
      if (c == last) continue;
      b.write(c);
      last = c;
    }
    return b.toString();
  }
}
