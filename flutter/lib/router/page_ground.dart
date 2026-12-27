import 'package:flutter/widgets.dart';

import '../content/profile.dart';
import '../design/project_colour.dart';
import '../design/tokens.dart';

/// The colour of the first block of the page at [path], in the light theme's terms as `Ground` takes
/// it. Null when the page starts on plain paper.
///
/// A page change fills the window with it before the page is there (`transitions.dart`).
/// `page_turn_test.dart` checks every page against it.
Color? pageGround(SiteColors colours, String path) {
  final parts = path.split('/').where((part) => part.isNotEmpty).toList();
  return switch (parts) {
    [] ||
    ['about'] ||
    ['contact'] ||
    ['cv'] ||
    ['services'] => colours.heroGround,
    ['work', final slug] => switch (projectBySlug(slug)) {
      final project? => projectGround(project),
      null => colours.heroGround,
    },
    ['work'] => null,
    // No page here: the 404 page has the hero's colour.
    _ => colours.heroGround,
  };
}
