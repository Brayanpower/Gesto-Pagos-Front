import '../../core/config/api_endpoints.dart';
import '../../domain/entities/account_profile.dart';
import '../../domain/repositories/banking_repository.dart';
import '../datasources/banking_remote_datasource.dart';
import '../models/banking_models.dart';

class BankingRepositoryImpl implements BankingRepository {
  BankingRepositoryImpl(this._remote);

  final BankingRemoteDataSource _remote;

  @override
  Future<List<CatalogOption>> getGeneros() async {
    final rows = await _remote.fetchCatalogList(ApiEndpoints.catalogoGenero);
    return rows.map((e) => BankingModels.optionFromJson(e, const ['tipo', 'nombre'])).toList();
  }

  @override
  Future<List<CatalogOption>> getNacionalidades() async {
    final rows = await _remote.fetchCatalogList(ApiEndpoints.catalogoNacionalidad);
    return rows.map((e) => BankingModels.optionFromJson(e, const ['nombre'])).toList();
  }

  @override
  Future<List<CatalogOption>> getEstadosCiviles() async {
    final rows = await _remote.fetchCatalogList(ApiEndpoints.catalogoEstadoCivil);
    return rows.map((e) => BankingModels.optionFromJson(e, const ['nombre'])).toList();
  }

  @override
  Future<List<CatalogOption>> getPaises() async {
    final rows = await _remote.fetchCatalogList(ApiEndpoints.catalogoPais);
    return rows.map((e) => BankingModels.optionFromJson(e, const ['nombre'])).toList();
  }

  @override
  Future<List<CatalogOption>> getEstadosPorPais(int paisId) async {
    final rows = await _remote.fetchCatalogList(ApiEndpoints.estadosPorPais(paisId));
    return rows.map((e) => BankingModels.optionFromJson(e, const ['estado', 'nombre'])).toList();
  }

  @override
  Future<List<CatalogOption>> getMunicipiosPorEstado(int estadoId) async {
    final rows = await _remote.fetchCatalogList(ApiEndpoints.municipiosPorEstado(estadoId));
    return rows.map((e) => BankingModels.optionFromJson(e, const ['municipio', 'nombre'])).toList();
  }

  @override
  Future<List<CatalogOption>> getColoniasPorMunicipio(int municipioId) async {
    final rows = await _remote.fetchCatalogList(ApiEndpoints.coloniasPorMunicipio(municipioId));
    return rows.map((e) => BankingModels.optionFromJson(e, const ['colonia', 'nombre'])).toList();
  }

  @override
  Future<List<SalaryRangeOption>> getRangosSueldo() async {
    try {
      final rows = await _remote.fetchCatalogList(ApiEndpoints.catalogoRangosSueldo);
      final parsed = rows
          .map(BankingModels.salaryRangeFromJson)
          .where((r) => r.etiqueta.isNotEmpty)
          .toList();
      return parsed.isNotEmpty ? parsed : SalaryRangeOption.defaults;
    } catch (_) {
      return SalaryRangeOption.defaults;
    }
  }

  @override
  Future<List<String>> getOcupaciones() async {
    try {
      final rows = await _remote.fetchCatalogList(ApiEndpoints.catalogoOcupaciones);
      final parsed = rows
          .map((e) => e['nombre']?.toString().trim() ?? '')
          .where((s) => s.isNotEmpty)
          .toList();
      return parsed.isNotEmpty ? parsed : OccupationCatalog.defaults;
    } catch (_) {
      return OccupationCatalog.defaults;
    }
  }

  @override
  Future<PostalCodeInfo> consultarCodigoPostal(String cp) async {
    final json = await _remote.consultarCodigoPostal(cp);
    return BankingModels.postalCodeFromJson(json);
  }

  @override
  Future<ClienteProfile> registrarCliente(OnboardingInput input) async {
    final json = await _remote.registrarCliente(BankingModels.onboardingToJson(input));
    return BankingModels.clienteFromJson(json);
  }

  @override
  Future<ClienteProfile> obtenerMiPerfil() async {
    final json = await _remote.obtenerMiPerfil();
    return BankingModels.clienteFromJson(json);
  }

  @override
  Future<CuentaAhorro> obtenerMiCuenta() async {
    final json = await _remote.obtenerMiCuenta();
    return BankingModels.cuentaFromJson(json);
  }

  @override
  Future<ClienteProfile> actualizarCliente(
    int clienteId,
    Map<String, dynamic> body,
  ) async {
    final json = await _remote.actualizarCliente(clienteId, body);
    return BankingModels.clienteFromJson(json);
  }

  @override
  Future<String> cambiarMiPassword({
    required String passwordActual,
    required String nuevaPassword,
  }) {
    return _remote.cambiarMiPassword(
      passwordActual: passwordActual,
      nuevaPassword: nuevaPassword,
    );
  }

  @override
  Future<List<CuentaAhorro>> obtenerCuentasPendientes() async {
    final rows = await _remote.obtenerCuentasPendientes();
    return rows.map(BankingModels.cuentaFromJson).toList();
  }

  @override
  Future<List<CuentaAhorro>> obtenerTodasLasCuentas() async {
    final rows = await _remote.obtenerTodasLasCuentas();
    return rows.map(BankingModels.cuentaFromJson).toList();
  }

  @override
  Future<List<ClienteProfile>> obtenerTodosLosClientes() async {
    final rows = await _remote.obtenerTodosLosClientes();
    return rows.map(BankingModels.clienteFromJson).toList();
  }

  @override
  Future<CuentaAhorro> revisarCuenta({
    required String numeroCuenta,
    required String estatus,
    String? observacion,
    double? saldo,
  }) async {
    final json = await _remote.revisarCuenta(
      numeroCuenta: numeroCuenta,
      estatus: estatus,
      observacion: observacion,
      saldo: saldo,
    );
    return BankingModels.cuentaFromJson(json);
  }

  @override
  Future<String> generarPasswordTemporalCliente(int clienteId) {
    return _remote.generarPasswordTemporalCliente(clienteId);
  }

  @override
  Future<String> resetearTotpCliente(int clienteId) {
    return _remote.resetearTotpCliente(clienteId);
  }
}
