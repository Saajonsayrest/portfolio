# sajon.com.np

The personal site of Sajon Shrestha, a Flutter and mobile engineer in Kathmandu. It is live at <https://sajon.com.np>.

Since December 2026 the site is written in Dart, in one Flutter project. It lives in `flutter/`. The older Astro site is still in the repo root (`src/`, `public/`, `astro.config.mjs`) so it can be brought back.

## What it is

- One Flutter web app. It is built with `flutter build web --wasm` and has a JavaScript fallback for browsers without WebAssembly GC.
- Pages are Home, Work, Services, About, CV, Contact, a case study for each main project and a page for each smaller app.
- No server, no database, no analytics and no cookies. The project brief on the Contact page is sent by email or WhatsApp and nothing is stored.
- Hosted on Firebase Hosting with the custom domain `sajon.com.np`.

## Built with

Flutter 3.50.4 and Dart 3.14.4, `go_router`, `flutter_svg`, `url_launcher` and `package:web`. Fonts are Anybody and Figtree, both bundled, so the page makes no request to a font host.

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
bash tool/build_flutter_only.sh   # release build of the live site, with sitemap.xml and robots.txt
```

`bash tool/build.sh` still builds the older HTML version into `build/web`. It is not what `firebase.json` serves.

The golden pictures of the pages stay out of git. Make them again after a visual change with

```bash
flutter test --update-goldens test/golden_test.dart test/brand_assets_test.dart
```

The share images (`web/og/`) and the icons (`web/icons/`, `web/favicon.png`) come from the same test and are committed.

## Deploy

1. `bash tool/build_flutter_only.sh` inside `flutter/`.
2. From the repo root, `firebase deploy --only hosting`. Add `--account <email>` when the default login is another account. A push to GitHub does not change the site.
3. Open <https://sajon.com.np> and check a page, a case study and the CV link.

To look at a build first, deploy it to a preview channel with `firebase hosting:channel:deploy all-flutter --expires 14d -c firebase.flutter_only.json`. That config asks search engines to skip the preview. The link is public to anyone who has it.

The app files are cached for five minutes and the pictures and the engine for longer (see `headers` in `firebase.json`). A file marked `no-cache` made each reload feel slow, so the live site does not use it. After a deploy, a visitor can see the old build for up to five minutes.

## How the start works

`flutter/tool/flutter_only/index.html` shows the mark while the app loads, and Flutter draws every page after that. The app starts in `lib/main.dart`. Every address is answered with that one file, so there is one title and one share picture for a link preview. Search engines get less text than from the HTML version.

## Roll back

Firebase keeps every release. In the Firebase console, open Hosting, then Release history, and roll back to an earlier version.

To bring the old Astro site back from this repo, run `npm install` and `npm run build`, then copy `firebase.astro.json` over `firebase.json` and deploy.

## Rules for the content

Only public facts go on the site. A screenshot is used only if it shows no real person's name, number or address. The We Preach screens are shown with the client's permission, and the site says the app is not released yet.
