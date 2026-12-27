import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const Map<String, String> _fontLicences = <String, String>{
  'Anybody': 'assets/fonts/licenses/OFL-Anybody.txt',
  'Figtree': 'assets/fonts/licenses/OFL-Figtree.txt',
};

/// Adds the SIL Open Font Licence text of every bundled font to Flutter's licence page.
void registerFontLicences() {
  LicenseRegistry.addLicense(() async* {
    for (final entry in _fontLicences.entries) {
      final text = await rootBundle.loadString(entry.value);
      yield LicenseEntryWithLineBreaks(<String>[entry.key], text);
    }
  });
}
