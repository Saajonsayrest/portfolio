import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/content/brief.dart';
import 'package:sajon_portfolio/content/copy.dart';
import 'package:sajon_portfolio/content/profile.dart';
import 'package:sajon_portfolio/content/site.dart';

const Brief _good = Brief(
  types: <String>{'media', 'new-app'},
  platform: 'Both',
  timeline: '1 to 3 months',
  budget: '2,000 to 5,000',
  name: 'Asha Rai',
  message: 'A video app for a small school network. Teachers upload lessons and parents watch them.',
);

String _decodeBody(Uri uri) {
  // Read the raw query, never `queryParameters`, which would turn a plus into a space.
  final query = uri.toString().split('?').last;
  final body = query.split('&body=').last;
  return Uri.decodeComponent(body);
}

void main() {
  group('Brief.fromTypeParam', () {
    test('reads one id, several ids, and ignores unknown ones', () {
      expect(Brief.fromTypeParam('media').types, <String>{'media'});
      expect(Brief.fromTypeParam('media, payments').types, <String>{
        'media',
        'payments',
      });
      expect(Brief.fromTypeParam('nonsense').types, isEmpty);
      expect(Brief.fromTypeParam('media,nonsense').types, <String>{'media'});
      expect(Brief.fromTypeParam(null).types, isEmpty);
      expect(Brief.fromTypeParam('').types, isEmpty);
    });

    test('every brief type a project or service opens is a known need', () {
      final known = ContactCopy.types.map((t) => t.$1).toSet();
      for (final project in projects) {
        expect(known, contains(project.briefType), reason: project.slug);
      }
      for (final service in services) {
        expect(known, contains(service.briefType), reason: service.id);
      }
    });
  });

  group('checks', () {
    test('an empty brief fails every step and says why', () {
      const empty = Brief();
      expect(empty.stepErrors(0), <String>[ContactCopy.errorType]);
      expect(empty.stepErrors(1), <String>[ContactCopy.errorPlatform]);
      expect(empty.stepErrors(2), <String>[ContactCopy.errorTimeline]);
      expect(empty.stepErrors(3), <String>[
        ContactCopy.errorBudget,
        ContactCopy.errorName,
        ContactCopy.errorMessageShort,
      ]);
      expect(empty.isComplete, isFalse);
    });

    test('a good brief passes every step', () {
      for (var step = 0; step < 4; step++) {
        expect(_good.stepValid(step), isTrue, reason: 'step $step');
      }
      expect(_good.isComplete, isTrue);
    });

    test('the message needs 20 to 600 characters, counted after trimming', () {
      expect(
        _good.copyWith(message: '   ${'a' * 19}   ').messageError,
        ContactCopy.errorMessageShort,
      );
      expect(_good.copyWith(message: 'a' * 20).messageError, isNull);
      expect(_good.copyWith(message: 'a' * 600).messageError, isNull);
      expect(
        _good.copyWith(message: 'a' * 601).messageError,
        ContactCopy.errorMessageLong,
      );
    });

    test('the name must not be only spaces', () {
      expect(_good.copyWith(name: '   ').nameError, ContactCopy.errorName);
    });

    test(
      'the link is optional, and must look like a web address when given',
      () {
        expect(_good.linkError, isNull);
        expect(
          _good.copyWith(link: 'https://example.com/app').linkError,
          isNull,
        );
        expect(_good.copyWith(link: 'example.com').linkError, isNull);
        expect(
          _good.copyWith(link: 'not a link').linkError,
          ContactCopy.errorLink,
        );
        expect(
          _good.copyWith(link: 'ftp://example.com').linkError,
          ContactCopy.errorLink,
        );
        expect(
          _good.copyWith(link: 'localhost').linkError,
          ContactCopy.errorLink,
        );
        expect(
          _good.copyWith(link: 'https://example..com').linkError,
          ContactCopy.errorLink,
        );
      },
    );
  });

  group('the text', () {
    test('the subject names the needs in the order of the options', () {
      expect(_good.subject, 'Project brief: New app, Video or audio features');
    });

    test(
      'every answer is on its own line, the name and the link come last',
      () {
        final lines = _good
            .copyWith(link: 'https://example.com/app')
            .body
            .split('\n');
        expect(lines.first, 'Needs: New app, Video or audio features');
        expect(lines, contains('Platform: Both'));
        expect(lines, contains('Timeline: 1 to 3 months'));
        expect(lines, contains('Budget (USD): 2,000 to 5,000'));
        expect(lines[lines.length - 2], 'Name: Asha Rai');
        expect(lines.last, 'Link: https://example.com/app');
      },
    );

    test('without a link the last line is the name', () {
      expect(_good.body.split('\n').last, 'Name: Asha Rai');
    });

    test(
      'the plain text for the Copy button holds the subject and the body',
      () {
        expect(_good.plainText, startsWith(_good.subject));
        expect(_good.plainText, endsWith(_good.body));
      },
    );
  });

  group('mailto', () {
    test('goes to the site email, with a subject and a body', () {
      final uri = _good.mailto;
      expect(uri.scheme, 'mailto');
      expect(uri.toString(), startsWith('mailto:${site.email}?subject='));
      expect(uri.toString(), contains('&body='));
    });

    test('spaces are %20, never a plus, and line breaks are %0D%0A', () {
      final text = _good.mailto.toString();
      expect(text, contains('Project%20brief'));
      expect(text, isNot(contains('+')));
      expect(text, contains('%0D%0A'));
      expect(text, isNot(contains('%0A%0A')));
    });

    test('decodes back to the same body, with real line breaks', () {
      expect(_decodeBody(_good.mailto), _good.body.replaceAll('\n', '\r\n'));
    });

    test('keeps a plus, an ampersand, a hash and a question mark', () {
      final tricky = _good.copyWith(
        message:
            'Need C++ & Kotlin, 100% offline? Budget is #1. Two more words.',
      );
      expect(
        _decodeBody(tricky.mailto),
        contains('Need C++ & Kotlin, 100% offline? Budget is #1.'),
      );
      // The only & and ? left in the link are the two that separate the parts.
      final raw = tricky.mailto.toString();
      expect('&'.allMatches(raw).length, 1);
      expect('?'.allMatches(raw).length, 1);
    });

    test('a long English brief at the 600 character cap fits in 1,900', () {
      final long = _good.copyWith(
        message: List<String>.filled(110, 'a few').join(' ').substring(0, 600),
        link: 'https://example.com/a/long/path/to/a/design/file',
      );
      expect(long.messageError, isNull);
      expect(long.mailto.toString().length, lessThanOrEqualTo(kMailtoLimit));
      expect(long.mailtoTooLong, isFalse);
    });

    test('600 line breaks do not fit, and the short link does', () {
      final breaks = _good.copyWith(message: '\n' * 300 + 'x' * 300);
      // Trimming removes the leading breaks, so use breaks inside the text.
      final inside = _good.copyWith(message: ('ab\n' * 200));
      expect(inside.messageError, isNull);
      expect(inside.mailtoTooLong, isTrue);
      expect(inside.mailtoShort.toString().length, lessThan(kMailtoLimit));
      expect(breaks.mailtoShort.toString().length, lessThan(kMailtoLimit));
    });

    test(
      '600 Nepali letters make a link too long, and the short one stays small',
      () {
        final nepali = _good.copyWith(
          message: List<String>.filled(
            100,
            'मलाई एप',
          ).join(' ').substring(0, 600),
          name: 'सजन',
        );
        expect(nepali.messageError, isNull);
        expect(nepali.mailtoTooLong, isTrue);
        expect(nepali.mailtoShort.toString().length, lessThan(kMailtoLimit));
        // The full text still round trips.
        expect(
          _decodeBody(nepali.mailto),
          nepali.body.replaceAll('\n', '\r\n'),
        );
      },
    );

    test('emoji and accents round trip', () {
      final fancy = _good.copyWith(
        message: 'Café app für Kinder 🎈 with a drawing board and a 日本語 mode.',
        name: 'Zoë',
      );
      expect(_decodeBody(fancy.mailto), fancy.body.replaceAll('\n', '\r\n'));
    });
  });

  group('WhatsApp', () {
    test('uses the number of the site and carries the whole brief', () {
      final uri = _good.whatsapp;
      expect(uri.toString(), startsWith('${site.whatsappUrl}?text='));
      expect(
        Uri.decodeComponent(uri.toString().split('?text=').last),
        _good.plainText.replaceAll('\n', '\r\n'),
      );
    });

    test('a brief at the cap fits, and the short link is always small', () {
      final long = _good.copyWith(message: 'word ' * 119);
      expect(long.whatsappTooLong, isFalse);
      expect(_good.whatsappShort.toString().length, lessThan(300));
    });
  });

  group('looksLikeWebAddress', () {
    test('accepts normal addresses', () {
      for (final good in <String>[
        'https://example.com',
        'http://example.com/path?x=1',
        'example.com',
        'www.example.co.uk/page',
        'play.google.com/store/apps/details?id=com.example.app',
      ]) {
        expect(looksLikeWebAddress(good), isTrue, reason: good);
      }
    });

    test('rejects what is not an address', () {
      for (final bad in <String>[
        '',
        '   ',
        'hello',
        'two words.com',
        'mailto:me@example.com',
        'javascript:alert(1)',
        'https://',
        '.com',
        'example.',
      ]) {
        expect(looksLikeWebAddress(bad), isFalse, reason: bad);
      }
    });
  });
}
