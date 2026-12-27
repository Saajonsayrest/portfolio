import '../content/profile.dart';

/// "100,000+" becomes "100,000+ installs". "seven listings" stays as it is.
String listingInstalls(PlayListing listing) =>
    RegExp(r'^\d').hasMatch(listing.installs)
    ? '${listing.installs} installs'
    : listing.installs;
