# sajon.com.np, the Flutter site

The portfolio of Sajon Shrestha, a mobile engineer in Kathmandu. It is one Flutter project with thirteen pages: Home, Work, Services, About, CV, Contact and a page for each of seven projects.

## How it is built

Dart code writes every page as finished HTML, so a page opens fast and scrolls like any other. Search engines and link previews read the same file.

The phone on Services is a live Flutter app (`lib/main_demo.dart`). It loads after the page. A device that cannot run it shows pictures of the same screens.

`lib/main.dart` is the whole site as one Flutter app, for `flutter run`. Visitors do not get it.

| Folder | What is in it |
|---|---|
| `lib/content/` | every fact and sentence, and the code that turns them into plain HTML |
| `lib/design/` | colours, type, corners, shadows and motion |
| `lib/pages/` | one folder per page |
| `lib/widgets/`, `lib/shell/` | shared pieces, the two bars and the footer |
| `lib/showcase/` | the demo phone on Services and the "See how this page is built" mode |
| `web/` | the HTML template with its styles, the scripts for the bars, the brief and the live phone, the pictures, the icons and the share images |
| `tool/` | build and check scripts |

Titles are set in Anybody and everything else in Figtree. Both fonts are in `assets/fonts/`, so a visitor's browser asks no font company for them.

A fact changes in `../src/data/profile.ts` first, then in `lib/content/profile.dart`. A test compares the two files.

## Run it

```bash
flutter pub get
flutter run -d chrome
```

## Test it

```bash
flutter test test/static_pages_test.dart   # one file
bash tool/check.sh                         # analyzer, all tests, then a check of the texts
```

The last step of `check.sh` uses a script from Sajon's own machine (`~/.claude/skills/humanize`), so it does not run elsewhere.

## Draw a page without a browser

`test/look/look_test.dart` is a camera. It saves any page at any window size as a PNG:

```bash
flutter test test/look/look_test.dart --update-goldens \
  --dart-define=PAGE=/work/ --dart-define=SIZES=390x844,1440x900 \
  --dart-define=AT=0,900 --dart-define=THEME=both --dart-define=OUT=/tmp/looks
```

`AT` is how far the page is scrolled, and `full` draws the whole page.

The share images in `web/og/` and the icons come from another test. Run it again after a change of a colour, a font or a screenshot, and look at the pictures before you commit them:

```bash
flutter test --update-goldens test/brand_assets_test.dart
```

## Build it

```bash
bash tool/build.sh
```

This makes a release build in `build/web`, writes one HTML file per page with `tool/prerender.dart`, and stops if a page, a share image or a font is missing or too heavy. The README one folder up explains how to put it online.
