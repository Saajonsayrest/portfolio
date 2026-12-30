import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/widgets/app_chip.dart';
import 'package:sajon_portfolio/content/routes.dart';
import 'package:sajon_portfolio/content/site.dart';
import 'package:sajon_portfolio/content/voice_rules.dart';
import 'package:sajon_portfolio/design/breakpoints.dart';
import 'package:sajon_portfolio/design/ground.dart';
import 'package:sajon_portfolio/design/shape.dart';
import 'package:sajon_portfolio/design/theme.dart';
import 'package:sajon_portfolio/design/tokens.dart';
import 'package:sajon_portfolio/pages/home/about_section.dart';
import 'package:sajon_portfolio/pages/home/services_section.dart';
import 'package:sajon_portfolio/pages/shared/cta_band.dart';
import 'package:sajon_portfolio/pages/shared/faq_block.dart';
import 'package:sajon_portfolio/pages/shared/process_block.dart';
import 'package:sajon_portfolio/pages/shared/ringing.dart';
import 'package:sajon_portfolio/shell/footer.dart';
import 'package:sajon_portfolio/shell/page_scaffold.dart';
import 'package:sajon_portfolio/showcase/xray.dart';
import 'package:sajon_portfolio/showcase/xray_labels.dart';
import 'package:sajon_portfolio/widgets/accordion.dart';
import 'package:sajon_portfolio/widgets/balanced_text.dart';
import 'package:sajon_portfolio/widgets/buttons.dart';
import 'package:sajon_portfolio/widgets/project_icon.dart';
import 'package:sajon_portfolio/widgets/reveal.dart';
import 'package:url_launcher/link.dart';

import 'support/pump_site.dart';

const List<Widget> _rest = <Widget>[
  ServicesSection(),
  AboutSection(),
  ProcessBlock(),
  FaqBlock(),
  CtaBand(),
];

/// The parts of Home after the project blocks, with the footer, in the real theme and the real
/// scrolling frame. Without the other sections, so only these parts can fail here.
Future<XrayController> _pump(
  WidgetTester tester, {
  Size size = const Size(1440, 900),
  bool light = true,
  bool reducedMotion = false,
  bool tall = false,
  List<Widget> sections = _rest,
}) async {
  tester.view.physicalSize = tall ? Size(size.width, 9000) : size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  footerNow = () => DateTime(2026, 12, 9);
  final xray = XrayController();
  addTearDown(xray.dispose);
  await tester.pumpWidget(
    RevealScope(
      showAll: true,
      child: MaterialApp(
        theme: buildTheme(light ? SiteColors.light : SiteColors.dark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: XrayScope(
          controller: xray,
          child: Material(
            color: light ? SiteColors.light.bg : SiteColors.dark.bg,
            child: PageScaffold(children: sections),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return xray;
}

/// Every link below [finder], in the order they are drawn.
List<String> _links(WidgetTester tester, Finder finder) => tester
    .widgetList<Link>(find.descendant(of: finder, matching: find.byType(Link)))
    .map((link) => link.uri.toString())
    .toList();

Finder _inside(Type parent, Finder matching) =>
    find.descendant(of: find.byType(parent), matching: matching);

/// From the top to the end in steps, so every section is built and painted at this window.
Future<void> _scrollThrough(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position;
  while (position.pixels < position.maxScrollExtent) {
    position.jumpTo(
      (position.pixels + 400).clamp(0, position.maxScrollExtent).toDouble(),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// The row that holds a service title, its text and its apps.
Finder _row(Service service) => find
    .ancestor(
      of: find.text(HomeCopy.services[service.id]!.title),
      matching: find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_ServiceRow',
      ),
    )
    .first;

void main() {
  group('what I can do for you', () {
    testWidgets('all six are readable at once, with nothing to open', (
      tester,
    ) async {
      for (final width in <double>[390, 820, 1440]) {
        await _pump(tester, size: Size(width, 900), tall: true);
        expect(services.length, 6);
        for (final service in services) {
          final copy = HomeCopy.services[service.id]!;
          expect(find.text(copy.title), findsOneWidget, reason: service.id);
          expect(find.text(copy.body), findsOneWidget, reason: service.id);
        }
        expect(find.byType(Accordion), findsNothing);
        expect(find.text(HomeCopy.servicesTitle), findsOneWidget);
        expect(find.text(HomeCopy.servicesLede), findsOneWidget);
      }
    });

    testWidgets('each one links to the projects that prove it, in order', (
      tester,
    ) async {
      await _pump(tester, tall: true);
      for (final service in services) {
        expect(_links(tester, _row(service)), <String>[
          for (final id in service.apps) namedApp(id).href,
        ], reason: service.id);
        for (final id in service.apps) {
          expect(
            find.descendant(
              of: _row(service),
              matching: find.text(namedApp(id).name),
            ),
            findsOneWidget,
          );
        }
      }
      expect(_links(tester, find.byType(ServicesSection)).last, '/services/');
      expect(find.text(HomeCopy.servicesAll), findsOneWidget);
    });

    testWidgets('an app that is not released says so wherever it is named', (
      tester,
    ) async {
      for (final width in <double>[320, 820, 1440]) {
        await _pump(tester, size: Size(width, 900), tall: true);
        final status = projectBySlug('we-preach')!.status!;
        final named = _inside(ServicesSection, find.text('We Preach'));
        final said = _inside(ServicesSection, find.text(status));
        final times = services.where((s) => s.proof.contains('we-preach'));
        expect(times, isNotEmpty);
        expect(named, findsNWidgets(times.length), reason: '$width');
        expect(said, findsNWidgets(times.length), reason: '$width');
        for (var i = 0; i < times.length; i++) {
          expect(
            tester.getTopLeft(said.at(i)).dy,
            greaterThan(tester.getTopLeft(named.at(i)).dy),
          );
        }
      }
    });

    testWidgets('two columns on a laptop and a tablet, one on a phone', (
      tester,
    ) async {
      final first = services.first;
      final copy = HomeCopy.services[first.id]!;
      Finder chip() => find
          .descendant(of: _row(first), matching: find.byType(AppChip))
          .first;

      for (final size in const <Size>[Size(1440, 900), Size(820, 1180)]) {
        await _pump(tester, size: size, tall: true);
        final title = tester.getRect(find.text(copy.title));
        final body = tester.getRect(find.text(copy.body));
        expect(body.left, greaterThan(title.right));
        expect(tester.getRect(chip()).top, greaterThan(body.bottom));
      }

      await _pump(tester, size: const Size(390, 844), tall: true);
      final title = tester.getRect(find.text(copy.title));
      final body = tester.getRect(find.text(copy.body));
      expect(body.left, title.left);
      expect(body.top, greaterThan(title.bottom));
      expect(tester.getRect(chip()).top, greaterThan(body.bottom));
    });

    testWidgets('the texts of all rows start on one line down the page', (
      tester,
    ) async {
      for (final width in <double>[820, 1180, 1440, 1920]) {
        await _pump(tester, size: Size(width, 900), tall: true);
        final lefts = <double>{
          for (final service in services)
            tester
                .getRect(find.text(HomeCopy.services[service.id]!.body))
                .left
                .roundToDouble(),
        };
        expect(lefts.length, 1, reason: '$width: $lefts');
      }
    });
  });

  group('who you will work with', () {
    testWidgets('says both paragraphs and shows no second portrait', (
      tester,
    ) async {
      await _pump(tester, tall: true);
      expect(find.text(HomeCopy.aboutTitle), findsOneWidget);
      for (final paragraph in HomeCopy.about) {
        expect(find.text(paragraph), findsOneWidget);
      }
      expect(
        find.descendant(
          of: find.byType(AboutSection),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
      expect(_links(tester, find.byType(AboutSection)), <String>['/about/']);
    });

    testWidgets('lists the four real places, newest first', (tester) async {
      expect(experience.length, 4);
      for (final width in <double>[390, 820, 1440]) {
        await _pump(tester, size: Size(width, 900), tall: true);
        Offset? before;
        for (final job in experience) {
          final name = _inside(AboutSection, find.text(job.company));
          final role = _inside(AboutSection, find.text(job.role));
          final period = _inside(AboutSection, find.text(job.period));
          expect(name, findsOneWidget, reason: '$width ${job.company}');
          expect(role, findsOneWidget, reason: '$width ${job.role}');
          expect(period, findsOneWidget, reason: '$width ${job.period}');
          final at = tester.getTopLeft(name);
          expect(tester.getTopLeft(role).dy, greaterThan(at.dy));
          expect(
            tester.getTopLeft(period).dy,
            greaterThan(tester.getTopLeft(role).dy),
          );
          if (before != null) {
            expect(
              at.dy > before.dy + 1 || at.dx > before.dx,
              isTrue,
              reason: '$width: ${job.company} is not after the newer place',
            );
          }
          before = at;
        }
      }
    });
  });

  group('the last block', () {
    testWidgets('one main button to the brief, and the ways around it', (
      tester,
    ) async {
      await _pump(tester, tall: true);
      final button = tester.widget<PrimaryButton>(
        _inside(CtaBand, find.byType(PrimaryButton)),
      );
      expect(button.label, HomeCopy.primaryCta);
      expect(_links(tester, find.byType(CtaBand)), <String>[
        contactPath,
        SiteLinks.upwork,
        'mailto:${site.email}',
        // The two buttons on the phone that rings.
        '/work/',
        contactPath,
      ]);
      expect(find.text(HomeCopy.ctaLede), findsOneWidget);
      expect(find.text(HomeCopy.ctaPlatformLine), findsOneWidget);
    });

    testWidgets('the unconfirmed Fiverr link is nowhere', (tester) async {
      await _pump(tester, tall: true);
      final all = tester
          .widgetList<Link>(find.byType(Link))
          .map((link) => link.uri.toString());
      expect(all, isNotEmpty);
      expect(all.where((href) => href.contains('fiverr')), isEmpty);
    });

    test('the split titles are the same words as the title', () {
      expect(HomeCopy.ctaWide.join(' '), HomeCopy.ctaTitle);
      expect(HomeCopy.ctaNarrow.join(' '), HomeCopy.ctaTitle);
    });

    testWidgets('the title fills the block on every device and stays inside', (
      tester,
    ) async {
      for (final device in kDevices.entries) {
        await _pump(tester, size: device.value);
        await _scrollThrough(tester);
        final layout = SiteLayout.fromWidth(
          device.value.width,
          height: device.value.height,
        );
        final lines = layout.isShort
            ? <String>[HomeCopy.ctaTitle]
            : layout.isCompact
            ? HomeCopy.ctaNarrow
            : HomeCopy.ctaWide;
        final block = tester.getRect(
          find.descendant(
            of: find.byType(CtaBand, skipOffstage: false),
            matching: find.byType(Ground, skipOffstage: false),
            skipOffstage: false,
          ),
        );
        var room = <double>[
          block.width - layout.sidePadding * 2,
          SiteLayout.contentMaxWidth,
        ].reduce((a, b) => a < b ? a : b);
        // The phone that rings stands beside it, or the call is a card over it.
        final phone = find.byType(RingingPhone, skipOffstage: false);
        final small = layout.isShort || layout.isCompact;
        expect(phone, small ? findsNothing : findsOneWidget);
        expect(
          find.byType(CallCard, skipOffstage: false),
          small ? findsOneWidget : findsNothing,
        );
        if (!small) {
          room -= tester.getSize(phone).width + (layout.isWide ? 88 : 48);
        }
        for (final line in lines) {
          final box = tester.getRect(
            find.descendant(
              of: find.byType(CtaBand, skipOffstage: false),
              matching: find.text(line, skipOffstage: false),
              skipOffstage: false,
            ),
          );
          final reason = '${device.key}: "$line" is ${box.width} of $room';
          expect(box.width, lessThanOrEqualTo(room), reason: reason);
          expect(box.width, greaterThan(room * 0.94), reason: reason);
        }
      }
    });

    testWidgets('the phone rings when it is seen, and then it is still', (
      tester,
    ) async {
      for (final size in const <Size>[Size(1440, 900), Size(390, 844)]) {
        for (final reduced in <bool>[false, true]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(SiteColors.light),
              home: MediaQuery(
                data: MediaQueryData(size: size, disableAnimations: reduced),
                child: const Material(
                  child: SingleChildScrollView(
                    child: Column(
                      children: <Widget>[SizedBox(height: 2000), CtaBand()],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final page = tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position;
          page.jumpTo(page.maxScrollExtent);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.hasRunningAnimations, !reduced, reason: '$size');
          await tester.pumpAndSettle();
          expect(tester.hasRunningAnimations, isFalse);
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('Copy email puts the address on the clipboard and says so', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await _pump(tester, tall: true);
      expect(copied, isNull);
      await tester.tap(find.text(HomeCopy.copyEmail));
      await tester.pump();
      expect(copied, site.email);
      expect(find.text(HomeCopy.emailCopied), findsOneWidget);
      // It goes back to "Copy email" after two seconds.
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(HomeCopy.copyEmail), findsOneWidget);
    });
  });

  group('the footer', () {
    testWidgets(
      'has the name, the pages, the outside links and the small print',
      (tester) async {
        for (final width in <double>[320, 820, 1440]) {
          await _pump(tester, size: Size(width, 900), tall: true);
          expect(_links(tester, find.byType(Footer)), <String>[
            'mailto:${site.email}',
            for (final item in mainNav) item.path,
            contactPath,
            for (final link in profileLinks) link.url,
          ], reason: '$width');
          for (final words in <String>[
            site.name,
            site.tagline,
            FooterCopy.pages,
            FooterCopy.elsewhere,
            FooterCopy.xray,
            '© 2026 ${site.name}',
          ]) {
            expect(
              _inside(Footer, find.text(words)),
              findsOneWidget,
              reason: '$width $words',
            );
          }
        }
      },
    );

    testWidgets('has the colour of the last block and follows it closely', (
      tester,
    ) async {
      for (final width in <double>[390, 820, 1440]) {
        await _pump(tester, size: Size(width, 2000));
        await _scrollThrough(tester);
        final last = _inside(CtaBand, find.byType(Ground));
        final footer = _inside(Footer, find.byType(Ground));
        expect(tester.widget<Ground>(last).color, SiteColors.popInk);
        expect(tester.widget<Ground>(footer).color, SiteColors.popInk);
        expect(
          tester.getRect(footer).top - tester.getRect(last).bottom,
          closeTo(blockInset(SiteLayout.fromWidth(width)), 0.5),
          reason: '$width',
        );
      }
    });

    testWidgets('leaves room for the bar with the pages on a phone', (
      tester,
    ) async {
      const safe = 34.0;
      tester.view.viewPadding = const FakeViewPadding(bottom: safe);
      tester.view.padding = const FakeViewPadding(bottom: safe);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      for (final width in <double>[320, 390, 673, 820, 1440]) {
        await _pump(tester, size: Size(width, 900));
        await _scrollThrough(tester);
        final layout = SiteLayout.fromWidth(width);
        expect(layout.bottomBarHeight, width < 720 ? 68 : 0);
        final words = tester.getRect(_inside(Footer, find.byType(Text)).last);
        expect(
          900 - words.bottom,
          greaterThanOrEqualTo(layout.bottomBarHeight + safe),
          reason: '$width',
        );
      }
    });

    testWidgets('stands at the bottom edge of a short page, on its own', (
      tester,
    ) async {
      for (final size in const <Size>[Size(390, 1400), Size(1440, 900)]) {
        await _pump(
          tester,
          size: size,
          sections: const <Widget>[SizedBox(height: 200)],
        );
        final layout = SiteLayout.fromWidth(size.width, height: size.height);
        final block = tester.getRect(_inside(Footer, find.byType(Ground)));
        expect(block.bottom, closeTo(size.height - blockInset(layout), 0.5));
        expect(block.top, greaterThan(200));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('the last block and the footer are under two phone screens', (
      tester,
    ) async {
      await _pump(tester, size: const Size(390, 844), tall: true);
      final height =
          tester.getSize(_inside(CtaBand, find.byType(Ground))).height +
          tester.getSize(find.byType(Footer)).height;
      expect(height, lessThan(844 * 2));
    });

    testWidgets('the heart is read as a word, and no logo of Google is shown', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, tall: true);
      expect(
        find.bySemanticsLabel('Made with love and Flutter'),
        findsOneWidget,
      );
      expect(find.byType(FlutterLogo), findsNothing);
      semantics.dispose();
    });
  });

  group('titles for a screen reader', () {
    testWidgets('each section has one title and its parts are under it', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, tall: true);
      Finder title(int level, String words) => find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.headingLevel == level &&
            widget.properties.header == true &&
            (widget.properties.label == words ||
                find
                    .descendant(
                      of: find.byWidget(widget),
                      matching: find.text(words),
                    )
                    .evaluate()
                    .isNotEmpty),
      );
      for (final words in <String>[
        HomeCopy.servicesTitle,
        HomeCopy.aboutTitle,
        HomeCopy.ctaTitle,
      ]) {
        expect(title(2, words), findsOneWidget, reason: words);
      }
      for (final service in services) {
        final words = HomeCopy.services[service.id]!.title;
        expect(title(3, words), findsOneWidget, reason: words);
      }
      for (final job in experience) {
        expect(title(3, job.company), findsOneWidget, reason: job.company);
      }
      // The split title is read as one sentence.
      expect(find.bySemanticsLabel(HomeCopy.ctaTitle), findsOneWidget);
      semantics.dispose();
    });
  });

  group('x-ray mode', () {
    const mine = <XrayEntry>[
      Xray.homeServices,
      Xray.homeAbout,
      Xray.cta,
      Xray.footer,
    ];

    test('every name in a label is in the file it points to', () {
      for (final entry in mine) {
        final source = File('lib/${entry.file}').readAsStringSync();
        expect(entry.names.length, inInclusiveRange(2, 4));
        for (final name in entry.names) {
          expect(
            RegExp('\\b$name\\b').hasMatch(source),
            isTrue,
            reason: '"$name" is not in ${entry.file}',
          );
        }
      }
    });

    testWidgets('the switch turns the labels on and moves nothing', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, tall: true);
      final before = tester.getRect(find.byType(Footer));
      final node = find.bySemanticsLabel(FooterCopy.xray);
      expect(
        tester.getSemantics(node),
        isSemantics(hasToggledState: true, isToggled: false),
      );
      for (final entry in mine) {
        expect(find.text(entry.label), findsNothing);
      }
      await tester.tap(find.text(FooterCopy.xray));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(node),
        isSemantics(hasToggledState: true, isToggled: true),
      );
      for (final entry in mine) {
        expect(find.text(entry.label), findsOneWidget, reason: entry.label);
      }
      expect(tester.getRect(find.byType(Footer)), before);
      semantics.dispose();
    });
  });

  group('blocks that wait for his answers', () {
    testWidgets('are not drawn while they are empty', (tester) async {
      await _pump(tester, tall: true);
      expect(find.text(ProcessCopy.title), findsNothing);
      expect(find.text(FaqCopy.title), findsNothing);
      expect(find.byType(Accordion), findsNothing);
      expect(tester.getSize(find.byType(ProcessBlock)).height, 0);
      expect(tester.getSize(find.byType(FaqBlock)).height, 0);
    });

    const steps = <ProcessStep>[
      ProcessStep('First', 'Body one.'),
      ProcessStep('Second', 'Body two.'),
      ProcessStep('Third', 'Body three.'),
      ProcessStep('Fourth', 'Body four.'),
    ];

    testWidgets('the process shows its steps in order, without numbers', (
      tester,
    ) async {
      for (final width in <double>[390, 820, 1440]) {
        await _pump(
          tester,
          size: Size(width, 900),
          sections: const <Widget>[ProcessBlock(steps: steps)],
        );
        expect(find.text(ProcessCopy.title), findsOneWidget);
        for (final step in steps) {
          expect(find.text(step.title), findsOneWidget);
          expect(find.text(step.body), findsOneWidget);
        }
        expect(find.textContaining(RegExp(r'^0?\d$')), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });

    const questions = <QaItem>[
      QaItem('A question?', 'An answer.'),
      QaItem('Another question?', 'Another answer.'),
    ];

    testWidgets('the questions open one at a time and say whether they do', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, sections: const <Widget>[FaqBlock(items: questions)]);
      expect(find.text(FaqCopy.title), findsOneWidget);
      expect(find.byType(Accordion), findsOneWidget);
      expect(find.text('An answer.'), findsNothing);
      expect(
        tester.getSemantics(find.text('A question?')),
        isSemantics(hasExpandedState: true, isExpanded: false),
      );
      await tester.tap(find.text('A question?'));
      await tester.pumpAndSettle();
      expect(find.text('An answer.'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('A question?')),
        isSemantics(hasExpandedState: true, isExpanded: true),
      );
      await tester.tap(find.text('Another question?'));
      await tester.pumpAndSettle();
      expect(find.text('An answer.'), findsNothing);
      expect(find.text('Another answer.'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('with reduced motion a question opens at once', (tester) async {
      for (final reduced in <bool>[true, false]) {
        await _pump(
          tester,
          reducedMotion: reduced,
          sections: <Widget>[FaqBlock(key: UniqueKey(), items: questions)],
        );
        final list = find.byType(Accordion);
        final shut = tester.getSize(list).height;
        await tester.tap(find.text('A question?'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        final soon = tester.getSize(list).height;
        await tester.pumpAndSettle();
        final open = tester.getSize(list).height;
        expect(open, greaterThan(shut));
        expect(soon == open, reduced);
      }
    });
  });

  group('text without a lonely last word', () {
    Future<List<LineMetrics>> lines(
      WidgetTester tester,
      Widget Function(TextStyle style) text,
      double width,
    ) async {
      const style = TextStyle(fontFamily: 'Figtree', fontSize: 16);
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: text(style)),
          ),
        ),
      );
      final drawn = tester.widget<RichText>(find.byType(RichText));
      final painter = TextPainter(
        text: drawn.text,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: tester.getSize(find.byType(RichText)).width);
      addTearDown(painter.dispose);
      return painter.computeLineMetrics();
    }

    testWidgets('it needs no extra line and evens out a short last one', (
      tester,
    ) async {
      var fixed = 0;
      for (final service in services) {
        final words = HomeCopy.services[service.id]!.body;
        for (var width = 280.0; width <= 560; width += 20) {
          final plain = await lines(
            tester,
            (style) => Text(words, style: style),
            width,
          );
          final even = await lines(
            tester,
            (style) => BalancedText(words, style: style),
            width,
          );
          final reason = '${service.id} at $width';
          expect(even.length, plain.length, reason: reason);
          expect(
            even.last.width,
            greaterThanOrEqualTo(plain.last.width - 0.5),
            reason: reason,
          );
          if (even.last.width > plain.last.width + 1) {
            fixed++;
          }
        }
      }
      // Without this the test would also pass for a widget that does nothing.
      expect(fixed, greaterThan(10));
    });

    testWidgets('a width that is told gives the same lines as a measured one', (
      tester,
    ) async {
      final words = HomeCopy.services['release']!.body;
      for (final width in <double>[320, 420, 500]) {
        final measured = await lines(
          tester,
          (style) => BalancedText(words, style: style),
          width,
        );
        final told = await lines(
          tester,
          (style) => BalancedText(words, style: style, room: width),
          width,
        );
        expect(told.length, measured.length);
        expect(told.last.width, closeTo(measured.last.width, 0.5));
      }
    });
  });

  test('new words follow the voice rules', () {
    for (final words in <String>[
      HomeCopy.servicesLede,
      HomeCopy.ctaLede,
      HomeCopy.ctaTitle,
    ]) {
      expect(voiceProblems(words), isEmpty, reason: words);
      expect(allCopyStrings(), contains(words));
    }
  });

  group('nothing breaks', () {
    for (final light in <bool>[true, false]) {
      final theme = light ? 'light' : 'dark';
      for (final device in kDevices.entries) {
        testWidgets('$theme, ${device.key}', (tester) async {
          await _pump(tester, size: device.value, light: light);
          expect(tester.takeException(), isNull);
          await _scrollThrough(tester);
          expect(tester.takeException(), isNull);
        });
      }
      for (final width in <double>[360, 1280, 1920, 2560]) {
        testWidgets('$theme, text at 200 per cent, ${width.toInt()} wide', (
          tester,
        ) async {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await _pump(tester, size: Size(width, 800), light: light);
          await _scrollThrough(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('the accessibility guidelines', () {
    for (final light in <bool>[true, false]) {
      for (final size in const <Size>[Size(390, 844), Size(1280, 800)]) {
        testWidgets('${light ? 'light' : 'dark'}, ${size.width.toInt()} wide', (
          tester,
        ) async {
          final semantics = tester.ensureSemantics();
          await _pump(tester, size: size, light: light);
          await settleImages(tester);
          final position = tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position;
          // A screen at a time, because the guidelines only look at what is on the screen.
          while (true) {
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            if (position.pixels >= position.maxScrollExtent) {
              break;
            }
            position.jumpTo(
              (position.pixels + size.height)
                  .clamp(0, position.maxScrollExtent)
                  .toDouble(),
            );
            await tester.pumpAndSettle();
          }
          semantics.dispose();
        });
      }
    }
  });
}
