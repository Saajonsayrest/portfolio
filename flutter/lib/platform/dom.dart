// Everything that touches the browser goes through this one file.
//
// `package:web` does not load on the Dart VM, so a widget that imported it would break
// `flutter test`. The conditional export gives tests the stub and the browser the real thing.
// Both files must expose the same names and signatures.
export 'dom_stub.dart' if (dart.library.js_interop) 'dom_web.dart';
