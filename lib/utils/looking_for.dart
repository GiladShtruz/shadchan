import 'package:shadchan/models/person.dart';
import 'package:shadchan/utils/enums.dart';

/// "מה הוא מחפש" / "מה היא מחפשת" as lines — **in the gender of the person
/// sought**, never masculine by default (2026-11-29).
///
/// A man who looks for a woman is "מחפש דתייה לאומית · מישהי בגיל 24–30";
/// a woman who looks for a man is "מחפשת דתי לאומי · מישהו בגיל 26–32". The
/// person's own gender decides the verb; the opposite gender decides every
/// word about the one sought. Pure, so it is tested.
abstract final class LookingFor {
  /// The heading over the lines.
  static String heading(Gender? gender) => switch (gender) {
    Gender.female => 'מה היא מחפשת',
    Gender.male => 'מה הוא מחפש',
    _ => 'מה הוא/היא מחפש/ת',
  };

  /// The lines for [p] — empty when the card says nothing about it.
  static List<String> lines(Person p) {
    final bool sheLooks = p.gender == Gender.female;
    final bool heLooks = p.gender == Gender.male;
    // The person sought: a woman when a man looks, a man when a woman does.
    final bool forWoman = heLooks;
    final String verb = sheLooks
        ? 'מחפשת'
        : heLooks
        ? 'מחפש'
        : 'מחפש/ת';
    final String someone = forWoman
        ? 'מישהי'
        : sheLooks
        ? 'מישהו'
        : 'מישהו/י';
    final List<String> out = <String>[];
    if (p.preferredReligiousLevels.isNotEmpty) {
      out.add(
        '$verb ${p.preferredReligiousLevels.map((ReligiousLevel l) => forWoman ? l.feminineName : l.displayName).join(' / ')}',
      );
    }
    final int? minAge = p.preferredMinAge;
    final int? maxAge = p.preferredMaxAge;
    if (minAge != null || maxAge != null) {
      final String range = minAge != null && maxAge != null
          ? '$minAge–$maxAge'
          : minAge != null
          ? 'מ־$minAge'
          : 'עד $maxAge';
      out.add('$someone בגיל $range');
    }
    final int? minH = p.preferredMinHeightCm;
    final int? maxH = p.preferredMaxHeightCm;
    if (minH != null || maxH != null) {
      out.add(
        'גובה ${minH != null && maxH != null
            ? '$minH–$maxH'
            : minH != null
            ? 'מ־$minH'
            : 'עד $maxH'} ס״מ',
      );
    }
    if (p.preferredRegions.isNotEmpty) {
      out.add(
        'אזור: ${p.preferredRegions.map((Region r) => r.displayName).join(' / ')}',
      );
    }
    if (p.preferredMaritalStatuses.isNotEmpty) {
      out.add(
        p.preferredMaritalStatuses
            .map(
              (MaritalStatus s) =>
                  s.displayNameFor(forWoman ? Gender.female : Gender.male),
            )
            .join(' / '),
      );
    }
    return out;
  }
}
