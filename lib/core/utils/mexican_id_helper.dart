class MexicanIdHelper {
  MexicanIdHelper._();

  static const Set<String> _particles = {
    'DA',
    'DAS',
    'DE',
    'DEL',
    'DER',
    'DI',
    'DIE',
    'DD',
    'EL',
    'LA',
    'LOS',
    'LAS',
    'LE',
    'LES',
    'MAC',
    'MC',
    'VAN',
    'VON',
    'Y',
  };

  static const Set<String> _inconvenientWords = {
    'BACA',
    'BAKA',
    'BUEI',
    'BUEY',
    'CACA',
    'CACO',
    'CAGA',
    'CAGO',
    'CAKA',
    'CAKO',
    'COGE',
    'COGI',
    'COJA',
    'COJE',
    'COJI',
    'COJO',
    'COLA',
    'CULO',
    'FALO',
    'FETO',
    'GETA',
    'GUEI',
    'GUEY',
    'JETA',
    'JOTO',
    'KACA',
    'KACO',
    'KAGA',
    'KAGO',
    'KAKA',
    'KAKO',
    'KOGE',
    'KOGI',
    'KOJA',
    'KOJE',
    'KOJI',
    'KOJO',
    'KOLA',
    'KULO',
    'LILO',
    'LOCA',
    'LOCO',
    'LOKA',
    'LOKO',
    'MAME',
    'MAMO',
    'MEAR',
    'MEAS',
    'MEON',
    'MIAR',
    'MION',
    'MOCO',
    'MOKO',
    'MULA',
    'MULO',
    'NACA',
    'NACO',
    'PEDA',
    'PEDO',
    'PENE',
    'PIPI',
    'PITO',
    'POPO',
    'PUTA',
    'PUTO',
    'QULO',
    'RATA',
    'ROBA',
    'ROBE',
    'ROBO',
    'RUIN',
    'SENO',
    'TETA',
    'VACA',
    'VAGA',
    'VAGO',
    'VAKA',
    'VUEI',
    'VUEY',
    'WUEI',
    'WUEY',
  };

  static const String _vowels = 'AEIOU';

  /// Calcula el prefijo oficial de la CURP (10 caracteres si aún no hay género,
  /// o 11 caracteres incluyendo `H`/`M` cuando ya se conoce el género).
  /// Devuelve cadena vacía mientras falte algún dato base (nombre, apellidos o fecha).
  static String computeCurpPrefix({
    required String primerNombre,
    String? segundoNombre,
    required String apellidoPaterno,
    required String apellidoMaterno,
    DateTime? birthDate,
    String? generoLabel,
  }) {
    final pName = _pickEffectiveGivenName(primerNombre, segundoNombre);
    final pat = _pickSignificantWord(apellidoPaterno);
    final mat = _pickSignificantWord(apellidoMaterno);

    if (pName.length < 2 || pat.length < 2 || mat.isEmpty || birthDate == null) {
      return '';
    }

    final c1 = _sanitizeCurpLetter(pat[0]);
    final c2 = _firstInternalVowel(pat);
    final c3 = _sanitizeCurpLetter(mat[0]);
    final c4 = _sanitizeCurpLetter(pName[0]);

    var letters = '$c1$c2$c3$c4';
    if (_inconvenientWords.contains(letters)) {
      letters = '${letters[0]}X${letters.substring(2)}';
    }

    final yy = (birthDate.year % 100).toString().padLeft(2, '0');
    final mm = birthDate.month.toString().padLeft(2, '0');
    final dd = birthDate.day.toString().padLeft(2, '0');
    final sex = _sexCode(generoLabel);

    return '$letters$yy$mm$dd$sex';
  }

  /// Calcula el prefijo de 10 caracteres del RFC (`XXXXYYMMDD`).
  /// Si ya hay una CURP con sus primeros 10 caracteres válidos, los reutiliza para
  /// mantener coherencia directa entre ambos campos.
  static String computeRfcPrefix({
    required String primerNombre,
    String? segundoNombre,
    required String apellidoPaterno,
    required String apellidoMaterno,
    DateTime? birthDate,
    String? curp,
  }) {
    final cleanCurp = (curp ?? '').trim().toUpperCase();
    if (RegExp(r'^[A-Z]{4}\d{6}').hasMatch(cleanCurp)) {
      return cleanCurp.substring(0, 10);
    }

    final pName = _pickEffectiveGivenName(primerNombre, segundoNombre);
    final pat = _pickSignificantWord(apellidoPaterno);
    final mat = _pickSignificantWord(apellidoMaterno);

    if (pName.length < 2 || pat.length < 2 || mat.isEmpty || birthDate == null) {
      return '';
    }

    final c1 = _sanitizeRfcLetter(pat[0]);
    final c2 = _firstInternalVowel(pat);
    final c3 = _sanitizeRfcLetter(mat[0]);
    final c4 = _sanitizeRfcLetter(pName[0]);

    var letters = '$c1$c2$c3$c4';
    if (_inconvenientWords.contains(letters)) {
      letters = '${letters[0]}X${letters.substring(2)}';
    }

    final yy = (birthDate.year % 100).toString().padLeft(2, '0');
    final mm = birthDate.month.toString().padLeft(2, '0');
    final dd = birthDate.day.toString().padLeft(2, '0');

    return '$letters$yy$mm$dd';
  }

  /// Actualiza el prefijo autocompletado preservando cualquier sufijo que el
  /// usuario ya haya capturado manualmente.
  static String mergePrefix({
    required String currentValue,
    required String newPrefix,
    required String previousAutoPrefix,
  }) {
    final cleanCurrent = currentValue.trim().toUpperCase();
    if (newPrefix.isEmpty) {
      return cleanCurrent;
    }
    if (cleanCurrent.isEmpty) {
      return newPrefix;
    }
    if (previousAutoPrefix.isNotEmpty &&
        cleanCurrent.startsWith(previousAutoPrefix)) {
      final suffix = cleanCurrent.substring(previousAutoPrefix.length);
      return '$newPrefix$suffix';
    }
    if (cleanCurrent.length <= newPrefix.length) {
      return newPrefix;
    }
    final suffix = cleanCurrent.substring(newPrefix.length);
    return '$newPrefix$suffix';
  }

  /// Verifica si los dígitos `YYMMDD` de una CURP completa coinciden con la fecha elegida.
  static String? validateCurpMatchesBirthDate(String curp, DateTime? birthDate) {
    final clean = curp.trim().toUpperCase();
    if (clean.length < 10 || birthDate == null) return null;
    final expectedDate =
        '${(birthDate.year % 100).toString().padLeft(2, '0')}'
        '${birthDate.month.toString().padLeft(2, '0')}'
        '${birthDate.day.toString().padLeft(2, '0')}';
    if (clean.substring(4, 10) != expectedDate) {
      return 'La fecha en tu CURP ($expectedDate) no coincide con tu fecha de nacimiento.';
    }
    return null;
  }

  /// Verifica que los primeros 10 caracteres del RFC (persona física de 13 chars)
  /// coincidan con los primeros 10 caracteres de la CURP cuando ambos están capturados.
  static String? validateRfcMatchesCurp(String rfc, String curp) {
    final cleanRfc = rfc.trim().toUpperCase();
    final cleanCurp = curp.trim().toUpperCase();
    if (cleanRfc.length == 13 && cleanCurp.length >= 10) {
      if (cleanRfc.substring(0, 10) != cleanCurp.substring(0, 10)) {
        return 'Los primeros 10 caracteres del RFC no coinciden con tu CURP.';
      }
    }
    return null;
  }

  static String _pickEffectiveGivenName(String primerNombre, String? segundoNombre) {
    final first = _pickSignificantWord(primerNombre);
    final second = _pickSignificantWord(segundoNombre ?? '');
    if ((first == 'MARIA' || first == 'MA' || first == 'JOSE' || first == 'J') &&
        second.isNotEmpty) {
      return second;
    }
    return first;
  }

  static String _pickSignificantWord(String raw) {
    final normalized = _normalizeAsciiUpper(raw);
    final words = normalized
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    for (final w in words) {
      if (!_particles.contains(w)) {
        return w;
      }
    }
    return words.first;
  }

  static String _firstInternalVowel(String word) {
    for (var i = 1; i < word.length; i++) {
      final ch = word[i];
      if (_vowels.contains(ch)) {
        return ch;
      }
    }
    return 'X';
  }

  static String _sanitizeCurpLetter(String ch) {
    if (ch == 'Ñ') return 'X';
    return ch;
  }

  static String _sanitizeRfcLetter(String ch) {
    return ch;
  }

  static String _sexCode(String? generoLabel) {
    final g = _normalizeAsciiUpper(generoLabel ?? '');
    if (g.isEmpty) return '';
    if (g.contains('FEM') || g.contains('MUJER')) return 'M';
    if (g.contains('MASC') || g.contains('HOMBRE')) return 'H';
    return '';
  }

  static String _normalizeAsciiUpper(String input) {
    var s = input.trim().toUpperCase();
    const replacements = {
      'Á': 'A',
      'É': 'E',
      'Í': 'I',
      'Ó': 'O',
      'Ú': 'U',
      'Ü': 'U',
    };
    replacements.forEach((k, v) {
      s = s.replaceAll(k, v);
    });
    return s;
  }
}
