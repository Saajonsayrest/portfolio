// sitemap.xml and robots.txt for the build of tool/build_flutter_only.sh.
// Run from the flutter/ folder: dart run tool/site_files.dart <build folder>
import 'dart:io';

import 'package:sajon_portfolio/content/static_pages.dart';

void main(List<String> args) {
  File('${args.first}/sitemap.xml').writeAsStringSync(renderSitemap());
  File('${args.first}/robots.txt').writeAsStringSync(renderRobots());
}
