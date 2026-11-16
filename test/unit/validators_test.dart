import 'package:flutter_test/flutter_test.dart';
import 'package:gymtrack/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('refuse un champ vide', () {
      expect(Validators.email(''), isNotNull);
    });
    test('refuse un email invalide', () {
      expect(Validators.email('abc'), isNotNull);
      expect(Validators.email('abc@'), isNotNull);
    });
    test('accepte un email valide', () {
      expect(Validators.email('salim@example.com'), isNull);
    });
  });

  group('Validators.password', () {
    test('refuse moins de 8 caractères', () {
      expect(Validators.password('1234567'), isNotNull);
    });
    test('accepte 8 caractères ou plus', () {
      expect(Validators.password('12345678'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('refuse des mots de passe différents', () {
      final validate = Validators.confirmPassword(() => 'abcdefgh');
      expect(validate('abcdefgi'), isNotNull);
    });
    test('accepte des mots de passe identiques', () {
      final validate = Validators.confirmPassword(() => 'abcdefgh');
      expect(validate('abcdefgh'), isNull);
    });
  });
}
