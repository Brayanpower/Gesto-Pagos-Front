import 'package:dio/dio.dart';

sealed class AppException implements Exception {
  const AppException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;

  static AppException fromDioException(DioException error) {
    if (error.error is AppException) {
      return error.error! as AppException;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return RequestTimeoutException(
          'Tiempo de espera agotado al comunicar con el servidor.',
          statusCode: error.response?.statusCode,
        );
      case DioExceptionType.connectionError:
        return const NetworkException(
          'No se pudo establecer conexión con el servidor. Verifica tu internet o intenta en unos segundos.',
        );
      case DioExceptionType.cancel:
        return const NetworkException('Solicitud cancelada.');
      case DioExceptionType.badCertificate:
        return const NetworkException('Certificado TLS inválido en la conexión.');
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        final status = error.response?.statusCode;
        final data = error.response?.data;
        return _fromResponse(status, data, error.response?.headers);
    }
  }

  static AppException _fromResponse(
    int? status,
    dynamic data,
    Headers? headers,
  ) {
    String mensaje = 'Ocurrió un error inesperado en la comunicación.';
    Map<String, String> errores = const {};

    if (data is Map<String, dynamic>) {
      final rawMsg = data['mensaje'] ?? data['message'] ?? data['error'];
      if (rawMsg is String && rawMsg.trim().isNotEmpty) {
        mensaje = rawMsg.trim();
      }
      final rawErrores = data['errores'];
      if (rawErrores is Map) {
        errores = rawErrores.map(
          (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
        );
      }
    } else if (data is String && data.trim().isNotEmpty && !data.trimLeft().startsWith('<')) {
      mensaje = data.trim();
    }

    if (status == 401) {
      return UnauthorizedException(mensaje, statusCode: status);
    }
    if (status == 403) {
      return ForbiddenException(mensaje, statusCode: status);
    }
    if (status == 423) {
      return AccountLockedException(mensaje, statusCode: status);
    }
    if (status == 429) {
      final retryHeader = headers?.value('retry-after');
      final retrySeconds = int.tryParse(retryHeader ?? '');
      return RateLimitException(mensaje, retryAfterSeconds: retrySeconds, statusCode: status);
    }
    if (status == 409 && errores['codigoError'] == 'SESION_ACTIVA_EXISTENTE') {
      return SessionConflictException(
        mensaje,
        ipOrigen: errores['ipOrigen'],
        dispositivo: errores['dispositivo'],
        fechaInicio: errores['fechaInicio'],
        statusCode: status,
      );
    }
    if (status == 504 && errores.containsKey('upc')) {
      return PaymentTimeoutException(
        mensaje,
        upc: errores['upc'] ?? '',
        estatus: errores['estatus'] ?? 'PENDIENTE_CONCILIACION',
        statusCode: status,
      );
    }
    if (status == 400) {
      if (errores.isNotEmpty) {
        return ValidationException(mensaje, fieldErrors: errores, statusCode: status);
      }
      return BusinessException(mensaje, statusCode: status);
    }
    if (status == 404 || status == 409 || status == 422) {
      return BusinessException(mensaje, statusCode: status);
    }
    if (status != null && status >= 500) {
      return ServerException(
        status == 502 || status == 503
            ? '$mensaje (si el servidor estaba en reposo, reintenta en unos segundos)'
            : mensaje,
        statusCode: status,
      );
    }
    return BusinessException(mensaje, statusCode: status);
  }
}

final class NetworkException extends AppException {
  const NetworkException(super.message, {super.statusCode});
}

final class RequestTimeoutException extends AppException {
  const RequestTimeoutException(super.message, {super.statusCode});
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException(super.message, {super.statusCode});
}

final class ForbiddenException extends AppException {
  const ForbiddenException(super.message, {super.statusCode});
}

final class AccountLockedException extends AppException {
  const AccountLockedException(super.message, {super.statusCode});
}

final class RateLimitException extends AppException {
  const RateLimitException(super.message, {this.retryAfterSeconds, super.statusCode});

  final int? retryAfterSeconds;
}

final class ValidationException extends AppException {
  const ValidationException(super.message, {required this.fieldErrors, super.statusCode});

  final Map<String, String> fieldErrors;
}

final class SessionConflictException extends AppException {
  const SessionConflictException(
    super.message, {
    this.ipOrigen,
    this.dispositivo,
    this.fechaInicio,
    super.statusCode,
  });

  final String? ipOrigen;
  final String? dispositivo;
  final String? fechaInicio;
}

final class PaymentTimeoutException extends AppException {
  const PaymentTimeoutException(
    super.message, {
    required this.upc,
    required this.estatus,
    super.statusCode,
  });

  final String upc;
  final String estatus;
}

final class BusinessException extends AppException {
  const BusinessException(super.message, {super.statusCode});
}

final class ServerException extends AppException {
  const ServerException(super.message, {super.statusCode});
}
