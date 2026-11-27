import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/banorte_brand_header.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/entities/account_profile.dart';
import '../../providers/core_providers.dart';

class RegisterOnboardingScreen extends ConsumerStatefulWidget {
  const RegisterOnboardingScreen({super.key});

  @override
  ConsumerState<RegisterOnboardingScreen> createState() =>
      _RegisterOnboardingScreenState();
}

class _RegisterOnboardingScreenState
    extends ConsumerState<RegisterOnboardingScreen> {
  static const List<String> _stepTitles = [
    'Datos personales',
    'Contacto e información laboral',
    'Domicilio',
    'Contraseña de acceso',
  ];

  final _scrollCtrl = ScrollController();
  final _step0Key = GlobalKey<FormState>();
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();

  int _step = 0;
  bool _loadingCatalogs = true;
  bool _submitting = false;
  String? _errorMsg;
  ClienteProfile? _createdProfile;

  // Catálogos iniciales
  List<CatalogOption> _generos = const [];
  List<CatalogOption> _nacionalidades = const [];
  List<CatalogOption> _estadosCiviles = const [];

  int? _generoId;
  int? _nacionalidadId;
  int? _estadoCivilId;
  DateTime? _birthDate;
  bool _obscurePass = true;
  bool _obscureConfirmPass = true;

  // Estado COPOMEX (código postal)
  bool _loadingCp = false;
  String? _cpError;
  String? _lastQueriedCp;
  PostalCodeInfo? _cpInfo;
  String? _coloniaNombre;

  // Controllers
  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _apPaternoCtrl = TextEditingController();
  final _apMaternoCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  final _rfcCtrl = TextEditingController();

  final _correoCtrl = TextEditingController();
  final _telMovilCtrl = TextEditingController();
  final _telAltCtrl = TextEditingController();
  final _ocupacionCtrl = TextEditingController();
  final _empresaCtrl = TextEditingController();
  final _ingresoCtrl = TextEditingController();

  final _calleCtrl = TextEditingController();
  final _noExtCtrl = TextEditingController();
  final _noIntCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();
  final _paisCtrl = TextEditingController();
  final _estadoCtrl = TextEditingController();
  final _municipioCtrl = TextEditingController();

  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadInitialCatalogs();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    for (final c in [
      _nombreCtrl,
      _segundoNombreCtrl,
      _apPaternoCtrl,
      _apMaternoCtrl,
      _curpCtrl,
      _rfcCtrl,
      _correoCtrl,
      _telMovilCtrl,
      _telAltCtrl,
      _ocupacionCtrl,
      _empresaCtrl,
      _ingresoCtrl,
      _calleCtrl,
      _noExtCtrl,
      _noIntCtrl,
      _cpCtrl,
      _paisCtrl,
      _estadoCtrl,
      _municipioCtrl,
      _passwordCtrl,
      _confirmPasswordCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadInitialCatalogs() async {
    setState(() {
      _loadingCatalogs = true;
      _errorMsg = null;
    });
    try {
      final repo = ref.read(bankingRepositoryProvider);
      final results = await Future.wait([
        repo.getGeneros(),
        repo.getNacionalidades(),
        repo.getEstadosCiviles(),
      ]);
      if (!mounted) return;
      setState(() {
        _generos = results[0];
        _nacionalidades = results[1];
        _estadosCiviles = results[2];
        _generoId = _generos.isNotEmpty ? _generos.first.id : null;
        _nacionalidadId = _nacionalidades.isNotEmpty ? _nacionalidades.first.id : null;
        _estadoCivilId = _estadosCiviles.isNotEmpty ? _estadosCiviles.first.id : null;
        _loadingCatalogs = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingCatalogs = false;
        _errorMsg = e.message;
      });
    }
  }

  Future<void> _lookupPostalCode(String rawCp, {bool force = false}) async {
    final cp = rawCp.trim();
    if (cp.length != 5) {
      setState(() {
        _loadingCp = false;
        _cpError = null;
        _lastQueriedCp = null;
        _cpInfo = null;
        _coloniaNombre = null;
        _paisCtrl.clear();
        _estadoCtrl.clear();
        _municipioCtrl.clear();
      });
      return;
    }
    if (!force && cp == _lastQueriedCp && _cpInfo != null) {
      return;
    }

    setState(() {
      _loadingCp = true;
      _cpError = null;
    });
    try {
      final info = await ref.read(bankingRepositoryProvider).consultarCodigoPostal(cp);
      if (!mounted || _cpCtrl.text.trim() != cp) return;
      setState(() {
        _loadingCp = false;
        _lastQueriedCp = cp;
        _cpInfo = info;
        _paisCtrl.text = info.pais;
        _estadoCtrl.text = info.estado;
        _municipioCtrl.text = info.municipio;
        _coloniaNombre = info.colonias.isNotEmpty ? info.colonias.first : null;
        if (info.colonias.isEmpty) {
          _cpError = 'No se encontraron colonias para este código postal.';
        }
      });
    } on AppException catch (e) {
      if (!mounted || _cpCtrl.text.trim() != cp) return;
      setState(() {
        _loadingCp = false;
        _lastQueriedCp = null;
        _cpInfo = null;
        _coloniaNombre = null;
        _paisCtrl.clear();
        _estadoCtrl.clear();
        _municipioCtrl.clear();
        _cpError = e.message;
      });
    }
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final initial = _birthDate ?? DateTime(now.year - 25, 1, 15);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1920),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _birthDate = picked);
    }
  }

  bool _validateCurrentStep() {
    switch (_step) {
      case 0:
        final dateErr = AppValidators.adultBirthDate(_birthDate);
        if (!_step0Key.currentState!.validate() || dateErr != null) {
          if (dateErr != null) {
            setState(() => _errorMsg = dateErr);
          }
          return false;
        }
        return true;
      case 1:
        return _step1Key.currentState!.validate();
      case 2:
        if (_cpInfo == null || _coloniaNombre == null) {
          setState(() {
            _errorMsg = _cpError ?? 'Ingresa un código postal válido y selecciona tu colonia.';
          });
          return false;
        }
        return _step2Key.currentState!.validate();
      case 3:
        return _step3Key.currentState!.validate();
      default:
        return false;
    }
  }

  void _goToStep(int target) {
    setState(() {
      _step = target;
      _errorMsg = null;
    });
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _submitOnboarding() async {
    setState(() => _errorMsg = null);
    if (!_validateCurrentStep()) return;

    final b = _birthDate!;
    final birthIso =
        '${b.year.toString().padLeft(4, '0')}-${b.month.toString().padLeft(2, '0')}-${b.day.toString().padLeft(2, '0')}';

    setState(() => _submitting = true);
    try {
      final profile = await ref.read(bankingRepositoryProvider).registrarCliente(
            OnboardingInput(
              nombre: _nombreCtrl.text,
              segundoNombre: _segundoNombreCtrl.text,
              apellidoPaterno: _apPaternoCtrl.text,
              apellidoMaterno: _apMaternoCtrl.text,
              fechaNacimientoIso: birthIso,
              curp: _curpCtrl.text,
              rfc: _rfcCtrl.text,
              generoId: _generoId!,
              nacionalidadId: _nacionalidadId!,
              estadoCivilId: _estadoCivilId!,
              correo: _correoCtrl.text,
              telefonoMovil: _telMovilCtrl.text,
              telefonoAlternativo: _telAltCtrl.text,
              ocupacion: _ocupacionCtrl.text,
              empresa: _empresaCtrl.text,
              ingresoMensual: double.parse(_ingresoCtrl.text.trim()),
              domicilio: OnboardingDomicilioInput(
                calle: _calleCtrl.text,
                noExterior: _noExtCtrl.text,
                noInterior: _noIntCtrl.text,
                coloniaNombre: _coloniaNombre,
                municipioNombre: _cpInfo!.municipio,
                estadoNombre: _cpInfo!.estado,
                paisNombre: _cpInfo!.pais,
                cp: _cpCtrl.text,
              ),
              saldoInicial: 100.0,
              password: _passwordCtrl.text,
            ),
          );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _createdProfile = profile;
      });
    } on ValidationException catch (e) {
      if (!mounted) return;
      final detail = e.fieldErrors.entries.map((entry) => '${entry.key}: ${entry.value}').join('\n');
      setState(() {
        _submitting = false;
        _errorMsg = detail.isNotEmpty ? detail : e.message;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMsg = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: BanorteColors.charcoal,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const BanorteBrandLogo(dark: true),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.go('/login'),
        ),
      ),
      body: _loadingCatalogs
          ? const AppLoadingView(message: 'Cargando catálogos bancarios...')
          : Center(
              child: SingleChildScrollView(
                controller: _scrollCtrl,
                padding: EdgeInsets.all(compact ? 14 : 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: _createdProfile != null
                      ? _buildSuccessCard(_createdProfile!)
                      : Card(
                          child: Padding(
                            padding: EdgeInsets.all(compact ? 18 : 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Apertura de Cuenta Digital',
                                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Completa los pasos para abrir tu cuenta digital.',
                                  style: TextStyle(color: BanorteColors.slate, fontSize: 13.5),
                                ),
                                const SizedBox(height: 18),
                                _buildTopStepper(),
                                const SizedBox(height: 16),
                                Text(
                                  'Paso ${_step + 1} de ${_stepTitles.length}',
                                  style: const TextStyle(
                                    color: BanorteColors.crimson,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _stepTitles[_step],
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: BanorteColors.charcoal,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Divider(),
                                if (_errorMsg != null) ...[
                                  const SizedBox(height: 14),
                                  AppAlertBanner(
                                    message: _errorMsg!,
                                    isError: true,
                                    onClose: () => setState(() => _errorMsg = null),
                                  ),
                                ],
                                const SizedBox(height: 16),
                                switch (_step) {
                                  0 => _buildStep0(),
                                  1 => _buildStep1(),
                                  2 => _buildStep2(),
                                  _ => _buildStep3(),
                                },
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    if (_step > 0) ...[
                                      OutlinedButton(
                                        onPressed:
                                            _submitting ? null : () => _goToStep(_step - 1),
                                        child: const Text('Atrás'),
                                      ),
                                      const SizedBox(width: 12),
                                    ],
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: _submitting
                                            ? null
                                            : () {
                                                setState(() => _errorMsg = null);
                                                if (_step < _stepTitles.length - 1) {
                                                  if (_validateCurrentStep()) {
                                                    _goToStep(_step + 1);
                                                  }
                                                } else {
                                                  _submitOnboarding();
                                                }
                                              },
                                        child: _submitting
                                            ? const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Text(
                                                _step == _stepTitles.length - 1
                                                    ? 'Finalizar registro'
                                                    : 'Continuar',
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
            ),
    );
  }

  Widget _buildTopStepper() {
    return Row(
      children: [
        for (var i = 0; i < _stepTitles.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2.5,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                color: i <= _step ? BanorteColors.crimson : BanorteColors.cardBorder,
              ),
            ),
          _buildStepCircle(i),
        ],
      ],
    );
  }

  Widget _buildStepCircle(int index) {
    final completed = index < _step;
    final active = index == _step;

    final circle = Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (completed || active) ? BanorteColors.crimson : BanorteColors.surfaceBg,
        border: Border.all(
          color: active
              ? BanorteColors.crimsonSoft
              : completed
                  ? BanorteColors.crimson
                  : BanorteColors.cardBorder,
          width: active ? 4 : 1.5,
        ),
      ),
      child: completed
          ? const Icon(Icons.check, color: Colors.white, size: 18)
          : Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: active ? Colors.white : BanorteColors.mutedText,
              ),
            ),
    );

    if (completed && !_submitting) {
      return InkWell(
        onTap: () => _goToStep(index),
        borderRadius: BorderRadius.circular(20),
        child: circle,
      );
    }
    return circle;
  }

  Widget _buildStep0() {
    final birthLabel = _birthDate == null
        ? 'Seleccionar fecha de nacimiento (mínimo 18 años)'
        : '${_birthDate!.day.toString().padLeft(2, '0')}/${_birthDate!.month.toString().padLeft(2, '0')}/${_birthDate!.year}';

    return Form(
      key: _step0Key,
      child: Column(
        children: [
          TextFormField(
            controller: _nombreCtrl,
            decoration: const InputDecoration(labelText: 'Primer nombre *'),
            validator: (v) => AppValidators.personName(v, 'El primer nombre'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _segundoNombreCtrl,
            decoration: const InputDecoration(labelText: 'Segundo nombre (opcional)'),
            validator: (v) => AppValidators.personName(v, 'El segundo nombre', optional: true),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _apPaternoCtrl,
            decoration: const InputDecoration(labelText: 'Apellido paterno *'),
            validator: (v) => AppValidators.personName(v, 'El apellido paterno'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _apMaternoCtrl,
            decoration: const InputDecoration(labelText: 'Apellido materno *'),
            validator: (v) => AppValidators.personName(v, 'El apellido materno'),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickBirthDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Fecha de nacimiento *',
                prefixIcon: Icon(Icons.cake_outlined),
              ),
              child: Text(birthLabel),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _curpCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 18,
            decoration: const InputDecoration(labelText: 'CURP (18 caracteres) *', counterText: ''),
            validator: AppValidators.curp,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _rfcCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 13,
            decoration: const InputDecoration(labelText: 'RFC (12 o 13 caracteres) *', counterText: ''),
            validator: AppValidators.rfc,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _generoId,
            decoration: const InputDecoration(labelText: 'Género *'),
            items: _generos
                .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
                .toList(),
            onChanged: (v) => setState(() => _generoId = v),
            validator: (v) => v == null ? 'Obligatorio' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _nacionalidadId,
            decoration: const InputDecoration(labelText: 'Nacionalidad *'),
            items: _nacionalidades
                .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
                .toList(),
            onChanged: (v) => setState(() => _nacionalidadId = v),
            validator: (v) => v == null ? 'Obligatorio' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            initialValue: _estadoCivilId,
            decoration: const InputDecoration(labelText: 'Estado civil *'),
            items: _estadosCiviles
                .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
                .toList(),
            onChanged: (v) => setState(() => _estadoCivilId = v),
            validator: (v) => v == null ? 'Obligatorio' : null,
          ),
        ],
      ),
    );
  }

  Widget _buildStep1() {
    return Form(
      key: _step1Key,
      child: Column(
        children: [
          TextFormField(
            controller: _correoCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo electrónico *'),
            validator: AppValidators.email,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _telMovilCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Teléfono móvil (10 dígitos) *', counterText: ''),
            validator: AppValidators.phone10,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _telAltCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Teléfono alternativo (opcional)', counterText: ''),
            validator: (v) => AppValidators.phone10(v, optional: true),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _ocupacionCtrl,
            decoration: const InputDecoration(labelText: 'Ocupación *'),
            validator: (v) => AppValidators.requiredText(v, 'La ocupación', max: 100),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _empresaCtrl,
            decoration: const InputDecoration(labelText: 'Empresa o institución *'),
            validator: (v) => AppValidators.requiredText(v, 'La empresa', max: 250),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _ingresoCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Ingreso mensual (MXN) *'),
            validator: (v) => AppValidators.amount(v, min: 0.01, max: 99999999),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    final colonias = _cpInfo?.colonias ?? const <String>[];

    return Form(
      key: _step2Key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _cpCtrl,
            keyboardType: TextInputType.number,
            maxLength: 5,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: _lookupPostalCode,
            decoration: InputDecoration(
              labelText: 'Código postal (5 dígitos) *',
              helperText: 'Al ingresar 5 dígitos se completan estado, municipio y colonias.',
              helperMaxLines: 2,
              counterText: '',
              suffixIcon: _loadingCp
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Buscar código postal',
                      onPressed: _cpCtrl.text.trim().length == 5
                          ? () => _lookupPostalCode(_cpCtrl.text, force: true)
                          : null,
                      icon: const Icon(Icons.search),
                    ),
            ),
            validator: AppValidators.postalCode,
          ),
          if (_cpError != null) ...[
            const SizedBox(height: 6),
            Text(
              _cpError!,
              style: const TextStyle(
                color: BanorteColors.danger,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _paisCtrl,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'País',
              fillColor: BanorteColors.surfaceBg,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _estadoCtrl,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Estado',
              fillColor: BanorteColors.surfaceBg,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _municipioCtrl,
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Municipio / Alcaldía',
              fillColor: BanorteColors.surfaceBg,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('${_lastQueriedCp ?? ''}_${colonias.length}'),
            initialValue: colonias.contains(_coloniaNombre) ? _coloniaNombre : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Colonia *'),
            hint: Text(
              colonias.isEmpty
                  ? 'Ingresa tu código postal primero'
                  : 'Selecciona tu colonia',
            ),
            items: colonias
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: colonias.isEmpty
                ? null
                : (v) => setState(() => _coloniaNombre = v),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Selecciona una colonia.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _calleCtrl,
            decoration: const InputDecoration(labelText: 'Calle *'),
            validator: (v) => AppValidators.requiredText(v, 'La calle', max: 100),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _noExtCtrl,
                  decoration: const InputDecoration(labelText: 'No. exterior *'),
                  validator: (v) => AppValidators.requiredText(v, 'No. exterior', max: 10),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _noIntCtrl,
                  decoration: const InputDecoration(labelText: 'No. interior'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep3() {
    return Form(
      key: _step3Key,
      child: Column(
        children: [
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscurePass,
            decoration: InputDecoration(
              labelText: 'Contraseña de acceso *',
              helperText: 'Min 8 caracteres: mayúscula, minúscula, número y símbolo.',
              helperMaxLines: 2,
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscurePass = !_obscurePass),
                icon: Icon(
                  _obscurePass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: AppValidators.strongPassword,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmPasswordCtrl,
            obscureText: _obscureConfirmPass,
            decoration: InputDecoration(
              labelText: 'Confirmar contraseña *',
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscureConfirmPass = !_obscureConfirmPass),
                icon: Icon(
                  _obscureConfirmPass
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (v) =>
                AppValidators.confirmPassword(v, _passwordCtrl.text),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessCard(ClienteProfile profile) {
    final cuenta = profile.cuenta;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: BanorteColors.successSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle, color: BanorteColors.success, size: 36),
            ),
            const SizedBox(height: 16),
            const Text(
              '¡Solicitud registrada con éxito!',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Bienvenido(a) ${profile.nombreCompleto}. Tu cuenta de ahorro única quedó creada y pendiente de revisión administrativa.',
              style: const TextStyle(color: BanorteColors.slate, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            if (cuenta != null) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: BanorteColors.surfaceBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: BanorteColors.cardBorder),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Cuenta asignada:', style: TextStyle(color: BanorteColors.slate)),
                        Text(cuenta.numeroCuenta, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Estatus:', style: TextStyle(color: BanorteColors.slate)),
                        StatusBadge.fromStatus(cuenta.estatus),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () => context.go('/login'),
              child: const Text('Ir a iniciar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
