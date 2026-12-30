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
  'classic-engine': Color(0xFF23402F),
  'caro-tv-nepal': Color(0xFF17552C),
  'dealer-partner': Color(0xFF1C6E46),
  'smartsikshya': Color(0xFFD3EE9B),
  'luminate': Color(0xFF4E36A1),
  'jeewit-bachan': Color(0xFF0A6A8C),
  'ncash': Color(0xFF1E2A43),
  'family-home': Color(0xFF2449B8),
};

/// The colour of each app's own icon, deep enough for white words on it.
const Map<String, Color> _iconColours = <String, Color>{
  'classic-tech': Color(0xFF007A3D),
  'nnet': Color(0xFF66308C),
  'classic-engine': Color(0xFF1F6B3A),
  'ncash': Color(0xFF14284B),
  'luminate': Color(0xFF3A2358),
  'caro-tv-nepal': Color(0xFF175C2E),
  'dealer-partner': Color(0xFF0B7A45),
  'wipray': Color(0xFF00786D),
  'jeewit-bachan': Color(0xFF0B6E99),
  'smartsikshya': Color(0xFF44700F),
  'fhcb-affiliate-pos': Color(0xFF2449B8),
};

Color iconColourOf(String app) => _iconColours[app] ?? const Color(0xFF01579B);

/// The ground of one app's own page. NNET is the Classic Tech app under another brand, and that
/// brand is purple, deeper here than its icon so the icon still stands out.
Color appGround(String app, Project project) =>
    app == 'nnet' ? const Color(0xFF45206B) : projectGround(project);

Color projectGround(Project project) => projectGroundOf(project.slug);

Color projectGroundOf(String slug) => _grounds[slug] ?? const Color(0xFF01579B);
