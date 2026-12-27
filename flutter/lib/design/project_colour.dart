import 'package:flutter/painting.dart';

import '../content/profile.dart';

/// The ground each project stands on: the app's own brand colour, deep enough (or, for
/// SmartSikshya, light enough) that words on it pass WCAG AA. The same in both themes, because an
/// app does not change its colour with this page. test/tokens_test.dart checks every one.
///
/// Two of the brands are green. Classic Tech keeps the deep one and SmartSikshya gets the light
/// one, so the two never look like the same app when they meet on Home.
const Map<String, Color> _grounds = <String, Color>{
  'wipray': Color(0xFF00786D),
  'we-preach': Color(0xFFC8193D),
  'classic-tech': Color(0xFF0B5F31),
  'smartsikshya': Color(0xFFD3EE9B),
  'luminate': Color(0xFF4E36A1),
  'jeewit-bachan': Color(0xFF0A6A8C),
  'ncash': Color(0xFF1E2A43),
};

Color projectGround(Project project) => projectGroundOf(project.slug);

Color projectGroundOf(String slug) => _grounds[slug] ?? const Color(0xFF01579B);
