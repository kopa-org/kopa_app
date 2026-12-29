/// The line a player plays in. Decides the colour of their shirt and circle
/// everywhere in the app, and the order of the squad.
enum PlayerLine {
  goalkeeper,
  defence,
  midfield,
  attack,
  unknown;

  /// From the position stored on a player: a current code ("centre_back") or
  /// older free text in Danish or English.
  factory PlayerLine.of(String? position) {
    final value = position?.toLowerCase().trim() ?? '';
    if (value.isEmpty) return unknown;

    bool has(List<String> words) => words.any(value.contains);

    if (has(const ['keeper', 'målmand', 'maalmand', 'malmand'])) {
      return goalkeeper;
    }
    if (has(const ['stopper', 'forsvar', 'defender', 'defen', 'back']) &&
        !has(const ['midfield'])) {
      return defence;
    }
    if (has(const ['midfield', 'midt', 'cm', 'dm', 'om'])) return midfield;
    if (has(const [
      'wing',
      'striker',
      'angreb',
      'angriber',
      'attack',
      'forward',
    ])) {
      return attack;
    }
    return unknown;
  }
}
