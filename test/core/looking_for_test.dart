import 'package:flutter_test/flutter_test.dart';
import 'package:shadchan/models/person.dart';
import 'package:shadchan/utils/enums.dart';
import 'package:shadchan/utils/looking_for.dart';

Person _p(Gender gender) => Person(
  id: 'p',
  firstName: 'א',
  lastName: '',
  gender: gender,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  preferredMinAge: 24,
  preferredMaxAge: 30,
  preferredReligiousLevels: const <ReligiousLevel>[ReligiousLevel.datiLeumi],
);

void main() {
  test('a man looking: the woman sought is written as a woman', () {
    final List<String> lines = LookingFor.lines(_p(Gender.male));
    expect(lines, contains('מחפש דתייה לאומית'));
    expect(lines, contains('מישהי בגיל 24–30'));
    expect(LookingFor.heading(Gender.male), 'מה הוא מחפש');
  });

  test('a woman looking: the man sought is written as a man', () {
    final List<String> lines = LookingFor.lines(_p(Gender.female));
    expect(lines, contains('מחפשת דתי לאומי'));
    expect(lines, contains('מישהו בגיל 24–30'));
    expect(LookingFor.heading(Gender.female), 'מה היא מחפשת');
  });

  test('every global style has a feminine form of its own', () {
    for (final ReligiousLevel l in ReligiousLevels.global) {
      expect(l.feminineName, isNot(l.displayName), reason: l.name);
    }
  });
}
