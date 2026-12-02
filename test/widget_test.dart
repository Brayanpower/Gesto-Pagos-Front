import 'package:bancacore_app/core/theme/banorte_theme.dart';
import 'package:bancacore_app/domain/entities/account_profile.dart';
import 'package:bancacore_app/domain/entities/auth_session.dart';
import 'package:bancacore_app/domain/entities/paged_result.dart';
import 'package:bancacore_app/domain/repositories/auth_repository.dart';
import 'package:bancacore_app/domain/repositories/banking_repository.dart';
import 'package:bancacore_app/presentation/providers/auth_provider.dart';
import 'package:bancacore_app/presentation/providers/core_providers.dart';
import 'package:bancacore_app/presentation/screens/auth/login_screen.dart';
import 'package:bancacore_app/presentation/screens/auth/register_onboarding_screen.dart';
import 'package:bancacore_app/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:bancacore_app/presentation/screens/profile/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<UserSession?> restoreSession() async => null;

  @override
  Future<AuthOutcome> login({
    required String correo,
    required String password,
    String? codigoTotp,
    bool forzarCierreSesionAnterior = false,
    String? canalMfa,
  }) async {
    return const AuthOutcome(
      requiereTotp: true,
      totpConfiguracionRequerida: false,
      challengeToken: 'chal-test',
    );
  }

  @override
  Future<AuthOutcome> verificarTotp({
    required String challengeToken,
    required String codigo,
    bool forzarCierreSesionAnterior = false,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> enviarOtpCorreo(String challengeToken) async {}

  @override
  Future<AuthOutcome> recuperarConCodigoRespaldo({
    required String correo,
    required String password,
    required String codigoRecuperacion,
  }) async =>
      throw UnimplementedError();

  @override
  Future<AuthOutcome> solicitarRecuperacionCorreo({
    required String correo,
    required String password,
  }) async =>
      throw UnimplementedError();

  @override
  Future<AuthOutcome> confirmarRecuperacionCorreo({
    required String challengeToken,
    required String codigo,
  }) async =>
      throw UnimplementedError();

  @override
  Future<ActiveSessionInfo> consultarSesionActiva() async =>
      const ActiveSessionInfo(activa: false);

  @override
  Future<void> logout() async {}

  @override
  Future<void> logoutAll() async {}

  @override
  Future<PagedResult<LoginAuditEntry>> consultarAuditoria({
    String? correo,
    int page = 0,
    int size = 20,
  }) async =>
      const PagedResult(
        contenido: [],
        paginaActual: 0,
        tamanoPagina: 20,
        totalElementos: 0,
        totalPaginas: 0,
        primera: true,
        ultima: true,
      );
}

class _StaticAuthNotifier extends AuthNotifier {
  _StaticAuthNotifier(this._session);

  final UserSession _session;

  @override
  AuthState build() =>
      AuthState(status: AuthStatus.authenticated, session: _session);
}

class _FakeBankingRepository implements BankingRepository {
  CuentaAhorro _cuenta = const CuentaAhorro(
    id: 10,
    numeroCuenta: '4000100001',
    clienteId: 1,
    clienteNombre: 'Carlos Mendoza',
    tipoCuenta: 'AHORRO',
    saldo: 1000.0,
    estatus: 'ACTIVA',
  );

  ClienteProfile _cliente = const ClienteProfile(
    id: 1,
    nombre: 'Carlos',
    segundoNombre: 'Eduardo',
    apellidoPaterno: 'Mendoza',
    apellidoMaterno: 'Ruiz',
    curp: 'MERC950515HDFNRR01',
    rfc: 'MERC950515AB1',
    correo: 'cliente@banco.com',
    telefonoMovil: '5511223344',
    ocupacion: 'Ingeniero',
    empresa: 'Tech SA',
    ingresoMensual: 25000.0,
    activo: true,
  );

  @override
  Future<List<CatalogOption>> getGeneros() async => const [];

  @override
  Future<List<CatalogOption>> getNacionalidades() async => const [];

  @override
  Future<List<CatalogOption>> getEstadosCiviles() async => const [];

  @override
  Future<List<CatalogOption>> getPaises() async => const [];

  @override
  Future<List<CatalogOption>> getEstadosPorPais(int paisId) async => const [];

  @override
  Future<List<CatalogOption>> getMunicipiosPorEstado(int estadoId) async =>
      const [];

  @override
  Future<List<CatalogOption>> getColoniasPorMunicipio(int municipioId) async =>
      const [];

  @override
  Future<PostalCodeInfo> consultarCodigoPostal(String cp) async =>
      PostalCodeInfo(
        cp: cp,
        pais: 'México',
        estado: 'Ciudad de México',
        municipio: 'Cuauhtémoc',
        colonias: const ['Roma Norte', 'Roma Sur'],
      );

  @override
  Future<List<SalaryRangeOption>> getRangosSueldo() async =>
      SalaryRangeOption.defaults;

  @override
  Future<List<String>> getOcupaciones() async => OccupationCatalog.defaults;

  @override
  Future<ClienteProfile> registrarCliente(OnboardingInput input) async =>
      _cliente;

  @override
  Future<ClienteProfile> obtenerMiPerfil() async => _cliente;

  @override
  Future<CuentaAhorro> obtenerMiCuenta() async => _cuenta;

  @override
  Future<ClienteProfile> actualizarCliente(
    int clienteId,
    Map<String, dynamic> body,
  ) async {
    _cliente = ClienteProfile(
      id: _cliente.id,
      nombre: body['nombre']?.toString() ?? _cliente.nombre,
      segundoNombre:
          body['segundoNombre']?.toString() ?? _cliente.segundoNombre,
      apellidoPaterno:
          body['apellidoPaterno']?.toString() ?? _cliente.apellidoPaterno,
      apellidoMaterno:
          body['apellidoMaterno']?.toString() ?? _cliente.apellidoMaterno,
      curp: _cliente.curp,
      rfc: _cliente.rfc,
      correo: body['correo']?.toString() ?? _cliente.correo,
      telefonoMovil:
          body['telefonoMovil']?.toString() ?? _cliente.telefonoMovil,
      ocupacion: body['ocupacion']?.toString() ?? _cliente.ocupacion,
      empresa: body['empresa']?.toString() ?? _cliente.empresa,
      ingresoMensual: (body['ingresoMensual'] as num?)?.toDouble() ??
          _cliente.ingresoMensual,
      activo: _cliente.activo,
    );
    return _cliente;
  }

  @override
  Future<String> cambiarMiPassword({
    required String passwordActual,
    required String nuevaPassword,
  }) async =>
      'Contraseña actualizada correctamente.';

  @override
  Future<List<CuentaAhorro>> obtenerCuentasPendientes() async => const [];

  @override
  Future<List<CuentaAhorro>> obtenerTodasLasCuentas() async => [_cuenta];

  @override
  Future<List<ClienteProfile>> obtenerTodosLosClientes() async => [_cliente];

  @override
  Future<CuentaAhorro> revisarCuenta({
    required String numeroCuenta,
    required String estatus,
    String? observacion,
    double? saldo,
  }) async {
    _cuenta = CuentaAhorro(
      id: _cuenta.id,
      numeroCuenta: _cuenta.numeroCuenta,
      clienteId: _cuenta.clienteId,
      clienteNombre: _cuenta.clienteNombre,
      tipoCuenta: _cuenta.tipoCuenta,
      saldo: saldo ?? _cuenta.saldo,
      estatus: estatus,
      observacionRevision: observacion,
    );
    return _cuenta;
  }

  @override
  Future<String> generarPasswordTemporalCliente(int clienteId) async =>
      'Contraseña temporal generada y enviada al correo del cliente.';

  @override
  Future<String> resetearTotpCliente(int clienteId) async =>
      'TOTP restablecido.';
}

void main() {
  testWidgets('LoginScreen valida correo/contrasena y muestra opciones 2FA',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
        ],
        child: MaterialApp(
          theme: BanorteTheme.lightTheme(),
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bienvenido a tu Banca Digital'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Autenticador'), findsOneWidget);
    expect(find.text('Correo OTP'), findsOneWidget);
    expect(find.text('Ya tengo código de 6 dígitos (ingreso rápido)'),
        findsNothing);

    await tester.tap(find.text('Iniciar sesión'));
    await tester.pump();

    expect(find.text('El correo electrónico es obligatorio.'), findsOneWidget);
    expect(find.text('La contraseña es obligatoria.'), findsOneWidget);
  });

  testWidgets(
      'ProfileScreen permite cambiar contrasena sin error al cerrar dialogo y sin editar datos',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const clientSession = UserSession(
      correo: 'cliente@banco.com',
      rol: 'ROLE_CLIENTE',
      nombreCompleto: 'Carlos Mendoza',
      clienteId: 1,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          bankingRepositoryProvider.overrideWithValue(_FakeBankingRepository()),
          authProvider.overrideWith(() => _StaticAuthNotifier(clientSession)),
        ],
        child: MaterialApp(
          theme: BanorteTheme.lightTheme(),
          home: const Scaffold(body: ProfileScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Editar mis datos'), findsNothing);
    expect(find.text('ROLE_CLIENTE'), findsNothing);
    expect(find.text('Sesión única activa en servidor'), findsNothing);
    expect(find.text('Cerrar todas las sesiones'), findsNothing);
    expect(find.text('Cambiar contraseña'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsOneWidget);

    await tester.tap(find.text('Cambiar contraseña'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    expect(fields, findsNWidgets(3));

    // Pegar una contraseña completa de golpe debe ser bloqueado.
    await tester.enterText(fields.at(0), 'Cliente123@');
    await tester.pump();
    expect(
      find.descendant(of: fields.at(0), matching: find.text('Cliente123@')),
      findsNothing,
    );

    await _typeCharByChar(tester, fields.at(0), 'Cliente123@');
    await _typeCharByChar(tester, fields.at(1), 'Nueva123@');
    await _typeCharByChar(tester, fields.at(2), 'Nueva123@');

    await tester.tap(find.text('Actualizar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Contraseña actualizada correctamente.'),
      findsOneWidget,
    );
  });

  testWidgets(
      'DashboardScreen admin edita datos de cliente y estatus/saldo sin error al cerrar dialogo',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const adminSession = UserSession(
      correo: 'admin@banco.com',
      rol: 'ROLE_ADMIN',
      nombreCompleto: 'Administrador',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          bankingRepositoryProvider.overrideWithValue(_FakeBankingRepository()),
          authProvider.overrideWith(() => _StaticAuthNotifier(adminSession)),
        ],
        child: MaterialApp(
          theme: BanorteTheme.lightTheme(),
          home: const Scaffold(body: DashboardScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final editBtn = find.text('Editar datos');
    await tester.ensureVisible(editBtn);
    await tester.tap(editBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('actualizados correctamente.'),
      findsOneWidget,
    );

    final statusBtn = find.text('Estatus / Saldo');
    await tester.ensureVisible(statusBtn);
    await tester.tap(statusBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cuenta 4000100001 actualizada'), findsOneWidget);
  });

  testWidgets('FilterChip y ChoiceChip renderizan texto visible en ambos estados',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: BanorteTheme.lightTheme(),
        home: Scaffold(
          body: Wrap(
            children: [
              FilterChip(
                label: const Text('Solo exitosas'),
                selected: false,
                onSelected: (_) {},
              ),
              FilterChip(
                label: const Text('Exitosas activo'),
                selected: true,
                onSelected: (_) {},
              ),
              ChoiceChip(
                label: const Text('Todas'),
                selected: true,
                onSelected: (_) {},
              ),
              ChoiceChip(
                label: const Text('Recargas'),
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final filterUnselected = tester.element(find.text('Solo exitosas'));
    final filterSelected = tester.element(find.text('Exitosas activo'));
    final choiceSelected = tester.element(find.text('Todas'));
    final choiceUnselected = tester.element(find.text('Recargas'));

    expect(
      DefaultTextStyle.of(filterUnselected).style.color,
      BanorteColors.charcoal,
    );
    expect(
      DefaultTextStyle.of(filterSelected).style.color,
      BanorteColors.crimsonDark,
    );
    expect(
      DefaultTextStyle.of(choiceSelected).style.color,
      BanorteColors.crimsonDark,
    );
    expect(
      DefaultTextStyle.of(choiceUnselected).style.color,
      BanorteColors.charcoal,
    );
  });

  testWidgets(
      'RegisterOnboardingScreen muestra pasos numerados arriba y solo el titulo del paso actual',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bankingRepositoryProvider.overrideWithValue(_FakeBankingRepository()),
        ],
        child: MaterialApp(
          theme: BanorteTheme.lightTheme(),
          home: const RegisterOnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Stepper), findsNothing);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Datos personales'), findsOneWidget);
    expect(find.text('Contacto e información laboral'), findsNothing);
    expect(find.text('Domicilio'), findsNothing);
    expect(find.text('Contraseña de acceso'), findsNothing);

    final firstNameField =
        find.widgetWithText(TextFormField, 'Primer nombre *');
    await tester.enterText(firstNameField, 'A');
    await tester.pump();

    expect(
      find.text('El primer nombre debe tener al menos 2 caracteres.'),
      findsOneWidget,
    );
    // Solo valida el campo con el que se interactua: los demas siguen limpios.
    expect(find.text('El apellido paterno es obligatorio.'), findsNothing);
    expect(find.text('El apellido materno es obligatorio.'), findsNothing);
    expect(find.text('La CURP es obligatoria.'), findsNothing);
    expect(find.text('El RFC es obligatorio.'), findsNothing);

    await tester.enterText(firstNameField, 'Ana');
    await tester.pump();

    expect(
      find.text('El primer nombre debe tener al menos 2 caracteres.'),
      findsNothing,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Apellido paterno *'),
      'López',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Apellido materno *'),
      'Ruiz',
    );
    await tester.pump();

    expect(find.textContaining('CURP'), findsWidgets);
    expect(find.text('La CURP debe tener 18 caracteres.'), findsNothing);
    expect(find.text('El formato de CURP no es válido.'), findsNothing);
    expect(find.text('El formato de RFC no es válido.'), findsNothing);
  });
}

Future<void> _typeCharByChar(
  WidgetTester tester,
  Finder finder,
  String text,
) async {
  var current = '';
  for (var i = 0; i < text.length; i++) {
    current += text[i];
    await tester.enterText(finder, current);
    await tester.pump();
  }
}
