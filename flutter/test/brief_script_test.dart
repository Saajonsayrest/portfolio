// web/brief.js writes the brief on the page. It has to be the brief of lib/content/brief.dart, letter by
// letter. The script runs in node here, with the words that the page carries.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/brief.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/static_pages.dart';
import 'package:sajon_portfolio/content/routes.dart';

const String _run = r'''
const files = require('fs');
const box = { exports: {} };
new Function('module', files.readFileSync('web/brief.js', 'utf8'))(box);
const tool = box.exports;
const work = JSON.parse(files.readFileSync(0, 'utf8'));
const out = {
  briefs: work.answers.map((answers) => tool.briefOf(work.words, answers)),
  links: work.links.map(tool.looksLikeWebAddress),
};
process.stdout.write(JSON.stringify(out));
''';

Future<Map<String, Object?>> _node(Map<String, Object?> work) async {
  final node = await Process.start('node', <String>['-e', _run]);
  node.stdin.write(jsonEncode(work));
  await node.stdin.close();
  final answer = await node.stdout.transform(utf8.decoder).join();
  final trouble = await node.stderr.transform(utf8.decoder).join();
  expect(await node.exitCode, 0, reason: trouble);
  return jsonDecode(answer) as Map<String, Object?>;
}

void main() {
  const good = Brief(
    types: <String>{'media', 'new-app'},
    platform: 'Both',
    timeline: '1 to 3 months',
    budget: '2,000 to 5,000',
    name: 'Asha Rai',
    message: 'A video app for a small school network.\nTeachers upload lessons & parents watch 100% of them (it\'s free!).',
  );
  final briefs = <Brief>[
    const Brief(),
    good,
    good.copyWith(link: '  https://example.com/app?a=1&b=2  '),
    good.copyWith(link: 'not a link', name: '   '),
    good.copyWith(message: '   ${'a' * 19}   '),
    good.copyWith(message: 'a' * 20),
    good.copyWith(message: 'a' * 601),
    // Too long for a link: letters that take nine signs each in an address.
    good.copyWith(message: 'नमस्ते ' * 80),
    good.copyWith(
      message: 'A line with an emoji 🎬 and a\r\nWindows line break, ~*.',
    ),
  ];
  const links = <String>[
    'https://example.com/app',
    'http://example.com',
    'example.com/a',
    'example.com:8080',
    'https://example.com:abc',
    'HTTPS://Example.COM',
    'not a link',
    'ftp://example.com',
    'localhost',
    'https://example..com',
    'https://.example.com',
    'example.com.',
    'mailto:me@example.com',
    'me@example.com',
    'https://me@example.com/a',
    'javascript:alert(1)',
    'example.com/?next=https://other.com',
    '',
  ];

  test('the script writes the same brief as the Dart code', () async {
    final result = await _node(<String, Object?>{
      'words': briefForScript,
      'answers': <Object>[
        for (final brief in briefs)
          <String, Object>{
            'types': brief.types.toList(),
            'platform': brief.platform ?? '',
            'timeline': brief.timeline ?? '',
            'budget': brief.budget ?? '',
            'message': brief.message,
            'name': brief.name,
            'link': brief.link,
          },
      ],
      'links': links,
    });
    final written = (result['briefs']! as List<Object?>)
        .cast<Map<String, Object?>>();
    for (final (i, brief) in briefs.indexed) {
      final script = written[i];
      expect(script['text'], brief.plainText, reason: 'text $i');
      expect(script['email'], <String, Object?>{
        'href': '${brief.mailtoTooLong ? brief.mailtoShort : brief.mailto}',
        'long': brief.mailtoTooLong,
      }, reason: 'email $i');
      expect(script['whatsapp'], <String, Object?>{
        'href':
            '${brief.whatsappTooLong ? brief.whatsappShort : brief.whatsapp}',
        'long': brief.whatsappTooLong,
      }, reason: 'whatsapp $i');
      expect(script['errors'], <String, String>{
        'types': ?brief.typeError,
        'platform': ?brief.platformError,
        'timeline': ?brief.timelineError,
        'budget': ?brief.budgetError,
        'message': ?brief.messageError,
        'name': ?brief.nameError,
        'link': ?brief.linkError,
      }, reason: 'errors $i');
    }
    expect(briefs.where((brief) => brief.mailtoTooLong), isNotEmpty);
    expect(result['links'], <bool>[
      for (final link in links) looksLikeWebAddress(link),
    ], reason: '$links');
  });

  test('the page has every question, and the script knows every part of it', () {
    final page = renderShell(
      siteRoutes.firstWhere((route) => route.path == contactPath),
    );
    final script = File('web/brief.js').readAsStringSync();
    for (final (id, _) in ContactCopy.types) {
      expect(page, contains('name="types" value="$id"'));
    }
    for (final (key, options) in <(String, List<String>)>[
      ('platform', ContactCopy.platforms),
      ('timeline', ContactCopy.timelines),
      ('budget', ContactCopy.budgets),
    ]) {
      for (final option in options) {
        expect(page, contains('name="$key" value="$option"'));
      }
    }
    for (final match in RegExp(
      "querySelector(?:All)?\\('\\.(sh-[a-z-]+)'",
    ).allMatches(script)) {
      expect(
        page,
        contains(RegExp('class="[^"]*\\b${match.group(1)}\\b')),
        reason: match.group(1),
      );
    }
    for (final match in RegExp(r"say\('([a-z]+)'").allMatches(script)) {
      expect(page, contains('data-say="${match.group(1)}"'));
    }
    // No word of the site stands in the script, and it keeps and sends nothing.
    expect(script, isNot(contains('Storage')));
    expect(script, isNot(contains('fetch(')));
  });
}
