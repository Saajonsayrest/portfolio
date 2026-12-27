// Loose text matching for the command palette. PURE DART.

/// How well [query] matches [text]. Null when it does not match. A higher number is a better match.
///
/// The query is split into words and every word has to match. A word matches best as an exact run
/// of letters, better still at the start of the text or of a word. Failing that it matches as
/// letters in the same order with gaps between them (so `wp` finds `WiPray`).
/// An empty query matches everything and scores 0.
int? fuzzyScore(String query, String text) {
  final terms = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .toList();
  if (terms.isEmpty) {
    return 0;
  }
  final haystack = text.toLowerCase();
  var total = 0;
  for (final term in terms) {
    final one = _termScore(term, haystack);
    if (one == null) {
      return null;
    }
    total += one;
  }
  return total;
}

int? _termScore(String term, String text) {
  final at = text.indexOf(term);
  if (at >= 0) {
    // An exact run always beats letters with gaps: even with the worst penalties on a long
    // text this stays above the highest gap score.
    var score = 1000 - at * 8 - (text.length - term.length);
    if (at == 0) {
      score += 400;
    } else if (_startsWord(text, at)) {
      score += 200;
    }
    return score;
  }

  var score = 200;
  var from = 0;
  var previous = -2;
  for (var i = 0; i < term.length; i++) {
    final found = text.indexOf(term[i], from);
    if (found < 0) {
      return null;
    }
    if (found == previous + 1) {
      score += 20;
    }
    if (_startsWord(text, found)) {
      score += 15;
    }
    score -= found - from;
    previous = found;
    from = found + 1;
  }
  return score;
}

bool _startsWord(String text, int index) {
  if (index == 0) {
    return true;
  }
  final before = text.codeUnitAt(index - 1);
  final isLetterOrDigit =
      (before >= 0x30 && before <= 0x39) ||
      (before >= 0x61 && before <= 0x7a) ||
      before > 0x7f;
  return !isLetterOrDigit;
}
