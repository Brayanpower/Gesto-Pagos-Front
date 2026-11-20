class CatalogOption {
  const CatalogOption({
    required this.id,
    required this.label,
  });

  final int id;
  final String label;
}

class CuentaAhorro {
  const CuentaAhorro({
    required this.id,
    required this.numeroCuenta,
    this.clienteId,
    this.clienteNombre,
    required this.tipoCuenta,
    required this.saldo,
    required this.estatus,
    this.revisadoPor,
    this.observacionRevision,
    this.fechaRevision,
    this.fechaCreacion,
  });

  final int id;
  final String numeroCuenta;
  final int? clienteId;
  final String? clienteNombre;
  final String tipoCuenta;
  final double saldo;
  final String estatus;
  final String? revisadoPor;
  final String? observacionRevision;
  final DateTime? fechaRevision;
  final DateTime? fechaCreacion;

  bool get isActiva => estatus.toUpperCase() == 'ACTIVA';
}

class DomicilioInfo {
  const DomicilioInfo({
    required this.calle,
    required this.noExterior,
    this.noInterior,
    this.coloniaNombre,
    this.municipioNombre,
    this.estadoNombre,
    required this.cp,
    this.paisNombre,
  });

  final String calle;
  final String noExterior;
  final String? noInterior;
  final String? coloniaNombre;
  final String? municipioNombre;
  final String? estadoNombre;
  final String cp;
  final String? paisNombre;
}

class ClienteProfile {
  const ClienteProfile({
    required this.id,
    required this.nombre,
    this.segundoNombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    required this.curp,
    required this.rfc,
    required this.correo,
    required this.telefonoMovil,
    this.ocupacion,
    this.empresa,
    this.ingresoMensual,
    required this.activo,
    this.domicilio,
    this.cuenta,
  });

  final int id;
  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String curp;
  final String rfc;
  final String correo;
  final String telefonoMovil;
  final String? ocupacion;
  final String? empresa;
  final double? ingresoMensual;
  final bool activo;
  final DomicilioInfo? domicilio;
  final CuentaAhorro? cuenta;

  String get nombreCompleto {
    final parts = [
      nombre,
      if (segundoNombre != null && segundoNombre!.trim().isNotEmpty) segundoNombre!,
      apellidoPaterno,
      apellidoMaterno,
    ];
    return parts.where((p) => p.trim().isNotEmpty).join(' ');
  }
}

class PostalCodeInfo {
  const PostalCodeInfo({
    required this.cp,
    required this.pais,
    required this.estado,
    required this.municipio,
    this.ciudad,
    required this.colonias,
  });

  final String cp;
  final String pais;
  final String estado;
  final String municipio;
  final String? ciudad;
  final List<String> colonias;
}

class OnboardingDomicilioInput {
  const OnboardingDomicilioInput({
    required this.calle,
    required this.noExterior,
    this.noInterior,
    this.coloniaId,
    this.municipioId,
    this.estadoId,
    this.paisId,
    this.coloniaNombre,
    this.municipioNombre,
    this.estadoNombre,
    this.paisNombre,
    required this.cp,
  });

  final String calle;
  final String noExterior;
  final String? noInterior;
  final int? coloniaId;
  final int? municipioId;
  final int? estadoId;
  final int? paisId;
  final String? coloniaNombre;
  final String? municipioNombre;
  final String? estadoNombre;
  final String? paisNombre;
  final String cp;
}

class OnboardingInput {
  const OnboardingInput({
    required this.nombre,
    this.segundoNombre,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    required this.fechaNacimientoIso,
    required this.curp,
    required this.rfc,
    required this.generoId,
    required this.nacionalidadId,
    required this.estadoCivilId,
    required this.correo,
    required this.telefonoMovil,
    this.telefonoAlternativo,
    required this.ocupacion,
    required this.empresa,
    required this.ingresoMensual,
    required this.domicilio,
    this.saldoInicial,
    required this.password,
  });

  final String nombre;
  final String? segundoNombre;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String fechaNacimientoIso;
  final String curp;
  final String rfc;
  final int generoId;
  final int nacionalidadId;
  final int estadoCivilId;
  final String correo;
  final String telefonoMovil;
  final String? telefonoAlternativo;
  final String ocupacion;
  final String empresa;
  final double ingresoMensual;
  final OnboardingDomicilioInput domicilio;
  final double? saldoInicial;
  final String password;
}
