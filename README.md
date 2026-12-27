# sajon.com.np

The personal site of Sajon Shrestha, a Flutter and mobile engineer in Kathmandu. It is live at <https://sajon.com.np>.

Since December 2026 the site is a Flutter web app. It lives in `flutter/`. The older Astro site is still in the repo root (`src/`, `public/`, `astro.config.mjs`) so it can be brought back.

## What it is

- A Flutter web app built with `flutter build web --wasm`. It has a JavaScript fallback for browsers without WebAssembly GC.
- Every page is also prerendered to plain HTML, so search engines and link previews see real text before the app starts. The app replaces that HTML once the first frame is drawn.
- Pages are Home, Work, Services, About, CV, Contact, seven case studies and a 404.
- No server, no database, no analytics and no cookies. The project brief on the Contact page is sent by email or WhatsApp and nothing is stored.
- Hosted on Firebase Hosting with the custom domain `sajon.com.np`.

## Built with

Flutter 3.47.4 and Dart 3.13.3, `go_router`, `flutter_svg`, `url_launcher` and `package:web`. Fonts are Anybody and Figtree, both bundled, so the page makes no request to a font host.

## Where things are

```
flutter/
  lib/content/     every fact and every sentence, as Dart
  lib/design/      colours, type, spacing, motion
  lib/pages/       one folder per page
  lib/widgets/     shared pieces such as the phone, the project card and the glass
  lib/showcase/    the demo phone on the Services page
  assets/          icons, fonts, the photo and the store screenshots
  web/             the HTML shell, the manifest, share images and icons
  test/            widget tests, accessibility tests and golden pictures
  tool/            build, prerender and check scripts
  plan/            planning notes, not committed
firebase.json      hosting config for the Flutter site
firebase.astro.json  hosting config for the old Astro site, kept for a rollback
```

The facts come from `src/data/profile.ts` and are mirrored in `flutter/lib/content/profile.dart`. A test compares the two and fails on any difference, so change `profile.ts` first.

## Commands

Run these from `flutter/`.

```bash
flutter run -d chrome      # local run
bash tool/check.sh         # analyze, all tests, export the copy, run the text check
bash tool/build.sh         # release build, prerender, and checks on the output
```

The golden pictures of the pages stay out of git. Make them again after a visual change with

```bash
flutter test --update-goldens test/golden_test.dart test/brand_assets_test.dart
```

The share images (`web/og/`) and the icons (`web/icons/`, `web/favicon.png`) come from the same test and are committed.

## Deploy

1. `bash tool/build.sh` inside `flutter/`.
2. From the repo root, `firebase deploy --only hosting`. Add `--account <email>` when the default login is another account. A push to GitHub does not change the site.
3. Open <https://sajon.com.np> and check a page, a case study and the CV link.

To look at a build first, deploy it to a preview channel with `firebase hosting:channel:deploy flutter-preview --expires 14d`. The preview link is public to anyone who has it.

The app files are cached for five minutes, the fonts and the pictures for longer (see `headers` in `firebase.json`). A file marked `no-cache` is fetched in full on every load, which made each reload feel slow, so keep it for nothing. After a deploy, a visitor can see the old build for up to five minutes.

## How the start works

The page is plain HTML first, and the app loads behind it. While it loads, a loader (the name and a thin sliding line, in `web/index.html`) covers the plain page, so nobody sees the plain page turn into the app. It steps aside if the app fails or takes more than ten seconds, and it never shows without scripts. `web/flutter_bootstrap.js` fades the app in about 150 ms after its first frame. While the plain page still covers the app, the app skips its entrance animations (`shellStillCovers`), so there is no wait for them. The home page also waits, for at most one second, until the picture on the phone has loaded. `performance.getEntriesByType('mark')` in the browser console shows `flutter-first-frame` and `app-ready`.

## Roll back

Firebase keeps every release. In the Firebase console, open Hosting, then Release history, and roll back to an earlier version.

To bring the old Astro site back from this repo, run `npm install` and `npm run build`, then copy `firebase.astro.json` over `firebase.json` and deploy.

## Rules for the content

Only public facts go on the site. A screenshot is used only if it shows no real person's name, number or address. The We Preach screens are shown with the client's permission, and the site says the app is not released yet.
