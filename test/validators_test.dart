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
      expect(AppValidators.strongPassword('Ab1@'), contains('Faltan'));
      expect(AppValidators.strongPassword('Banco123#'), contains('Solo se permiten'));
    });

    test('personName exige minimo 2 caracteres, maximo 50 y solo letras/espacios', () {
      expect(AppValidators.personName('A', 'El primer nombre'),
          'El primer nombre debe tener al menos 2 caracteres.');
      expect(AppValidators.personName('Ana1', 'El primer nombre'),
          'El primer nombre solo debe contener letras y espacios.');
      expect(AppValidators.personName('Ana María', 'El primer nombre'), isNull);
      expect(AppValidators.personName('', 'El segundo nombre', optional: true),
          isNull);
      expect(AppValidators.personName('123', 'El segundo nombre', optional: true),
          'El segundo nombre solo debe contener letras y espacios.');
      expect(AppValidators.optionalMaxLength('12345678901', 'No. interior', max: 10),
          'No. interior no debe exceder 10 caracteres.');
      expect(AppValidators.optionalMaxLength('4B', 'No. interior', max: 10), isNull);
    });

    test('confirmPassword valida coincidencia exacta de contraseñas', () {
      expect(AppValidators.confirmPassword('Banco123@', 'Banco123@'), isNull);
      expect(AppValidators.confirmPassword('', 'Banco123@'), isNotNull);
      expect(AppValidators.confirmPassword('Otra123@', 'Banco123@'), isNotNull);
    });

    test('curp y rfc validan longitud y estructura', () {
      expect(AppValidators.curp('GARC900101HDFRRL09'), isNull);
      expect(AppValidators.curp('12345'), contains('5/18'));
      expect(AppValidators.rfc('GARC900101ABC'), isNull);
      expect(AppValidators.rfc('INVALIDO'), contains('8/13'));
    });

    test('otp6, phone10, postalCode, recoveryCode y amount validan rangos', () {
      expect(AppValidators.otp6('482910'), isNull);
      expect(AppValidators.otp6('12345'), contains('Faltan 1'));
      expect(AppValidators.phone10('5512345678'), isNull);
      expect(AppValidators.phone10('5512'), contains('Faltan 6'));
      expect(AppValidators.postalCode('06700'), isNull);
      expect(AppValidators.postalCode('067'), contains('Faltan 2'));
      expect(AppValidators.recoveryCode('ABCD-2345'), isNull);
      expect(AppValidators.recoveryCode('malo'), isNotNull);
      expect(AppValidators.amount('100.50'), isNull);
      expect(AppValidators.amount('0.50'), isNotNull);
      expect(AppValidators.amount('100.123'), isNotNull);
      expect(
        AppValidators.amount(
          '12345678901',
          min: 1,
          max: 999999999999,
          maxIntegerDigits: 10,
        ),
        contains('Máximo 10 dígitos enteros'),
      );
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
