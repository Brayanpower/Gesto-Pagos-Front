import 'package:bancacore_app/core/utils/mexican_id_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MexicanIdHelper', () {
    test('calcula prefijo CURP estándar con acentos y género', () {
      final prefix = MexicanIdHelper.computeCurpPrefix(
        primerNombre: 'Sofía',
        apellidoPaterno: 'Pérez',
        apellidoMaterno: 'López',
        birthDate: DateTime(1995, 5, 14),
        generoLabel: 'Femenino',
      );
      expect(prefix, 'PELS950514M');
    });

    test('aplica regla MARIA/JOSE usando segundo nombre y reemplaza palabra inconveniente', () {
      // Paterno: Castro (CA), Materno: Alva (A), Nombre efectivo: Carlos (C) -> CAAC? No:
      // Paterno: Cano (CA), Materno: Casas (C), Nombre efectivo: Ana (A) -> CACA -> CXCA
      final prefix = MexicanIdHelper.computeCurpPrefix(
        primerNombre: 'María',
        segundoNombre: 'Ana',
        apellidoPaterno: 'Cano',
        apellidoMaterno: 'Casas',
        birthDate: DateTime(1998, 12, 3),
        generoLabel: 'Femenino',
      );
      expect(prefix, 'CXCA981203M');
    });

    test('calcula prefijo CURP de 10 caracteres cuando aún no se selecciona género', () {
      final prefix = MexicanIdHelper.computeCurpPrefix(
        primerNombre: 'José',
        segundoNombre: 'Luis',
        apellidoPaterno: 'Gómez',
        apellidoMaterno: 'Díaz',
        birthDate: DateTime(2000, 1, 9),
      );
      expect(prefix, 'GODL000109');
    });

    test('calcula prefijo RFC de 10 caracteres alineado con CURP cuando existe', () {
      final rfcFromCurp = MexicanIdHelper.computeRfcPrefix(
        primerNombre: 'Ana',
        apellidoPaterno: 'López',
        apellidoMaterno: 'Ruiz',
        birthDate: DateTime(1992, 8, 21),
        curp: 'LORA920821MDFR01',
      );
      expect(rfcFromCurp, 'LORA920821');

      final rfcFromFields = MexicanIdHelper.computeRfcPrefix(
        primerNombre: 'Ana',
        apellidoPaterno: 'López',
        apellidoMaterno: 'Ruiz',
        birthDate: DateTime(1992, 8, 21),
      );
      expect(rfcFromFields, 'LORA920821');
    });

    test('mergePrefix actualiza prefijo conservando sufijo manual del usuario', () {
      final updated = MexicanIdHelper.mergePrefix(
        currentValue: 'LORA920821MDFRZN01',
        newPrefix: 'LORA920822M',
        previousAutoPrefix: 'LORA920821M',
      );
      expect(updated, 'LORA920822MDFRZN01');
    });

    test('validateCurpMatchesBirthDate detecta discrepancia en fecha', () {
      expect(
        MexicanIdHelper.validateCurpMatchesBirthDate(
          'LORA920821MDFRZN01',
          DateTime(1992, 8, 21),
        ),
        isNull,
      );
      expect(
        MexicanIdHelper.validateCurpMatchesBirthDate(
          'LORA920822MDFRZN01',
          DateTime(1992, 8, 21),
        ),
        contains('920821'),
      );
    });

    test('validateRfcMatchesCurp detecta discrepancia entre los primeros 10 chars', () {
      expect(
        MexicanIdHelper.validateRfcMatchesCurp(
          'LORA920821ABC',
          'LORA920821MDFRZN01',
        ),
        isNull,
      );
      expect(
        MexicanIdHelper.validateRfcMatchesCurp(
          'XXXX920821ABC',
          'LORA920821MDFRZN01',
        ),
        isNotNull,
      );
    });
  });
}
