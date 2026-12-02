import '../../core/utils/formatters.dart';
import '../../domain/entities/account_profile.dart';

class BankingModels {
  BankingModels._();

  static CatalogOption optionFromJson(
    Map<String, dynamic> json,
    List<String> labelKeys,
  ) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    String label = '';
    for (final key in labelKeys) {
      final val = json[key]?.toString().trim();
      if (val != null && val.isNotEmpty) {
        label = val;
        break;
      }
    }
    return CatalogOption(id: id, label: label);
  }

  static SalaryRangeOption salaryRangeFromJson(Map<String, dynamic> json) {
    return SalaryRangeOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      etiqueta: json['etiqueta']?.toString().trim() ?? '',
      minimo: _toDouble(json['minimo']) ?? 2000.0,
      maximo: _toDouble(json['maximo']),
      valorReferencia: _toDouble(json['valorReferencia']) ?? 2000.0,
    );
  }

  static CuentaAhorro cuentaFromJson(Map<String, dynamic> json) {
    return CuentaAhorro(
      id: (json['id'] as num?)?.toInt() ?? 0,
      numeroCuenta: json['numeroCuenta']?.toString() ?? '',
      clienteId: (json['clienteId'] as num?)?.toInt(),
      clienteNombre: json['clienteNombre']?.toString(),
      tipoCuenta: json['tipoCuenta']?.toString() ?? 'AHORRO',
      saldo: _toDouble(json['saldo']) ?? 0.0,
      estatus: json['estatus']?.toString() ?? 'PENDIENTE_REVISION',
      revisadoPor: json['revisadoPor']?.toString(),
      observacionRevision: json['observacionRevision']?.toString(),
      fechaRevision: AppFormatters.tryParseBackendDateTime(json['fechaRevision']),
      fechaCreacion: AppFormatters.tryParseBackendDateTime(json['fechaCreacion']),
    );
  }

  static DomicilioInfo domicilioFromJson(Map<String, dynamic> json) {
    return DomicilioInfo(
      calle: json['calle']?.toString() ?? '',
      noExterior: json['noExterior']?.toString() ?? '',
      noInterior: json['noInterior']?.toString(),
      coloniaNombre: json['coloniaNombre']?.toString(),
      municipioNombre: json['municipioNombre']?.toString(),
      estadoNombre: json['estadoNombre']?.toString(),
      cp: json['cp']?.toString() ?? '',
      paisNombre: json['paisNombre']?.toString(),
    );
  }

  static ClienteProfile clienteFromJson(Map<String, dynamic> json) {
    final rawDom = json['domicilio'];
    final rawCuenta = json['cuenta'];
    return ClienteProfile(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nombre: json['nombre']?.toString() ?? '',
      segundoNombre: json['segundoNombre']?.toString(),
      apellidoPaterno: json['apellidoPaterno']?.toString() ?? '',
      apellidoMaterno: json['apellidoMaterno']?.toString() ?? '',
      curp: json['curp']?.toString() ?? '',
      rfc: json['rfc']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      telefonoMovil: json['telefonoMovil']?.toString() ?? '',
      ocupacion: json['ocupacion']?.toString(),
      empresa: json['empresa']?.toString(),
      ingresoMensual: _toDouble(json['ingresoMensual']),
      activo: json['activo'] != false,
      domicilio: rawDom is Map<String, dynamic> ? domicilioFromJson(rawDom) : null,
      cuenta: rawCuenta is Map<String, dynamic> ? cuentaFromJson(rawCuenta) : null,
    );
  }

  static PostalCodeInfo postalCodeFromJson(Map<String, dynamic> json) {
    final rawColonias = json['colonias'] as List<dynamic>? ?? const [];
    return PostalCodeInfo(
      cp: json['cp']?.toString() ?? '',
      pais: json['pais']?.toString() ?? 'México',
      estado: json['estado']?.toString() ?? '',
      municipio: json['municipio']?.toString() ?? '',
      ciudad: json['ciudad']?.toString(),
      colonias: rawColonias
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
    );
  }

  static Map<String, dynamic> onboardingToJson(OnboardingInput input) {
    final dom = input.domicilio;
    final domicilioMap = <String, dynamic>{
      'calle': dom.calle.trim(),
      'noExterior': dom.noExterior.trim(),
      if (dom.noInterior != null && dom.noInterior!.trim().isNotEmpty)
        'noInterior': dom.noInterior!.trim(),
      if (dom.coloniaId != null) 'coloniaId': dom.coloniaId,
      if (dom.municipioId != null) 'municipioId': dom.municipioId,
      if (dom.estadoId != null) 'estadoId': dom.estadoId,
      if (dom.paisId != null) 'paisId': dom.paisId,
      if (dom.coloniaNombre != null && dom.coloniaNombre!.trim().isNotEmpty)
        'coloniaNombre': dom.coloniaNombre!.trim(),
      if (dom.municipioNombre != null && dom.municipioNombre!.trim().isNotEmpty)
        'municipioNombre': dom.municipioNombre!.trim(),
      if (dom.estadoNombre != null && dom.estadoNombre!.trim().isNotEmpty)
        'estadoNombre': dom.estadoNombre!.trim(),
      if (dom.paisNombre != null && dom.paisNombre!.trim().isNotEmpty)
        'paisNombre': dom.paisNombre!.trim(),
      'cp': dom.cp.trim(),
    };

    return <String, dynamic>{
      'nombre': input.nombre.trim(),
      if (input.segundoNombre != null && input.segundoNombre!.trim().isNotEmpty)
        'segundoNombre': input.segundoNombre!.trim(),
      'apellidoPaterno': input.apellidoPaterno.trim(),
      'apellidoMaterno': input.apellidoMaterno.trim(),
      'fechaNacimiento': input.fechaNacimientoIso,
      'curp': input.curp.trim().toUpperCase(),
      'rfc': input.rfc.trim().toUpperCase(),
      'generoId': input.generoId,
      'nacionalidadId': input.nacionalidadId,
      'estadoCivilId': input.estadoCivilId,
      'correo': input.correo.trim().toLowerCase(),
      'telefonoMovil': input.telefonoMovil.trim(),
      if (input.telefonoAlternativo != null && input.telefonoAlternativo!.trim().isNotEmpty)
        'telefonoAlternativo': input.telefonoAlternativo!.trim(),
      'ocupacion': input.ocupacion.trim(),
      'empresa': input.empresa.trim(),
      'ingresoMensual': input.ingresoMensual,
      'domicilio': domicilioMap,
      if (input.saldoInicial != null) 'saldoInicial': input.saldoInicial,
      'password': input.password,
    };
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
