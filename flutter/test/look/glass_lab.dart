import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/material.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/design/typography.dart';
import 'package:sajon_portfolio/widgets/glass.dart';

// Glass over real pictures, to be looked at in a browser. Never deployed.
//   flutter build web --wasm --release -t test/look/glass_lab.dart
// `window.__cut(json)` changes how it is cut without a new build, for example
// {"soft":9,"dark":false,"y":0}.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = ValueNotifier<Map<String, dynamic>>(<String, dynamic>{});
  globalContext['__cut'] = ((JSString text) {
    state.value = <String, dynamic>{
      ...state.value,
      ...jsonDecode(text.toDart) as Map<String, dynamic>,
    };
  }).toJS;
  runApp(_Lab(state));
}

class _Lab extends StatelessWidget {
  const _Lab(this.state);

  final ValueNotifier<Map<String, dynamic>> state;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, dynamic>>(
      valueListenable: state,
      builder: (context, value, _) {
        final cut = GlassCut(
          soft: (value['soft'] as num?)?.toDouble() ?? const GlassCut().soft,
        );
        final dark = value['dark'] == true;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(dark ? SiteColors.dark : SiteColors.light),
          home: Material(
            child: Stack(
              children: <Widget>[
                Positioned(
                  left: 0,
                  right: 0,
                  top: -((value['y'] as num?)?.toDouble() ?? 0),
                  child: const _Pictures(),
                ),
                for (final (i, ground) in const <Color>[
                  Color(0xFFFFFFFF),
                  Color(0xFF54C5F8),
                  Color(0xFF00786D),
                  Color(0xFFC8193D),
                  Color(0xFF070B13),
                ].indexed)
                  Positioned(
                    left: 60,
                    top: 40.0 + i * 110,
                    width: 620,
                    child: _Pill(ground: ground, cut: cut),
                  ),
                Positioned(
                  left: 760,
                  top: 60,
                  width: 460,
                  height: 300,
                  child: Glass(
                    radius: 28,
                    cut: cut,
                    child: const Center(child: Text('A larger pane')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.ground, required this.cut});

  final Color ground;
  final GlassCut cut;

  @override
  Widget build(BuildContext context) {
    final colours = SiteColors.on(ground);
    return Theme(
      data: Theme.of(context)
          .copyWith(extensions: <ThemeExtension<dynamic>>[colours]),
      child: Builder(
        builder: (context) => Glass(
          tint: colours.bg,
          cut: cut,
          child: SizedBox(
            height: 58,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                for (final word in <String>['Work', 'Services', 'About', 'CV'])
                  Text(
                    word,
                    style: context.type.button.copyWith(color: colours.text),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pictures extends StatelessWidget {
  const _Pictures();

  @override
  Widget build(BuildContext context) {
    const names = <String>[
      'wipray/home',
      'smartsikshya/fees',
      'luminate/discover',
      'wipray/explore',
      'smartsikshya/homework',
      'jeewit-bachan/home',
    ];
    return Column(
      children: <Widget>[
        for (var row = 0; row < 3; row++)
          ColoredBox(
            color: <Color>[
              const Color(0xFF54C5F8),
              const Color(0xFFFFFFFF),
              const Color(0xFFC8193D),
            ][row],
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: <Widget>[
                  for (final name in names)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Image.asset('assets/screenshots/$name.webp'),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
