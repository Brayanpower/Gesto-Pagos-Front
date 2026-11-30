import 'package:bancacore_app/core/errors/app_exception.dart';
import 'package:bancacore_app/data/models/auth_models.dart';
import 'package:bancacore_app/data/models/banking_models.dart';
import 'package:bancacore_app/data/models/catalog_models.dart';
import 'package:bancacore_app/data/models/payment_models.dart';
import 'package:bancacore_app/domain/entities/account_profile.dart';
import 'package:bancacore_app/domain/entities/catalog_product.dart';
import 'package:bancacore_app/domain/entities/transaction_record.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Backend DTO Mapping & Error Parsing', () {
    test('AuthModels parsea desafio TOTP con codigos de respaldo y otpCorreoDisponible', () {
      final outcome = AuthModels.outcomeFromJson({
        'requiereTotp': true,
        'totpConfiguracionRequerida': true,
        'challengeToken': 'chal-123',
        'totpSecret': 'SECRETBASE32',
        'otpauthUri': 'otpauth://totp/SistemaBancario:test',
        'otpCorreoDisponible': true,
        'otpCorreoEnviado': false,
      });

      expect(outcome.requiereTotp, isTrue);
      expect(outcome.totpConfiguracionRequerida, isTrue);
      expect(outcome.challengeToken, 'chal-123');
      expect(outcome.totpSecret, 'SECRETBASE32');
      expect(outcome.otpCorreoDisponible, isTrue);
    });

    test('CatalogModels parsea PageResponse y calcula precio fijo o libre', () {
      final page = CatalogModels.productPageFromJson({
        'contenido': [
          {
            'id': '1',
            'servicio': 'Telcel',
            'nombreProducto': 'Recarga 100',
            'idServicio': '2284',
            'idProducto': '14302',
            'idCatTipoServicio': 'TAE',
            'tipoFront': '1',
            'precio': '100.00',
            'showAyuda': '0',
          },
          {
            'id': '2',
            'servicio': 'CFE',
            'nombreProducto': 'Pago CFE',
            'idServicio': '500',
            'idProducto': '600',
            'idCatTipoServicio': 'Servicios',
            'tipoFront': '2',
            'precio': '0',
            'showAyuda': '1',
          },
        ],
        'paginaActual': 0,
        'tamanoPagina': 18,
        'totalElementos': 2,
        'totalPaginas': 1,
        'primera': true,
        'ultima': true,
      });

      expect(page.contenido.length, 2);
      expect(page.contenido[0].tienePrecioFijo, isTrue);
      expect(page.contenido[0].requiereReferencia, isFalse);
      expect(page.contenido[1].tienePrecioFijo, isFalse);
      expect(page.contenido[1].requiereReferencia, isTrue);
      expect(page.contenido[1].tieneAyudaImagen, isTrue);
    });

    test('AppException parsea HTTP 409 SESION_ACTIVA_EXISTENTE y HTTP 504 timeout UPC', () {
      final conflictDio = DioException(
        requestOptions: RequestOptions(path: '/auth/login'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/auth/login'),
          statusCode: 409,
          data: {
            'codigo': 409,
            'mensaje': 'Ya existe sesion activa.',
            'errores': {
              'codigoError': 'SESION_ACTIVA_EXISTENTE',
              'ipOrigen': '198.51.100.5',
              'dispositivo': 'FlutterMobile/1.0',
            },
          },
        ),
      );
      final parsedConflict = AppException.fromDioException(conflictDio);
      expect(parsedConflict, isA<SessionConflictException>());
      expect((parsedConflict as SessionConflictException).dispositivo, 'FlutterMobile/1.0');

      final timeoutDio = DioException(
        requestOptions: RequestOptions(path: '/servicios/pagos'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/servicios/pagos'),
          statusCode: 504,
          data: {
            'codigo': 504,
            'mensaje': 'Tiempo agotado.',
            'errores': {'upc': '1002003004', 'estatus': 'PENDIENTE_CONCILIACION'},
          },
        ),
      );
      final parsedTimeout = AppException.fromDioException(timeoutDio);
      expect(parsedTimeout, isA<PaymentTimeoutException>());
      expect((parsedTimeout as PaymentTimeoutException).upc, '1002003004');
    });

    test('PaymentModels serializa request sin campos nulos y parsea respuesta', () {
      final json = PaymentModels.requestToJson(
        const ServicePaymentInput(
          idServicio: 2284,
          idProducto: 14302,
          montoPago: 100.0,
          telefono: '5512345678',
          claveIdempotencia: 'uuid-idem-1234',
        ),
      );
      expect(json['idServicio'], 2284);
      expect(json['montoPago'], 100.0);
      expect(json['claveIdempotencia'], 'uuid-idem-1234');
      expect(json.containsKey('referencia'), isFalse);

      final parsed = PaymentModels.paymentResultFromJson({
        'upc': '1002003004',
        'idServicio': 2284,
        'idProducto': 14302,
        'monto': 100.0,
        'estatus': 'EXITOSA',
        'numAutorizacion': 'AUT-777',
      });
      expect(parsed.upc, '1002003004');
      expect(parsed.estatus, 'EXITOSA');
      expect(parsed.numAutorizacion, 'AUT-777');
    });

    test('CatalogCategory.displayLabel traduce IDs numericos a etiquetas legibles', () {
      expect(
        const CatalogCategory(
          idCatTipoServicio: '19',
          totalProductos: 46,
          servicios: ['Bait Internet en Casa'],
        ).displayLabel,
        'Internet hogar',
      );
      expect(
        const CatalogCategory(
          idCatTipoServicio: '2',
          totalProductos: 74,
          servicios: ['Telcel'],
        ).displayLabel,
        'Telcel',
      );
      expect(
        const CatalogCategory(
          idCatTipoServicio: '5',
          totalProductos: 49,
          servicios: ['CFE'],
        ).displayLabel,
        'Servicios y hogar',
      );
      expect(
        const CatalogCategory(
          idCatTipoServicio: '15',
          totalProductos: 50,
          servicios: ['AGUAKAN (Cancun)'],
        ).displayLabel,
        'Agua',
      );
      expect(
        const CatalogCategory(
          idCatTipoServicio: '999',
          totalProductos: 3,
          servicios: ['NuevoServicio'],
        ).displayLabel,
        'NuevoServicio',
      );
      expect(
        const CatalogCategory(
          idCatTipoServicio: '999',
          totalProductos: 0,
          servicios: [],
        ).displayLabel,
        'Otros servicios',
      );
    });

    test('BankingModels parsea respuesta COPOMEX y serializa domicilio por nombre', () {
      final cpInfo = BankingModels.postalCodeFromJson({
        'cp': '06700',
        'pais': 'México',
        'estado': 'Ciudad de México',
        'municipio': 'Cuauhtémoc',
        'ciudad': 'Ciudad de México',
        'colonias': ['Roma Norte', 'Roma Sur'],
      });

      expect(cpInfo.cp, '06700');
      expect(cpInfo.estado, 'Ciudad de México');
      expect(cpInfo.municipio, 'Cuauhtémoc');
      expect(cpInfo.colonias, ['Roma Norte', 'Roma Sur']);

      final json = BankingModels.onboardingToJson(
        const OnboardingInput(
          nombre: 'Ana',
          apellidoPaterno: 'Lopez',
          apellidoMaterno: 'Perez',
          fechaNacimientoIso: '1995-04-10',
          curp: 'LOPA950410MDFRRR01',
          rfc: 'LOPA950410AB1',
          generoId: 1,
          nacionalidadId: 1,
          estadoCivilId: 1,
          correo: 'ana@banco.com',
          telefonoMovil: '5512345678',
          ocupacion: 'Contadora',
          empresa: 'Despacho MX',
          ingresoMensual: 18000,
          domicilio: OnboardingDomicilioInput(
            calle: 'Orizaba',
            noExterior: '100',
            coloniaNombre: 'Roma Norte',
            municipioNombre: 'Cuauhtémoc',
            estadoNombre: 'Ciudad de México',
            paisNombre: 'México',
            cp: '06700',
          ),
          password: 'Password123@',
        ),
      );

      final dom = json['domicilio'] as Map<String, dynamic>;
      expect(dom['cp'], '06700');
      expect(dom['coloniaNombre'], 'Roma Norte');
      expect(dom['municipioNombre'], 'Cuauhtémoc');
      expect(dom['estadoNombre'], 'Ciudad de México');
      expect(dom['paisNombre'], 'México');
      expect(dom.containsKey('coloniaId'), isFalse);
      expect(dom.containsKey('estadoId'), isFalse);
    });
  });
}
