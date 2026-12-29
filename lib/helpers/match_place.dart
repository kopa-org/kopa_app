/// A match location split for display: the ground, and the pitch on it.
class MatchPlace {
  final String ground;

  /// "Bane 3", or null when the location names no pitch.
  final String? pitch;

  const MatchPlace(this.ground, this.pitch);

  static final _pitch = RegExp(
    r'\b(?:kunst(?:græs)?|græs)?(?:bane|pitch|field)\b\.?\s*(?:nr\.?\s*)?\w*',
    caseSensitive: false,
  );

  /// "Fælledparken, bane 3" becomes Fælledparken and "Bane 3". An address
  /// keeps only its street, which is enough to recognise it.
  factory MatchPlace.of(String location) {
    final parts = location
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return const MatchPlace('', null);

    final at = parts.lastIndexWhere(
      (part) => _pitch.stringMatch(part)?.length == part.length,
    );
    if (at > 0) {
      final pitch = parts[at];
      return MatchPlace(
        parts.first,
        pitch[0].toUpperCase() + pitch.substring(1),
      );
    }
    return MatchPlace(parts.first, null);
  }
}

/// Opens [location] in the phone's map app.
Uri mapsUriFor(String location) => Uri.https(
    'www.google.com', '/maps/search/', {'api': '1', 'query': location});
