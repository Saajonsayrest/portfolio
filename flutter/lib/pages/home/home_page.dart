import 'package:flutter/material.dart';

import '../../shell/page_scaffold.dart';
import '../shared/cta_band.dart';
import '../shared/faq_block.dart';
import '../shared/process_block.dart';
import 'about_section.dart';
import 'hero_section.dart';
import 'play_grid.dart';
import 'services_section.dart';
import 'work_section.dart';

/// `/`: the hero, my apps on Google Play, four projects on their own colours, what I can do, who
/// I am, and the way to start. "How a project runs" and "Questions clients ask" draw nothing until
/// their answers exist.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageScaffold(
      children: <Widget>[
        HeroSection(),
        PlayGrid(),
        WorkSection(),
        ServicesSection(),
        AboutSection(),
        ProcessBlock(),
        FaqBlock(),
        CtaBand(),
      ],
    );
  }
}
