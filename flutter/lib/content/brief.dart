// The project brief of /contact/: the answers, the checks, and the text that is sent.
// PURE DART: no Flutter import, so `dart run` and plain unit tests can use it.
//
// Nothing here sends or stores anything. The page builds a link or copies the text, and the
// visitor presses the final button in their own mail or WhatsApp app.
import 'copy.dart';
import 'site.dart';

/// Longest `mailto:` link built in full. Some mail apps cut a link near 2,000 characters.
const int kMailtoLimit = 1900;

/// Longest `wa.me` link built in full.
const int kWhatsappLimit = 3500;

/// What a visitor typed, and what is derived from it.
class Brief {
  const Brief({
    this.types = const <String>{},
    this.platform,
    this.timeline,
    this.budget,
    this.name = '',
    this.message = '',
    this.link = '',
  });

  static const int messageMin = 20;
  static const int messageMax = 600;

  /// The `?type=` value of a link such as `/contact/?type=media`, or several ids with commas.
  /// An id that is not a known need is ignored.
  factory Brief.fromTypeParam(String? param) {
    if (param == null || param.isEmpty) {
      return const Brief();
    }
    final known = ContactCopy.types.map((t) => t.$1).toSet();
    return Brief(
      types: param
          .split(',')
          .map((id) => id.trim())
          .where(known.contains)
          .toSet(),
    );
  }

  /// Ids from `ContactCopy.types`.
  final Set<String> types;
  final String? platform;
  final String? timeline;
  final String? budget;
  final String name;
  final String message;
  final String link;

  Brief copyWith({
    Set<String>? types,
    String? platform,
    String? timeline,
    String? budget,
    String? name,
    String? message,
    String? link,
  }) {
    return Brief(
      types: types ?? this.types,
      platform: platform ?? this.platform,
      timeline: timeline ?? this.timeline,
      budget: budget ?? this.budget,
      name: name ?? this.name,
      message: message ?? this.message,
      link: link ?? this.link,
    );
  }

  // Checks. Each returns the words to show under the field, or null when the answer is fine.

  String? get typeError => types.isEmpty ? ContactCopy.errorType : null;
  String? get platformError =>
      platform == null ? ContactCopy.errorPlatform : null;
  String? get timelineError =>
      timeline == null ? ContactCopy.errorTimeline : null;
  String? get budgetError => budget == null ? ContactCopy.errorBudget : null;
  String? get nameError => name.trim().isEmpty ? ContactCopy.errorName : null;

  String? get messageError {
    final length = message.trim().length;
    if (length < messageMin) {
      return ContactCopy.errorMessageShort;
    }
    if (length > messageMax) {
      return ContactCopy.errorMessageLong;
    }
    return null;
  }

  String? get linkError {
    final text = link.trim();
    return text.isEmpty || looksLikeWebAddress(text)
        ? null
        : ContactCopy.errorLink;
  }

  /// Every error of step [step] (0 to 3), in the order the fields appear.
  List<String> stepErrors(int step) {
    final errors = switch (step) {
      0 => <String?>[typeError],
      1 => <String?>[platformError],
      2 => <String?>[timelineError],
      _ => <String?>[budgetError, nameError, messageError, linkError],
    };
    return <String>[for (final error in errors) ?error];
  }

  bool stepValid(int step) => stepErrors(step).isEmpty;

  /// True when all four steps are answered correctly.
  bool get isComplete => List<int>.generate(4, (i) => i).every(stepValid);

  // The text.

  /// Labels of the chosen needs, in the order of the options.
  List<String> get typeLabels => <String>[
    for (final (id, label) in ContactCopy.types)
      if (types.contains(id)) label,
  ];

  String get subject =>
      '${ContactCopy.subjectPrefix}: ${typeLabels.join(', ')}';

  /// Plain text, every answer on its own line. The name and the link come last.
  String get body {
    final lines = <String>[
      '${ContactCopy.briefNeeds}: ${typeLabels.join(', ')}',
      '${ContactCopy.briefPlatform}: ${platform ?? ''}',
      '${ContactCopy.briefTimeline}: ${timeline ?? ''}',
      '${ContactCopy.briefBudget}: ${budget ?? ''}',
      '',
      '${ContactCopy.briefAbout}:',
      message.trim(),
      '',
      '${ContactCopy.briefName}: ${name.trim()}',
      if (link.trim().isNotEmpty) '${ContactCopy.briefLink}: ${link.trim()}',
    ];
    return lines.join('\n');
  }

  /// The subject and the body together, for the Copy button.
  String get plainText => '$subject\n\n$body';

  Uri _mailto(String text) => Uri.parse(
    'mailto:${site.email}'
    '?subject=${_encode(subject)}'
    '&body=${_encode(text)}',
  );

  Uri _whatsapp(String text) =>
      Uri.parse('${site.whatsappUrl}?text=${_encode(text)}');

  /// The whole brief in a `mailto:` link.
  Uri get mailto => _mailto(body);

  /// True when [mailto] is too long for some mail apps. Then use [mailtoShort] and copy the
  /// brief to the clipboard as well.
  bool get mailtoTooLong => mailto.toString().length > kMailtoLimit;

  /// A link with a short body, for a brief that does not fit in one.
  Uri get mailtoShort => _mailto(ContactCopy.briefLongBody);

  /// The whole brief in a `wa.me` link.
  Uri get whatsapp => _whatsapp(plainText);

  bool get whatsappTooLong => whatsapp.toString().length > kWhatsappLimit;

  Uri get whatsappShort => _whatsapp(ContactCopy.briefLongBody);

  /// Percent encoding with `%20` for a space (a `+` would show as a plus in a mail app) and
  /// `%0D%0A` for a line break, as RFC 6068 asks.
  static String _encode(String text) => Uri.encodeComponent(
    text.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n'),
  );
}

/// The words and the limits for web/brief.js, which writes the same brief on the page. The page
/// carries them, so no word stands in the script. test/brief_script_test.dart compares the two.
Map<String, Object> get briefForScript => <String, Object>{
  'types': <String, String>{
    for (final (id, label) in ContactCopy.types) id: label,
  },
  'errors': <String, String>{
    'types': ContactCopy.errorType,
    'platform': ContactCopy.errorPlatform,
    'timeline': ContactCopy.errorTimeline,
    'budget': ContactCopy.errorBudget,
    'short': ContactCopy.errorMessageShort,
    'long': ContactCopy.errorMessageLong,
    'name': ContactCopy.errorName,
    'link': ContactCopy.errorLink,
  },
  'labels': <String, String>{
    'subject': ContactCopy.subjectPrefix,
    'needs': ContactCopy.briefNeeds,
    'platform': ContactCopy.briefPlatform,
    'timeline': ContactCopy.briefTimeline,
    'budget': ContactCopy.briefBudget,
    'about': ContactCopy.briefAbout,
    'name': ContactCopy.briefName,
    'link': ContactCopy.briefLink,
  },
  'email': site.email,
  'whatsapp': site.whatsappUrl,
  'longBody': ContactCopy.briefLongBody,
  'copied': ContactCopy.copied,
  'notYet': ContactCopy.reviewNotYet,
  'min': Brief.messageMin,
  'max': Brief.messageMax,
  'mailtoLimit': kMailtoLimit,
  'whatsappLimit': kWhatsappLimit,
};

/// True for `https://example.com/a`, `http://example.com`, and `example.com/a` with no scheme.
/// No spaces, a host with a dot, and a web scheme.
bool looksLikeWebAddress(String text) {
  final value = text.trim();
  if (value.isEmpty || value.contains(RegExp(r'\s'))) {
    return false;
  }
  // `mailto:me@example.com` and `javascript:...` have a scheme but no `//`. Without this check
  // they would be given `https://` and pass as a host with a user name.
  final otherScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:(?!//)(?!\d)');
  if (!value.contains('://') &&
      (otherScheme.hasMatch(value) || value.contains('@'))) {
    return false;
  }
  final withScheme = value.contains('://') ? value : 'https://$value';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || !uri.hasAuthority) {
    return false;
  }
  if (uri.scheme != 'http' && uri.scheme != 'https') {
    return false;
  }
  final host = uri.host;
  return host.contains('.') &&
      !host.startsWith('.') &&
      !host.endsWith('.') &&
      !host.contains('..');
}
