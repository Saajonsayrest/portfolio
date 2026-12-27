import 'package:flutter/material.dart';

import '../../content/brief.dart';
import '../../shell/page_scaffold.dart';
import 'brief_builder.dart';
import 'direct_ways.dart';

/// `/contact/`: the brief builder, then the direct ways to reach me. `?type=media` (or several ids
/// with commas) starts it with those needs already chosen, which is where the case studies send a
/// visitor.
///
/// It has no page header of its own. The first question takes that place, so a visitor can answer
/// without scrolling.
class ContactPage extends StatelessWidget {
  const ContactPage({this.typeParam, super.key});

  /// The `type` value of the address, or null.
  final String? typeParam;

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      children: <Widget>[
        BriefBuilder(initial: Brief.fromTypeParam(typeParam)),
        const DirectWays(),
      ],
    );
  }
}
