import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/project_name.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/heading.dart';
import '../../widgets/responsive.dart';
import '../../widgets/stack_chip.dart';

/// The one app here that is not work: a gift. It stands by itself at the end of About, so it is
/// never taken for a client's product. Only its icon and what it does, no screen and no name from
/// inside it.
class Gift extends StatelessWidget {
  const Gift({super.key});

  static const Color _rose = Color(0xFF9D2F63);

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    return GroundBlock(
      color: _rose,
      child: SiteContainer(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: layout.isCompact ? 32 : 56),
          child: Builder(builder: _content),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final layout = context.layout;
    final type = context.type;
    final icon = AppIcon(
      'assets/posters/couple.webp',
      size: layout.isCompact ? 88 : 160,
      ground: _rose,
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(AboutCopy.giftLabel, style: type.small),
        const SizedBox(height: 6),
        Heading(
          level: 2,
          child: Text(
            AboutCopy.giftTitle,
            style: projectNameStyle(layout, context.colors.text),
          ),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMeasure),
          child: Text(AboutCopy.giftBody, style: type.lede),
        ),
        const SizedBox(height: 20),
        const StackChips(AboutCopy.giftStack),
      ],
    );
    if (layout.isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[icon, const SizedBox(height: 20), words],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(child: words),
        const SizedBox(width: 48),
        icon,
      ],
    );
  }
}
