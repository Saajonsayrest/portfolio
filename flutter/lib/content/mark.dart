// The mark of the site: an S, for Sajon, as one even line with round ends. PURE DART: the HTML bar and
// the start page draw it as SVG, and lib/widgets/site_mark.dart draws it in Flutter, for the bar and
// for the icons.
//
// The line and the two gaps in it are all 6 high, so in a browser tab each of them is a whole number of
// pixels: nothing closes up and no edge is half a pixel.

/// The drawing is this wide and high.
const double markSize = 30;

/// The outline: `M` and `L` as in SVG, and `A` for a round part, with its radius, 1 when it turns with
/// the clock or 0 when it does not, and the point it goes to. Turned by half a circle it is the same
/// shape again.
const List<(String, List<double>)> markOutline = <(String, List<double>)>[
  ('M', <double>[9, 0]),
  ('L', <double>[26, 0]),
  ('A', <double>[3, 1, 26, 6]),
  ('L', <double>[9, 6]),
  ('A', <double>[3, 0, 9, 12]),
  ('L', <double>[21, 12]),
  ('A', <double>[9, 1, 21, 30]),
  ('L', <double>[4, 30]),
  ('A', <double>[3, 1, 4, 24]),
  ('L', <double>[21, 24]),
  ('A', <double>[3, 0, 21, 18]),
  ('L', <double>[9, 18]),
  ('A', <double>[9, 1, 9, 0]),
];

/// The same outline for SVG.
final String markPath = '${markOutline.map(_svg).join()}Z';

String _svg((String, List<double>) part) {
  final (kind, at) = part;
  final n = <int>[for (final number in at) number.toInt()];
  return kind == 'A'
      ? 'A${n[0]} ${n[0]} 0 0 ${n[1]} ${n[2]} ${n[3]}'
      : '$kind${n[0]} ${n[1]}';
}
