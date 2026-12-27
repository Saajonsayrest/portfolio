import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shell/page_scaffold.dart';
import '../shared/cta_band.dart';
import '../shared/faq_block.dart';
import '../shared/process_block.dart';
import 'services_stage.dart';

/// The six services on one stage: a live phone that runs each of them. An address with the id of a
/// service (`/services/#payments`) opens with that one.
class ServicesPage extends StatelessWidget {
  const ServicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final fragment = GoRouter.maybeOf(context) == null
        ? ''
        : GoRouterState.of(context).uri.fragment;
    return PageScaffold(
      children: <Widget>[
        ServicesStage(service: fragment.isEmpty ? null : fragment),
        const ProcessBlock(),
        const FaqBlock(),
        const CtaBand(),
      ],
    );
  }
}
