import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sajon_portfolio/app.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/project_colour.dart';
import 'package:sajon_portfolio/design/theme_controller.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';
import 'package:sajon_portfolio/router/transitions.dart';
import 'package:sajon_portfolio/shell/site_shell.dart';
import 'package:sajon_portfolio/shell/scroll_memory.dart';
import 'package:sajon_portfolio/widgets/buttons.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';
import 'package:sajon_portfolio/widgets/text_link.dart';

/// The blocks of the stage's Home page, from top to bottom. The first one is the hero, which can
/// change its colour ([stageHero]).
const List<String> kStageBlocks = <String>[
  'wipray',
  'we-preach',
  'smartsikshya',
  'ncash',
];

/// The colour of the hero block. Null is the hero's own blue.
final ValueNotifier<Color?> stageHero = ValueNotifier<Color?>(null);

const double kStageBlockHeight = 600;

/// The real shell around small pages made for its tests: Home is a stack of coloured blocks, and
/// every other page is plain paper. So these tests do not depend on the look of the real pages.
Future<GoRouter> pumpStage(
  WidgetTester tester, {
  required Size size,
  String location = '/',
  bool light = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  stageHero.value = null;

  final router = GoRouter(
    initialLocation: location,
    requestFocus: false,
    routes: <RouteBase>[
      ShellRoute(
        builder: (context, state, child) =>
            SiteShell(location: state.uri.path, child: child),
        routes: <RouteBase>[
          for (final meta in siteRoutes)
            GoRoute(
              path: meta.routerPath,
              pageBuilder: (context, state) => CoveredPage(
                state: state,
                child: meta.path == '/'
                    ? const _Blocks()
                    : _Paper(title: meta.path),
              ),
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    RevealScope(
      showAll: true,
      child: SiteApp(
        router: router,
        themeController: ThemeController(initialLight: light),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

/// A scrolling page that registers with the shell the way `PageScaffold` does.
class _Page extends StatefulWidget {
  const _Page({required this.children});

  final List<Widget> children;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  late final ScrollMemory? _memory = ScrollMemoryScope.maybeOf(context);
  late final ScrollController _controller = ScrollController(
    initialScrollOffset: _memory?.takeStartOffset() ?? 0,
  );

  @override
  void initState() {
    super.initState();
    _memory?.attach(_controller);
  }

  @override
  void dispose() {
    _memory?.detach(_controller);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _controller,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widget.children,
    ),
  );
}

class _Blocks extends StatelessWidget {
  const _Blocks();

  @override
  Widget build(BuildContext context) {
    return _Page(
      children: <Widget>[
        ValueListenableBuilder<Color?>(
          valueListenable: stageHero,
          builder: (context, colour, _) => GroundBlock(
            color: colour ?? context.colors.heroGround,
            child: const _Inside('Your app, from the first call'),
          ),
        ),
        for (final slug in kStageBlocks)
          GroundBlock(
            color: projectGroundOf(slug),
            topGap: false,
            child: _Inside(slug),
          ),
        const SizedBox(height: 600, child: _Inside('Plain paper')),
        // The room the footer leaves for the bar at the bottom.
        SizedBox(
          height:
              context.layout.bottomBarHeight +
              16 +
              MediaQuery.viewPaddingOf(context).bottom,
        ),
      ],
    );
  }
}

/// A title, some small words, and one of each control.
class _Inside extends StatelessWidget {
  const _Inside(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final type = context.type;
    return SizedBox(
      height: kStageBlockHeight,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          maxHeight: double.infinity,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              layout.sidePadding,
              layout.topBarClearance,
              layout.sidePadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: type.h2),
                const SizedBox(height: 16),
                Text(
                  'Small words that pass under the bar while the page scrolls, to see that they '
                  'can never be read through the glass. They run on for a few lines on a phone.',
                  style: type.lede,
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    const PrimaryButton(
                      label: 'Main button',
                      href: '/contact/',
                    ),
                    const GhostButton(label: 'Second button', href: '/work/'),
                    GhostButton(label: 'Small', small: true, onPressed: () {}),
                    const TextLink(
                      label: 'A link with an arrow',
                      href: '/about/',
                      arrow: true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Paper extends StatelessWidget {
  const _Paper({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return _Page(
      children: <Widget>[
        for (var i = 0; i < 4; i++) _Inside(i == 0 ? title : 'Part $i'),
        SizedBox(
          height:
              context.layout.bottomBarHeight +
              16 +
              MediaQuery.viewPaddingOf(context).bottom,
        ),
      ],
    );
  }
}
