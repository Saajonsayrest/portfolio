import 'package:flutter/widgets.dart';

import '../design/breakpoints.dart';

/// Centres page content, applies the side padding of the current layout, and caps the width
/// at [SiteLayout.contentMaxWidth].
class SiteContainer extends StatelessWidget {
  const SiteContainer({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return Align(
      alignment: Alignment.topCenter,
      // As tall as the content. Without this, Align takes all the height it is offered, which made
      // the footer fill every pixel left under a short page instead of sitting at the bottom.
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: SiteLayout.contentMaxWidth + layout.sidePadding * 2,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: layout.sidePadding),
          // Fill the width, so a narrow child starts at the left edge instead of floating centred.
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

typedef ResponsiveWidgetBuilder = Widget Function(
  BuildContext context,
  SiteLayout layout,
);

/// Builds one widget per layout: `Responsive(builder: (context, layout) => ...)`.
class Responsive extends StatelessWidget {
  const Responsive({required this.builder, super.key});

  final ResponsiveWidgetBuilder builder;

  @override
  Widget build(BuildContext context) => builder(context, context.layout);
}
