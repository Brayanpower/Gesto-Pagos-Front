class AppValidators {
  AppValidators._();

  static final RegExp _emailRegex =
      RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
  static final RegExp _passwordRegex = RegExp(
    r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&._-])[A-Za-z\d@$!%*?&._-]{8,}$',
  );
  static final RegExp _curpRegex = RegExp(
    r'^[A-Z]{4}\d{6}[HM][A-Z]{5}[\dA-Z]\d$',
    caseSensitive: false,
  );
  static final RegExp _rfcRegex = RegExp(
    r'^[A-Z&Ñ]{3,4}\d{6}[A-V1-9][A-Z0-9]{2}$',
    caseSensitive: false,
  );
  static final RegExp _nameRegex = RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$');
  static final RegExp _digits10Regex = RegExp(r'^\d{10}$');
  static final RegExp _cpRegex = RegExp(r'^\d{5}$');
  static final RegExp _otp6Regex = RegExp(r'^\d{6}$');
  static final RegExp _recoveryCodeRegex =
      RegExp(r'^[A-Za-z0-9]{4}-?[A-Za-z0-9]{4}$');
  static final RegExp _referenceRegex = RegExp(r'^[a-zA-Z0-9\-]{4,100}$');
  static final RegExp _decimal2Regex = RegExp(r'^\d+(\.\d{1,2})?$');

  static String? requiredText(String? value, String label, {int min = 1, int max = 120}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return '$label es obligatorio.';
    }
    if (v.length < min) {
      return '$label debe tener al menos $min caracteres.';
    }
    if (v.length > max) {
      return '$label no debe exceder $max caracteres.';
    }
    return null;
  }

  static String? personName(String? value, String label, {bool optional = false}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return optional ? null : '$label es obligatorio.';
    }
    if (!optional && v.length < 2) {
      return '$label debe tener al menos 2 caracteres.';
    }
    if (v.length > 50) {
      return '$label no debe exceder 50 caracteres.';
    }
    if (!_nameRegex.hasMatch(v)) {
      return '$label solo debe contener letras y espacios.';
    }
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'El correo electrónico es obligatorio.';
    }
    if (v.length > 100 || !_emailRegex.hasMatch(v)) {
      return 'Ingresa un correo electrónico válido.';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es obligatoria.';
    }
    if (value.length > 128) {
      return 'La contraseña no debe exceder 128 caracteres.';
    }
    return null;
  }

  static String? strongPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) {
      return 'La contraseña es obligatoria.';
    }
    if (!_passwordRegex.hasMatch(v)) {
      return 'Mínimo 8 caracteres con mayúscula, minúscula, número y símbolo (@\$!%*?&._-).';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final v = value ?? '';
    if (v.isEmpty) {
      return 'Confirma tu contraseña.';
    }
    if (v != original) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  static String? curp(String? value) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) {
      return 'La CURP es obligatoria.';
    }
    if (!_curpRegex.hasMatch(v)) {
      return 'El formato de CURP no es válido (18 caracteres).';
    }
    return null;
  }

  static String? rfc(String? value) {
    final v = value?.trim().toUpperCase() ?? '';
    if (v.isEmpty) {
      return 'El RFC es obligatorio.';
    }
    if (!_rfcRegex.hasMatch(v)) {
      return 'El formato de RFC no es válido (12 o 13 caracteres).';
    }
    return null;
  }

  static String? phone10(String? value, {bool optional = false}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return optional ? null : 'El teléfono de 10 dígitos es obligatorio.';
    }
    if (!_digits10Regex.hasMatch(v)) {
      return 'Debe contener exactamente 10 dígitos numéricos.';
    }
    return null;
  }

  static String? postalCode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'El código postal es obligatorio.';
    }
    if (!_cpRegex.hasMatch(v)) {
      return 'El código postal debe tener exactamente 5 dígitos.';
    }
    return null;
  }

  static String? otp6(String? value, {bool optional = false}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return optional ? null : 'Ingresa el código de 6 dígitos.';
    }
    if (!_otp6Regex.hasMatch(v)) {
      return 'El código debe contener exactamente 6 dígitos.';
    }
    return null;
  }

  static String? recoveryCode(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'El código de recuperación es obligatorio.';
    }
    if (!_recoveryCodeRegex.hasMatch(v)) {
      return 'Formato esperado: XXXX-XXXX.';
    }
    return null;
  }

  static String? reference(String? value, {bool required = true}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return required ? 'La referencia de pago es obligatoria.' : null;
    }
    if (!_referenceRegex.hasMatch(v)) {
      return 'Usa entre 4 y 100 caracteres (solo letras, números y guiones).';
    }
    return null;
  }

  static String? amount(
    String? value, {
    double min = 1.0,
    double max = 50000.0,
    bool allowZero = false,
  }) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'El monto es obligatorio.';
    }
    if (!_decimal2Regex.hasMatch(v)) {
      return 'Ingresa un monto válido (máximo 2 decimales).';
    }
    final parsed = double.tryParse(v);
    if (parsed == null) {
      return 'Monto inválido.';
    }
    if (allowZero && parsed == 0) {
      return null;
    }
    if (parsed < min || parsed > max) {
      return 'El monto debe estar entre \$${min.toStringAsFixed(2)} y \$${max.toStringAsFixed(2)}.';
    }
    return null;
  }

  static String? adultBirthDate(DateTime? birthDate) {
    if (birthDate == null) {
      return 'La fecha de nacimiento es obligatoria.';
    }
    final now = DateTime.now();
    if (!birthDate.isBefore(DateTime(now.year, now.month, now.day))) {
      return 'La fecha de nacimiento debe ser en el pasado.';
    }
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    if (age < 18) {
      return 'Debes ser mayor de edad (mínimo 18 años).';
    }
    return null;
  }
}
