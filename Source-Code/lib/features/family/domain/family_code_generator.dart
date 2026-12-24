import 'dart:math';

/// Generates a non-predictable local family identification code (`MM-XXXX-XXXX`).
///
/// NOTE: This code is stored locally only as a foundation for future features.
/// It does NOT provide online/cloud multi-device synchronization.
abstract final class FamilyCodeGenerator {
  static const String _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String generate({Random? random}) {
    final Random rng = random ?? Random.secure();
    String chunk() => List<String>.generate(
          4,
          (_) => _alphabet[rng.nextInt(_alphabet.length)],
        ).join();
    return 'MM-${chunk()}-${chunk()}';
  }
}
