import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../content/copy.dart';
import '../../content/site.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/shape.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../shell/bars.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/buttons.dart';
import '../../widgets/stretch_title.dart';
import '../about/cover_letters.dart';
import '../about/depth.dart';

/// The CV as a full address. A path with no scheme would go through the app's router and land on
/// the 404 page, because the PDF is a file on the server and not a page of the app.
String cvUrl() => Uri.base.resolve(site.cvFile).toString();

/// The top of the CV, a sister of the cover of About: two huge letters on the blue block, and the
/// white sheet with the CV slides in front of their feet, the way Sajon stands in front of his name.
///
/// On a wide window the sentence and the buttons stand beside the letters. On a phone and a tablet
/// they are the first thing on the sheet.
class CvCover extends StatelessWidget {
  const CvCover({required this.sheet, super.key});

  /// Builds the sheet. It gets the sentence and the buttons when they belong on it.
  final Widget Function(Widget? intro) sheet;

  /// Height of a capital letter, as a share of the font size.
  static const double _capital = 0.69;

  /// How much of the letters the sheet covers.
  static const double _covered = 0.12;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final ground = context.colors.heroGround;
    final inset = blockInset(layout);
    final width = layout.width - inset * 2;
    final margin = math.max(
      (layout.width - layout.contentWidth) / 2 - inset,
      layout.isShort ? 28.0 : 0.0,
    );
    final room = width - margin * 2;

    if (scale > 1.3) {
      return Column(
        children: <Widget>[
          XrayLabel(
            entry: Xray.cvHeader,
            child: GroundBlock(
              color: ground,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  math.max(margin, 20),
                  layout.topBarClearance - inset + 8,
                  math.max(margin, 20),
                  32,
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    StretchTitle(lines: <String>[CvCopy.title], size: 120),
                    SizedBox(height: 16),
                    _CvIntro(),
                  ],
                ),
              ),
            ),
          ),
          sheet(null),
        ],
      );
    }

    final flat = layout.isShort;
    final beside = layout.isWide || (flat && layout.width >= 700);
    final top =
        BarPlaces.of(context).topEdge -
        inset +
        (flat ? 12 : (layout.isCompact ? 18 : 34));

    final double edge;
    final LineFit fit;
    if (beside) {
      final intro = _CvIntro.heightFor(context, width: room * 0.46);
      edge = top + intro + (flat ? 24 : 44);
      fit = fitLine(
        CvCopy.title,
        room: room * 0.46,
        size: (edge - top) / (_capital - _covered),
      );
    } else {
      // As wide as the block, unless that would take most of a flat window.
      final size = math.min(room * 0.5, layout.height * (flat ? 0.4 : 0.32));
      fit = fitLine(CvCopy.title, room: room, size: size);
      edge = top + fit.size * (_capital - _covered);
    }

    return Stack(
      children: <Widget>[
        XrayLabel(
          entry: Xray.cvHeader,
          child: GroundBlock(
            color: ground,
            child: SizedBox(
              width: double.infinity,
              // Its lower corners show beside the sheet, or are behind it.
              height: edge + Corners.block(layout) * 2.6,
              child: DepthScene(
                child: Stack(
                  children: <Widget>[
                    Positioned.fill(
                      child: DepthLayer(
                        reach: -5,
                        child: CoverLetters(
                          title: CvCopy.title,
                          words: <CoverWord>[
                            CoverWord(
                              CvCopy.title,
                              margin,
                              edge + fit.size * _covered,
                              fit,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (beside)
                      Positioned(
                        left: margin + room * 0.54,
                        width: room * 0.46,
                        top: top,
                        child: const _CvIntro(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: inset + edge),
          child: sheet(beside ? null : const _CvIntro()),
        ),
      ],
    );
  }
}

/// What this page is, the PDF in a new tab, and LinkedIn.
class _CvIntro extends StatelessWidget {
  const _CvIntro();

  /// Two short sentences, one under the other.
  static final String _lede = CvCopy.lede.replaceFirst('. ', '.\n');

  static TextStyle _style(BuildContext context) => context.type.lede.copyWith(
    color: context.colors.text,
    fontSize: context.layout.isShort ? 18 : fluid(context.layout.width, 20, 28),
    height: 1.3,
    fontVariations: const <FontVariation>[FontVariation('wght', 560)],
  );

  static double _between(SiteLayout layout) =>
      layout.isShort ? 14 : (layout.isCompact ? 16 : 26);

  static double heightFor(BuildContext context, {required double width}) {
    final painter = TextPainter(
      text: TextSpan(text: _lede, style: _style(context)),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height + _between(context.layout) + 56;
  }

  @override
  Widget build(BuildContext context) {
    final linkedin = profileLinks.firstWhere((l) => l.label == 'LinkedIn');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(_lede, style: _style(context)),
        SizedBox(height: _between(context.layout)),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            PrimaryButton(label: CvCopy.download, href: cvUrl()),
            GhostButton(label: CvCopy.linkedin, href: linkedin.url),
          ],
        ),
      ],
    );
  }
}
