import 'package:bancacore_app/core/utils/formatters.dart';
import 'package:bancacore_app/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppValidators', () {
    test('email valida formato correcto e invalido', () {
      expect(AppValidators.email('cliente@banco.com'), isNull);
      expect(AppValidators.email('correo-malo'), isNotNull);
      expect(AppValidators.email(''), isNotNull);
    });

    test('strongPassword exige complejidad empresarial del backend', () {
      expect(AppValidators.strongPassword('Banco123@'), isNull);
      expect(AppValidators.strongPassword('debil123'), isNotNull);
      expect(AppValidators.strongPassword('SINNUMERO@'), isNotNull);
    });

    test('confirmPassword valida coincidencia exacta de contraseñas', () {
      expect(AppValidators.confirmPassword('Banco123@', 'Banco123@'), isNull);
      expect(AppValidators.confirmPassword('', 'Banco123@'), isNotNull);
      expect(AppValidators.confirmPassword('Otra123@', 'Banco123@'), isNotNull);
    });

    test('curp y rfc validan longitud y estructura', () {
      expect(AppValidators.curp('GARC900101HDFRRL09'), isNull);
      expect(AppValidators.curp('12345'), isNotNull);
      expect(AppValidators.rfc('GARC900101ABC'), isNull);
      expect(AppValidators.rfc('INVALIDO'), isNotNull);
    });

    test('otp6, recoveryCode y amount validan rangos', () {
      expect(AppValidators.otp6('482910'), isNull);
      expect(AppValidators.otp6('12345'), isNotNull);
      expect(AppValidators.recoveryCode('ABCD-2345'), isNull);
      expect(AppValidators.recoveryCode('malo'), isNotNull);
      expect(AppValidators.amount('100.50'), isNull);
      expect(AppValidators.amount('0.50'), isNotNull);
      expect(AppValidators.amount('100.123'), isNotNull);
    });

    test('adultBirthDate exige minimo 18 anos', () {
      final adult = DateTime(DateTime.now().year - 22, 1, 1);
      final minor = DateTime(DateTime.now().year - 16, 1, 1);
      expect(AppValidators.adultBirthDate(adult), isNull);
      expect(AppValidators.adultBirthDate(minor), isNotNull);
    });
  });

  group('AppFormatters', () {
    test('enmascara cuenta bancaria dejando ultimos 4 digitos', () {
      expect(AppFormatters.maskAccount('1234567890'), '•••• 7890');
      expect(AppFormatters.maskAccount('123'), '••••');
    });
  });
}
