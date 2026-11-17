import 'dart:async';

import 'package:dio/dio.dart';

import '../config/api_endpoints.dart';
import '../errors/app_exception.dart';
import '../storage/secure_token_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._storage,
    required this._refreshDio,
    required this._onSessionExpired,
  });

  final SecureTokenStorage _storage;
  final Dio _refreshDio;
  final void Function(String reason) _onSessionExpired;

  Completer<String?>? _refreshCompleter;

  static const String _retriedKey = '_auth_retried';

  bool _isPublicAuthEndpoint(String path) {
    return path == ApiEndpoints.login ||
        path == ApiEndpoints.verificarTotp ||
        path == ApiEndpoints.enviarOtpCorreo ||
        path == ApiEndpoints.recuperarTotp ||
        path == ApiEndpoints.solicitarRecuperacionCorreo ||
        path == ApiEndpoints.confirmarRecuperacionCorreo ||
        path == ApiEndpoints.refresh;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublicAuthEndpoint(options.path)) {
      final accessToken = await _storage.getAccessToken();
      if (accessToken != null && accessToken.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $accessToken';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final status = err.response?.statusCode;
    final options = err.requestOptions;

    final alreadyRetried = options.extra[_retriedKey] == true;
    final shouldTryRefresh = status == 401 &&
        !alreadyRetried &&
        !_isPublicAuthEndpoint(options.path) &&
        options.path != ApiEndpoints.logout;

    if (!shouldTryRefresh) {
      handler.next(err);
      return;
    }

    final newToken = await _refreshAccessToken();
    if (newToken == null || newToken.isEmpty) {
      final expiredErr = DioException(
        requestOptions: options,
        response: err.response,
        type: DioExceptionType.badResponse,
        error: const UnauthorizedException(
          'Tu sesión expiró o fue cerrada al iniciar sesión en otro dispositivo.',
          statusCode: 401,
        ),
      );
      handler.next(expiredErr);
      return;
    }

    options.extra[_retriedKey] = true;
    options.headers['Authorization'] = 'Bearer $newToken';

    try {
      final retryResponse = await _refreshDio.fetch<dynamic>(options);
      handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _handleInvalidSession();
        completer.complete(null);
        return null;
      }

      final response = await _refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: <String, dynamic>{'refreshToken': refreshToken},
      );

      final data = response.data;
      final newAccess = data?['token']?.toString();
      final newRefresh = data?['refreshToken']?.toString();
      final correo = data?['correo']?.toString() ?? (await _storage.getEmail()) ?? '';
      final rol = data?['rol']?.toString() ?? (await _storage.getRole()) ?? 'ROLE_CLIENTE';
      final nombre = data?['nombreCompleto']?.toString() ?? (await _storage.getName()) ?? correo;
      final rawClienteId = data?['clienteId'];
      final clienteId = rawClienteId is num
          ? rawClienteId.toInt()
          : await _storage.getClienteId();

      if (newAccess == null || newAccess.isEmpty || newRefresh == null || newRefresh.isEmpty) {
        await _handleInvalidSession();
        completer.complete(null);
        return null;
      }

      await _storage.saveSession(
        accessToken: newAccess,
        refreshToken: newRefresh,
        correo: correo,
        rol: rol,
        nombreCompleto: nombre,
        clienteId: clienteId,
      );

      completer.complete(newAccess);
      return newAccess;
    } catch (_) {
      await _handleInvalidSession();
      if (!completer.isCompleted) {
        completer.complete(null);
      }
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _handleInvalidSession() async {
    await _storage.clearAll();
    _onSessionExpired(
      'Tu sesión fue cerrada o expiró (es posible que hayas iniciado sesión en otra plataforma).',
    );
  }
}
