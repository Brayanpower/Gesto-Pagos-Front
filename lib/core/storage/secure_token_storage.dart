import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Almacén seguro de tokens y metadatos de sesión (NUNCA almacena contraseñas).
class SecureTokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              wOptions: WindowsOptions(),
            );

  final FlutterSecureStorage _storage;
  final Map<String, String> _memoryFallback = <String, String>{};

  static const String _keyAccessToken = 'hassani_access_token';
  static const String _keyRefreshToken = 'hassani_refresh_token';
  static const String _keyEmail = 'hassani_user_email';
  static const String _keyRole = 'hassani_user_role';
  static const String _keyName = 'hassani_user_name';
  static const String _keyClienteId = 'hassani_cliente_id';

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required String correo,
    required String rol,
    required String nombreCompleto,
    int? clienteId,
  }) async {
    await _write(_keyAccessToken, accessToken);
    await _write(_keyRefreshToken, refreshToken);
    await _write(_keyEmail, correo);
    await _write(_keyRole, rol);
    await _write(_keyName, nombreCompleto);
    if (clienteId != null) {
      await _write(_keyClienteId, clienteId.toString());
    } else {
      await _delete(_keyClienteId);
    }
  }

  Future<String?> getAccessToken() => _read(_keyAccessToken);
  Future<String?> getRefreshToken() => _read(_keyRefreshToken);
  Future<String?> getEmail() => _read(_keyEmail);
  Future<String?> getRole() => _read(_keyRole);
  Future<String?> getName() => _read(_keyName);

  Future<int?> getClienteId() async {
    final raw = await _read(_keyClienteId);
    return raw == null ? null : int.tryParse(raw);
  }

  Future<void> clearAll() async {
    _memoryFallback.clear();
    for (final key in const [
      _keyAccessToken,
      _keyRefreshToken,
      _keyEmail,
      _keyRole,
      _keyName,
      _keyClienteId,
    ]) {
      await _delete(key);
    }
  }

  Future<void> _write(String key, String value) async {
    _memoryFallback[key] = value;
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Mantiene respaldo en memoria si el entorno web restringe almacenamiento.
    }
  }

  Future<String?> _read(String key) async {
    try {
      final value = await _storage.read(key: key);
      if (value != null) {
        _memoryFallback[key] = value;
        return value;
      }
    } catch (_) {
      // Fallback a memoria si FlutterSecureStorage falla en contexto restringido.
    }
    return _memoryFallback[key];
  }

  Future<void> _delete(String key) async {
    _memoryFallback.remove(key);
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Ignorado de forma segura.
    }
  }
}
