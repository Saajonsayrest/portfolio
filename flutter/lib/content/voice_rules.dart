// The "Banned" list of plan/05-copy.md as code. PURE DART.
// test/content_test.dart runs every visible sentence of the site through [voiceProblems].

/// Company names that contain a banned word on purpose.
const List<String> _properNames = <String>[
  'Webpoint Solutions',
  'EKbana Solutions',
];

final List<(String, RegExp)> _bannedWords = <(String, RegExp)>[
  for (final entry in <String, String>{
    'leverage': r'\bleverag',
    'spearheaded': r'\bspearhead',
    'utilise': r'\butili[sz]',
    'robust': r'\brobust',
    'seamless': r'\bseamless',
    'cutting edge': r'cutting[ -]edge',
    'passionate': r'\bpassionate',
    'delve': r'\bdelv(e|ing)\b',
    'showcase': r'\bshowcas',
    'meticulous': r'\bmeticulous',
    'pivotal': r'\bpivotal',
    'testament': r'\btestament',
    'furthermore': r'\bfurthermore',
    'moreover': r'\bmoreover',
    'elevate': r'\belevat',
    'unlock': r'\bunlock',
    'empower': r'\bempower',
    'journey': r'\bjourney',
    'crafted': r'\bcrafted',
    'bespoke': r'\bbespoke',
    'world-class': r'world[ -]class',
    'game-changer': r'game[ -]changer',
    'next-level': r'next[ -]level',
    'effortless': r'\beffortless',
    'innovative': r'\binnovati',
    'solutions': r'\bsolutions\b',
    'synergy': r'\bsynerg',
    'best-in-class': r'best[ -]in[ -]class',
    'pixel-perfect': r'pixel[ -]perfect',
    'bring your vision to life': r'bring your vision to life',
    'fast-paced world': r'fast[ -]paced world',
    'look no further': r'look no further',
    'not just X but Y': r'\bnot just\b.*\bbut\b',
  }.entries)
    (entry.key, RegExp(entry.value, caseSensitive: false)),
];

/// Returns one line per rule that [text] breaks. Empty means the text is clean.
List<String> voiceProblems(String text) {
  var clean = text;
  for (final name in _properNames) {
    clean = clean.replaceAll(name, '');
  }
  final problems = <String>[];
  for (final (name, pattern) in _bannedWords) {
    if (pattern.hasMatch(clean)) {
      problems.add('banned word or shape "$name"');
    }
  }
  if (clean.contains('—')) problems.add('em dash');
  if (clean.contains('–')) problems.add('en dash');
  if (clean.contains(';')) problems.add('semicolon');
  if (clean.contains(':')) problems.add('colon inside a sentence');
  if (clean.contains('!')) problems.add('exclamation mark');
  return problems;
}
