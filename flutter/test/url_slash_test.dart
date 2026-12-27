import 'package:flutter_test/flutter_test.dart';
import 'package:sajon_portfolio/platform/url_slash.dart';

void main() {
  group('withTrailingSlash', () {
    test('adds the slash to a page path', () {
      expect(withTrailingSlash('/work'), '/work/');
      expect(withTrailingSlash('/work/wipray'), '/work/wipray/');
    });

    test('leaves the root and finished paths alone', () {
      expect(withTrailingSlash('/'), '/');
      expect(withTrailingSlash(''), '');
      expect(withTrailingSlash('/work/'), '/work/');
    });

    test('keeps the query and the fragment after the slash', () {
      expect(withTrailingSlash('/work?x=1'), '/work/?x=1');
      expect(withTrailingSlash('/work#top'), '/work/#top');
      expect(withTrailingSlash('/work?x=1#top'), '/work/?x=1#top');
      expect(withTrailingSlash('/?x=1'), '/?x=1');
    });

    test('does not put a slash after a file', () {
      expect(withTrailingSlash('/og/home.png'), '/og/home.png');
      expect(
        withTrailingSlash('/Sajon-Shrestha-CV.pdf'),
        '/Sajon-Shrestha-CV.pdf',
      );
    });
  });

  group('withoutTrailingSlash', () {
    test('removes the slash from a page path', () {
      expect(withoutTrailingSlash('/work/'), '/work');
      expect(withoutTrailingSlash('/work/wipray/'), '/work/wipray');
    });

    test('leaves the root and slashless paths alone', () {
      expect(withoutTrailingSlash('/'), '/');
      expect(withoutTrailingSlash('/work'), '/work');
    });

    test('keeps the query and the fragment', () {
      expect(withoutTrailingSlash('/work/?x=1'), '/work?x=1');
      expect(withoutTrailingSlash('/work/#top'), '/work#top');
      expect(withoutTrailingSlash('/?x=1'), '/?x=1');
    });
  });

  test('the two undo each other on page paths', () {
    for (final path in <String>['/work', '/work/wipray', '/about?x=1#y']) {
      expect(withoutTrailingSlash(withTrailingSlash(path)), path);
    }
  });
}
