import 'package:kopa/l10n/current_l10n.dart';

enum FormationRole { goalkeeper, defender, midfielder, forward }

class PlayerFormation {
  final String label;
  final List<FormationSlot> slots;

  const PlayerFormation({required this.label, required this.slots});

  factory PlayerFormation.fromString(String formation,
      {required int playerCount}) {
    final lineCounts = _parseFormation(formation) ??
        _parseFormation(playerCount == 11 ? '4-3-3' : '2-3-1')!;

    return PlayerFormation(
      label: lineCounts.join('-'),
      slots: _buildSlots(lineCounts),
    );
  }

  static List<int>? _parseFormation(String formation) {
    final parts = formation
        .trim()
        .split('-')
        .where((part) => part.trim().isNotEmpty)
        .toList();
    if (parts.isEmpty) return null;

    final counts = <int>[];
    for (final part in parts) {
      final count = int.tryParse(part);
      if (count == null || count < 1 || count > 5) return null;
      counts.add(count);
    }

    return counts;
  }

  static List<FormationSlot> _buildSlots(List<int> lineCounts) {
    final slots = <FormationSlot>[
      FormationSlot(
        0.50,
        0.87,
        FormationRole.goalkeeper,
        currentL10n.uiGk,
        currentL10n.uiGoalkeeper,
      ),
    ];

    final lineYValues = _lineYValues(lineCounts.length);
    for (var lineIndex = 0; lineIndex < lineCounts.length; lineIndex++) {
      final count = lineCounts[lineIndex];
      final y = lineYValues[lineIndex];
      final role = _roleForLine(lineIndex, lineCounts.length);
      final fallbackLabel = _fallbackLabelForRole(role);
      final fallbackName = _fallbackNameForRole(role);

      for (var playerIndex = 0; playerIndex < count; playerIndex++) {
        final edge = _edgeFor(count);
        final x = count == 1
            ? 0.50
            : edge + (1 - 2 * edge) / (count - 1) * playerIndex;
        // The middle of three stands a little behind the two beside them.
        final isMiddleOfThree = count == 3 && playerIndex == 1;
        slots.add(
          FormationSlot(
            x,
            isMiddleOfThree ? y + 0.04 : y,
            role,
            fallbackLabel,
            fallbackName,
            maxWidth: count > 4 ? .18 : 1,
          ),
        );
      }
    }

    return slots;
  }

  /// How far the outer players of a line stand from the side line.
  static double _edgeFor(int count) => switch (count) {
        2 => 0.29,
        3 => 0.17,
        _ => 0.13,
      };

  /// The own goal is at the bottom, so the attack comes first from the top.
  static List<double> _lineYValues(int lineCount) {
    if (lineCount == 1) return const [0.40];
    return List<double>.generate(
      lineCount,
      (index) => 0.65 - (0.51 / (lineCount - 1)) * index,
    );
  }

  static FormationRole _roleForLine(int lineIndex, int lineCount) {
    if (lineIndex == 0) return FormationRole.defender;
    if (lineIndex == lineCount - 1) return FormationRole.forward;
    return FormationRole.midfielder;
  }

  static String _fallbackLabelForRole(FormationRole role) {
    return switch (role) {
      FormationRole.goalkeeper => currentL10n.uiGk,
      FormationRole.defender => currentL10n.uiPositionShortDefender,
      FormationRole.midfielder => 'M',
      FormationRole.forward => currentL10n.uiPositionShortForward,
    };
  }

  static String _fallbackNameForRole(FormationRole role) {
    return switch (role) {
      FormationRole.goalkeeper => currentL10n.uiGoalkeeper,
      FormationRole.defender => currentL10n.uiDefence,
      FormationRole.midfielder => currentL10n.uiMidfield,
      FormationRole.forward => currentL10n.uiAttack,
    };
  }
}

/// A place on the pitch. [x] and [y] run from 0 to 1, from the top left; the
/// team plays upwards.
class FormationSlot {
  final double x;
  final double y;
  final FormationRole role;
  final String fallbackLabel;
  final String fallbackName;

  /// How much of the pitch's width a player here may take; less than all of
  /// it in a line of five.
  final double maxWidth;

  const FormationSlot(
    this.x,
    this.y,
    this.role,
    this.fallbackLabel,
    this.fallbackName, {
    this.maxWidth = 1,
  });
}
