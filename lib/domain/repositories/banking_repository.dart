import '../entities/account_profile.dart';

abstract class BankingRepository {
  Future<List<CatalogOption>> getGeneros();
  Future<List<CatalogOption>> getNacionalidades();
  Future<List<CatalogOption>> getEstadosCiviles();
  Future<List<CatalogOption>> getPaises();
  Future<List<CatalogOption>> getEstadosPorPais(int paisId);
  Future<List<CatalogOption>> getMunicipiosPorEstado(int estadoId);
  Future<List<CatalogOption>> getColoniasPorMunicipio(int municipioId);
  Future<List<SalaryRangeOption>> getRangosSueldo();
  Future<List<String>> getOcupaciones();
  Future<PostalCodeInfo> consultarCodigoPostal(String cp);

  Future<ClienteProfile> registrarCliente(OnboardingInput input);
  Future<ClienteProfile> obtenerMiPerfil();
  Future<CuentaAhorro> obtenerMiCuenta();
  Future<ClienteProfile> actualizarCliente(int clienteId, Map<String, dynamic> body);
  Future<String> cambiarMiPassword({
    required String passwordActual,
    required String nuevaPassword,
  });

  // Rol ADMIN
  Future<List<CuentaAhorro>> obtenerCuentasPendientes();
  Future<List<CuentaAhorro>> obtenerTodasLasCuentas();
  Future<List<ClienteProfile>> obtenerTodosLosClientes();
  Future<CuentaAhorro> revisarCuenta({
    required String numeroCuenta,
    required String estatus,
    String? observacion,
    double? saldo,
  });
  Future<String> generarPasswordTemporalCliente(int clienteId);
  Future<String> resetearTotpCliente(int clienteId);
}
