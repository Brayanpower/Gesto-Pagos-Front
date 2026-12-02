import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/storage/onboarding_draft_storage.dart';
import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/mexican_id_helper.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/web_leave_guard.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/banorte_brand_header.dart';
import '../../../core/widgets/no_paste_password_field.dart';
import '../../../core/widgets/password_requirements_view.dart';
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
  bool _draftRestored = false;
  bool _allowLeave = false;
  String? _errorMsg;
  ClienteProfile? _createdProfile;

  // Catálogos
  List<CatalogOption> _generos = const [];
  List<CatalogOption> _nacionalidades = const [];
  List<CatalogOption> _estadosCiviles = const [];
  List<SalaryRangeOption> _rangosSueldo = SalaryRangeOption.defaults;
  List<String> _ocupaciones = OccupationCatalog.defaults;

  int? _generoId;
  int? _nacionalidadId;
  int? _estadoCivilId;
  int? _salaryRangeId;
  String? _selectedOcupacion;
  DateTime? _birthDate;
  bool _obscurePass = true;
  bool _obscureConfirmPass = true;

  // Autocompletado e interacción CURP / RFC
  String _lastAutoCurpPrefix = '';
  String _lastAutoRfcPrefix = '';
  bool _curpInteracted = false;
  bool _rfcInteracted = false;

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
  final _otraOcupacionCtrl = TextEditingController();
  final _empresaCtrl = TextEditingController();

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
    setWebLeaveGuard(false);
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
      _otraOcupacionCtrl,
      _empresaCtrl,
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

  bool get _hasFormProgress {
    if (_createdProfile != null) return false;
    return _step > 0 ||
        _nombreCtrl.text.trim().isNotEmpty ||
        _segundoNombreCtrl.text.trim().isNotEmpty ||
        _apPaternoCtrl.text.trim().isNotEmpty ||
        _apMaternoCtrl.text.trim().isNotEmpty ||
        _birthDate != null ||
        _curpCtrl.text.trim().isNotEmpty ||
        _rfcCtrl.text.trim().isNotEmpty ||
        _correoCtrl.text.trim().isNotEmpty ||
        _telMovilCtrl.text.trim().isNotEmpty ||
        _telAltCtrl.text.trim().isNotEmpty ||
        _selectedOcupacion != null ||
        _otraOcupacionCtrl.text.trim().isNotEmpty ||
        _empresaCtrl.text.trim().isNotEmpty ||
        _salaryRangeId != null ||
        _cpCtrl.text.trim().isNotEmpty ||
        _calleCtrl.text.trim().isNotEmpty ||
        _noExtCtrl.text.trim().isNotEmpty ||
        _noIntCtrl.text.trim().isNotEmpty ||
        _passwordCtrl.text.isNotEmpty ||
        _confirmPasswordCtrl.text.isNotEmpty;
  }

  void _syncWebGuard() {
    setWebLeaveGuard(!_allowLeave && _hasFormProgress);
  }

  Future<void> _saveDraft() async {
    _syncWebGuard();
    if (!_hasFormProgress) return;
    await OnboardingDraftStorage.saveDraft(<String, dynamic>{
      'step': _step,
      'nombre': _nombreCtrl.text,
      'segundoNombre': _segundoNombreCtrl.text,
      'apPaterno': _apPaternoCtrl.text,
      'apMaterno': _apMaternoCtrl.text,
      'birthDateIso': _birthDate?.toIso8601String(),
      'curp': _curpCtrl.text,
      'rfc': _rfcCtrl.text,
      'generoId': _generoId,
      'nacionalidadId': _nacionalidadId,
      'estadoCivilId': _estadoCivilId,
      'correo': _correoCtrl.text,
      'telMovil': _telMovilCtrl.text,
      'telAlt': _telAltCtrl.text,
      'ocupacion': _selectedOcupacion,
      'otraOcupacion': _otraOcupacionCtrl.text,
      'empresa': _empresaCtrl.text,
      'salaryRangeId': _salaryRangeId,
      'cp': _cpCtrl.text,
      'pais': _paisCtrl.text,
      'estado': _estadoCtrl.text,
      'municipio': _municipioCtrl.text,
      'colonias': _cpInfo?.colonias ?? const <String>[],
      'coloniaNombre': _coloniaNombre,
      'calle': _calleCtrl.text,
      'noExt': _noExtCtrl.text,
      'noInt': _noIntCtrl.text,
    });
  }

  Future<void> _restoreDraftIfPresent() async {
    final draft = await OnboardingDraftStorage.loadDraft();
    if (draft == null || !mounted) return;

    final savedStep = (draft['step'] as num?)?.toInt() ?? 0;
    final birthIso = draft['birthDateIso']?.toString();
    final savedGenero = (draft['generoId'] as num?)?.toInt();
    final savedNac = (draft['nacionalidadId'] as num?)?.toInt();
    final savedEc = (draft['estadoCivilId'] as num?)?.toInt();
    final savedSalary = (draft['salaryRangeId'] as num?)?.toInt();
    final savedOcupacion = draft['ocupacion']?.toString();
    final savedColonias = (draft['colonias'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final savedCp = draft['cp']?.toString() ?? '';
    final savedPais = draft['pais']?.toString() ?? '';
    final savedEstado = draft['estado']?.toString() ?? '';
    final savedMunicipio = draft['municipio']?.toString() ?? '';

    setState(() {
      _step = savedStep.clamp(0, _stepTitles.length - 1);
      _nombreCtrl.text = draft['nombre']?.toString() ?? '';
      _segundoNombreCtrl.text = draft['segundoNombre']?.toString() ?? '';
      _apPaternoCtrl.text = draft['apPaterno']?.toString() ?? '';
      _apMaternoCtrl.text = draft['apMaterno']?.toString() ?? '';
      if (birthIso != null && birthIso.isNotEmpty) {
        _birthDate = DateTime.tryParse(birthIso);
      }
      _curpCtrl.text = draft['curp']?.toString() ?? '';
      _rfcCtrl.text = draft['rfc']?.toString() ?? '';

      if (savedGenero != null && _generos.any((g) => g.id == savedGenero)) {
        _generoId = savedGenero;
      }
      if (savedNac != null && _nacionalidades.any((n) => n.id == savedNac)) {
        _nacionalidadId = savedNac;
      }
      if (savedEc != null && _estadosCiviles.any((e) => e.id == savedEc)) {
        _estadoCivilId = savedEc;
      }

      _correoCtrl.text = draft['correo']?.toString() ?? '';
      _telMovilCtrl.text = draft['telMovil']?.toString() ?? '';
      _telAltCtrl.text = draft['telAlt']?.toString() ?? '';
      if (savedOcupacion != null && _ocupaciones.contains(savedOcupacion)) {
        _selectedOcupacion = savedOcupacion;
      }
      _otraOcupacionCtrl.text = draft['otraOcupacion']?.toString() ?? '';
      _empresaCtrl.text = draft['empresa']?.toString() ?? '';
      if (savedSalary != null &&
          _rangosSueldo.any((r) => r.id == savedSalary)) {
        _salaryRangeId = savedSalary;
      }

      _cpCtrl.text = savedCp;
      _paisCtrl.text = savedPais;
      _estadoCtrl.text = savedEstado;
      _municipioCtrl.text = savedMunicipio;
      if (savedCp.length == 5 &&
          savedEstado.isNotEmpty &&
          savedMunicipio.isNotEmpty &&
          savedColonias.isNotEmpty) {
        _lastQueriedCp = savedCp;
        _cpInfo = PostalCodeInfo(
          cp: savedCp,
          pais: savedPais.isNotEmpty ? savedPais : 'México',
          estado: savedEstado,
          municipio: savedMunicipio,
          colonias: savedColonias,
        );
        final savedCol = draft['coloniaNombre']?.toString();
        _coloniaNombre =
            (savedCol != null && savedColonias.contains(savedCol))
                ? savedCol
                : savedColonias.first;
      }
      _calleCtrl.text = draft['calle']?.toString() ?? '';
      _noExtCtrl.text = draft['noExt']?.toString() ?? '';
      _noIntCtrl.text = draft['noInt']?.toString() ?? '';
      _draftRestored = _hasFormProgress;
    });
    _syncWebGuard();
  }

  Future<void> _clearFormAndDraft() async {
    await OnboardingDraftStorage.clearDraft();
    if (!mounted) return;
    setState(() {
      _step = 0;
      _draftRestored = false;
      _errorMsg = null;
      _curpInteracted = false;
      _rfcInteracted = false;
      _lastAutoCurpPrefix = '';
      _lastAutoRfcPrefix = '';
      _birthDate = null;
      _selectedOcupacion = null;
      _salaryRangeId = null;
      _loadingCp = false;
      _cpError = null;
      _lastQueriedCp = null;
      _cpInfo = null;
      _coloniaNombre = null;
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
        _otraOcupacionCtrl,
        _empresaCtrl,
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
        c.clear();
      }
    });
    _syncWebGuard();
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
        repo.getRangosSueldo(),
        repo.getOcupaciones(),
      ]);
      if (!mounted) return;
      final generos = results[0] as List<CatalogOption>;
      final nacionalidades = results[1] as List<CatalogOption>;
      final estadosCiviles = results[2] as List<CatalogOption>;
      final rangos = results[3] as List<SalaryRangeOption>;
      final ocupaciones = results[4] as List<String>;

      setState(() {
        _generos = generos;
        _nacionalidades = nacionalidades;
        _estadosCiviles = estadosCiviles;
        _rangosSueldo = rangos.isNotEmpty ? rangos : SalaryRangeOption.defaults;
        _ocupaciones =
            ocupaciones.isNotEmpty ? ocupaciones : OccupationCatalog.defaults;
        _generoId = _generos.isNotEmpty ? _generos.first.id : null;
        _nacionalidadId =
            _nacionalidades.isNotEmpty ? _nacionalidades.first.id : null;
        _estadoCivilId =
            _estadosCiviles.isNotEmpty ? _estadosCiviles.first.id : null;
        _loadingCatalogs = false;
      });
      await _restoreDraftIfPresent();
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingCatalogs = false;
        _errorMsg = e.message;
      });
    }
  }

  String? _selectedGenderLabel() {
    for (final g in _generos) {
      if (g.id == _generoId) return g.label;
    }
    return null;
  }

  void _updateAutoCurpAndRfc({bool updateCurp = true, bool updateRfc = true}) {
    if (updateCurp) {
      final newCurpPrefix = MexicanIdHelper.computeCurpPrefix(
        primerNombre: _nombreCtrl.text,
        segundoNombre: _segundoNombreCtrl.text,
        apellidoPaterno: _apPaternoCtrl.text,
        apellidoMaterno: _apMaternoCtrl.text,
        birthDate: _birthDate,
        generoLabel: _selectedGenderLabel(),
      );
      if (newCurpPrefix.isNotEmpty) {
        final mergedCurp = MexicanIdHelper.mergePrefix(
          currentValue: _curpCtrl.text,
          newPrefix: newCurpPrefix,
          previousAutoPrefix: _lastAutoCurpPrefix,
        );
        _lastAutoCurpPrefix = newCurpPrefix;
        if (_curpCtrl.text != mergedCurp) {
          _curpCtrl.value = TextEditingValue(
            text: mergedCurp,
            selection: TextSelection.collapsed(offset: mergedCurp.length),
          );
        }
      }
    }

    if (updateRfc) {
      final newRfcPrefix = MexicanIdHelper.computeRfcPrefix(
        primerNombre: _nombreCtrl.text,
        segundoNombre: _segundoNombreCtrl.text,
        apellidoPaterno: _apPaternoCtrl.text,
        apellidoMaterno: _apMaternoCtrl.text,
        birthDate: _birthDate,
        curp: _curpCtrl.text,
      );
      if (newRfcPrefix.isNotEmpty) {
        final mergedRfc = MexicanIdHelper.mergePrefix(
          currentValue: _rfcCtrl.text,
          newPrefix: newRfcPrefix,
          previousAutoPrefix: _lastAutoRfcPrefix,
        );
        _lastAutoRfcPrefix = newRfcPrefix;
        if (_rfcCtrl.text != mergedRfc) {
          _rfcCtrl.value = TextEditingValue(
            text: mergedRfc,
            selection: TextSelection.collapsed(offset: mergedRfc.length),
          );
        }
      }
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
      _saveDraft();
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
      final info =
          await ref.read(bankingRepositoryProvider).consultarCodigoPostal(cp);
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
      _saveDraft();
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
      _saveDraft();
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
      setState(() {
        _birthDate = picked;
        _updateAutoCurpAndRfc();
      });
      _saveDraft();
    }
  }

  String _resolvedOcupacion() {
    if (_selectedOcupacion == 'Otro') {
      return _otraOcupacionCtrl.text.trim();
    }
    return (_selectedOcupacion ?? '').trim();
  }

  SalaryRangeOption? _resolvedSalaryRange() {
    for (final r in _rangosSueldo) {
      if (r.id == _salaryRangeId) return r;
    }
    return null;
  }

  bool _validateCurrentStep() {
    switch (_step) {
      case 0:
        setState(() {
          _curpInteracted = true;
          _rfcInteracted = true;
        });
        return _step0Key.currentState!.validate();
      case 1:
        return _step1Key.currentState!.validate();
      case 2:
        if (_cpInfo == null || _coloniaNombre == null) {
          setState(() {
            _errorMsg = _cpError ??
                'Ingresa un código postal válido y selecciona tu colonia.';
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
    _saveDraft();
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _handleAttemptExit() async {
    if (!_hasFormProgress || _createdProfile != null) {
      setWebLeaveGuard(false);
      if (mounted) context.go('/login');
      return;
    }

    final confirmLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Salir del registro?'),
        content: const Text(
          'Si sales ahora podrías perder los datos pendientes de capturar. Guardaremos tu avance temporal para que puedas retomarlo después.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Seguir llenando'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 44)),
            child: const Text('Salir'),
          ),
        ],
      ),
    );

    if (confirmLeave == true && mounted) {
      await _saveDraft();
      setState(() => _allowLeave = true);
      setWebLeaveGuard(false);
      if (mounted) context.go('/login');
    }
  }

  Future<void> _submitOnboarding() async {
    setState(() => _errorMsg = null);
    if (!_validateCurrentStep()) return;

    final salary = _resolvedSalaryRange();
    if (_birthDate == null ||
        _generoId == null ||
        _nacionalidadId == null ||
        _estadoCivilId == null ||
        salary == null ||
        _resolvedOcupacion().isEmpty ||
        _cpInfo == null ||
        _coloniaNombre == null) {
      setState(() => _errorMsg = 'Completa todos los pasos obligatorios.');
      return;
    }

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
              ocupacion: _resolvedOcupacion(),
              empresa: _empresaCtrl.text,
              ingresoMensual: salary.valorReferencia,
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
      await OnboardingDraftStorage.clearDraft();
      setWebLeaveGuard(false);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _allowLeave = true;
        _draftRestored = false;
        _createdProfile = profile;
      });
    } on ValidationException catch (e) {
      if (!mounted) return;
      final detail = e.fieldErrors.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join('\n');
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
    final canPopDirect = _allowLeave || !_hasFormProgress;

    return PopScope(
      canPop: canPopDirect,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleAttemptExit();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: BanorteColors.charcoal,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          title: const BanorteBrandLogo(dark: true),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: _handleAttemptExit,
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
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Completa los pasos para abrir tu cuenta digital.',
                                    style: TextStyle(
                                      color: BanorteColors.slate,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  if (_draftRestored) ...[
                                    const SizedBox(height: 12),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: BanorteColors.infoSoft,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: BanorteColors.info
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.restore,
                                            size: 18,
                                            color: BanorteColors.info,
                                          ),
                                          const SizedBox(width: 8),
                                          const Expanded(
                                            child: Text(
                                              'Se restauró tu avance temporal.',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: BanorteColors.charcoal,
                                              ),
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: _clearFormAndDraft,
                                            child: const Text('Limpiar'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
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
                                      onClose: () =>
                                          setState(() => _errorMsg = null),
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
                                          onPressed: _submitting
                                              ? null
                                              : () => _goToStep(_step - 1),
                                          child: const Text('Atrás'),
                                        ),
                                        const SizedBox(width: 12),
                                      ],
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: _submitting
                                              ? null
                                              : () {
                                                  setState(
                                                      () => _errorMsg = null);
                                                  if (_step <
                                                      _stepTitles.length - 1) {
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
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2.5,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : Text(
                                                  _step ==
                                                          _stepTitles.length - 1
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
                color: i <= _step
                    ? BanorteColors.crimson
                    : BanorteColors.cardBorder,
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
        color: (completed || active)
            ? BanorteColors.crimson
            : BanorteColors.surfaceBg,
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
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _nombreCtrl,
            maxLength: 50,
            onChanged: (_) {
              _updateAutoCurpAndRfc();
              _saveDraft();
            },
            decoration: const InputDecoration(
              labelText: 'Primer nombre *',
              counterText: '',
            ),
            validator: (v) => AppValidators.personName(v, 'El primer nombre'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _segundoNombreCtrl,
            maxLength: 50,
            onChanged: (_) {
              _updateAutoCurpAndRfc();
              _saveDraft();
            },
            decoration: const InputDecoration(
              labelText: 'Segundo nombre (opcional)',
              counterText: '',
            ),
            validator: (v) =>
                AppValidators.personName(v, 'El segundo nombre', optional: true),
          ),
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _apPaternoCtrl,
            maxLength: 50,
            onChanged: (_) {
              _updateAutoCurpAndRfc();
              _saveDraft();
            },
            decoration: const InputDecoration(
              labelText: 'Apellido paterno *',
              counterText: '',
            ),
            validator: (v) =>
                AppValidators.personName(v, 'El apellido paterno'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _apMaternoCtrl,
            maxLength: 50,
            onChanged: (_) {
              _updateAutoCurpAndRfc();
              _saveDraft();
            },
            decoration: const InputDecoration(
              labelText: 'Apellido materno *',
              counterText: '',
            ),
            validator: (v) =>
                AppValidators.personName(v, 'El apellido materno'),
          ),
          const SizedBox(height: 12),
          FormField<DateTime>(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            key: ValueKey(_birthDate?.millisecondsSinceEpoch),
            initialValue: _birthDate,
            validator: (_) => AppValidators.adultBirthDate(_birthDate),
            builder: (field) => InkWell(
              onTap: () async {
                await _pickBirthDate();
                field.didChange(_birthDate);
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Fecha de nacimiento *',
                  prefixIcon: const Icon(Icons.cake_outlined),
                  errorText: field.errorText,
                ),
                child: Text(birthLabel),
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            initialValue: _generoId,
            decoration: const InputDecoration(labelText: 'Género *'),
            items: _generos
                .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
                .toList(),
            onChanged: (v) {
              setState(() {
                _generoId = v;
                _updateAutoCurpAndRfc();
              });
              _saveDraft();
            },
            validator: (v) => v == null ? 'Obligatorio' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: _curpInteracted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            controller: _curpCtrl,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [_UpperCaseTextFormatter()],
            maxLength: 18,
            onChanged: (value) {
              if (!_curpInteracted) {
                setState(() => _curpInteracted = true);
              }
              if (RegExp(r'^[A-Za-z]{4}\d{6}').hasMatch(value.trim())) {
                _updateAutoCurpAndRfc(updateCurp: false, updateRfc: true);
              }
              _saveDraft();
            },
            decoration: const InputDecoration(
              labelText: 'CURP (18 caracteres) *',
              helperText:
                  'Se autocompleta el inicio con tus datos; completa los últimos dígitos.',
              helperMaxLines: 2,
              counterText: '',
            ),
            validator: (v) {
              final base = AppValidators.curp(v);
              if (base != null) return base;
              return MexicanIdHelper.validateCurpMatchesBirthDate(
                v ?? '',
                _birthDate,
              );
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: _rfcInteracted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            controller: _rfcCtrl,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [_UpperCaseTextFormatter()],
            maxLength: 13,
            onChanged: (_) {
              if (!_rfcInteracted) {
                setState(() => _rfcInteracted = true);
              }
              _saveDraft();
            },
            decoration: const InputDecoration(
              labelText: 'RFC (12 o 13 caracteres) *',
              helperText:
                  'Se autocompleta con tu CURP/datos; agrega tu homoclave (3 caracteres).',
              helperMaxLines: 2,
              counterText: '',
            ),
            validator: (v) {
              final base = AppValidators.rfc(v);
              if (base != null) return base;
              return MexicanIdHelper.validateRfcMatchesCurp(
                v ?? '',
                _curpCtrl.text,
              );
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            initialValue: _nacionalidadId,
            decoration: const InputDecoration(labelText: 'Nacionalidad *'),
            items: _nacionalidades
                .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
                .toList(),
            onChanged: (v) {
              setState(() => _nacionalidadId = v);
              _saveDraft();
            },
            validator: (v) => v == null ? 'Obligatorio' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            initialValue: _estadoCivilId,
            decoration: const InputDecoration(labelText: 'Estado civil *'),
            items: _estadosCiviles
                .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
                .toList(),
            onChanged: (v) {
              setState(() => _estadoCivilId = v);
              _saveDraft();
            },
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
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _correoCtrl,
            keyboardType: TextInputType.emailAddress,
            maxLength: 100,
            onChanged: (_) => _saveDraft(),
            decoration: const InputDecoration(
              labelText: 'Correo electrónico *',
              counterText: '',
            ),
            validator: AppValidators.email,
          ),
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _telMovilCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => _saveDraft(),
            decoration: const InputDecoration(
              labelText: 'Teléfono móvil (10 dígitos) *',
              counterText: '',
            ),
            validator: AppValidators.phone10,
          ),
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _telAltCtrl,
            keyboardType: TextInputType.phone,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => _saveDraft(),
            decoration: const InputDecoration(
              labelText: 'Teléfono alternativo (opcional)',
              counterText: '',
            ),
            validator: (v) => AppValidators.phone10(v, optional: true),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            key: ValueKey('oc_${_ocupaciones.length}_$_selectedOcupacion'),
            initialValue: _ocupaciones.contains(_selectedOcupacion)
                ? _selectedOcupacion
                : null,
            isExpanded: true,
            decoration:
                const InputDecoration(labelText: 'Ocupación / Tipo de trabajo *'),
            hint: const Text('Selecciona tu ocupación'),
            items: _ocupaciones
                .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                .toList(),
            onChanged: (v) {
              setState(() => _selectedOcupacion = v);
              _saveDraft();
            },
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Selecciona tu ocupación.' : null,
          ),
          if (_selectedOcupacion == 'Otro') ...[
            const SizedBox(height: 12),
            TextFormField(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              controller: _otraOcupacionCtrl,
              maxLength: 100,
              onChanged: (_) => _saveDraft(),
              decoration: const InputDecoration(
                labelText: 'Especifica tu ocupación *',
                counterText: '',
              ),
              validator: (v) => AppValidators.requiredText(
                v,
                'La ocupación',
                min: 2,
                max: 100,
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _empresaCtrl,
            maxLength: 250,
            onChanged: (_) => _saveDraft(),
            decoration: const InputDecoration(
              labelText: 'Empresa o institución *',
              counterText: '',
            ),
            validator: (v) =>
                AppValidators.requiredText(v, 'La empresa', max: 250),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            key: ValueKey('sal_${_rangosSueldo.length}_$_salaryRangeId'),
            initialValue:
                _rangosSueldo.any((r) => r.id == _salaryRangeId)
                    ? _salaryRangeId
                    : null,
            isExpanded: true,
            decoration:
                const InputDecoration(labelText: 'Rango de sueldo mensual (MXN) *'),
            hint: const Text('Selecciona tu rango salarial'),
            items: _rangosSueldo
                .map(
                  (r) => DropdownMenuItem(
                    value: r.id,
                    child: Text(r.etiqueta),
                  ),
                )
                .toList(),
            onChanged: (v) {
              setState(() => _salaryRangeId = v);
              _saveDraft();
            },
            validator: (v) =>
                v == null ? 'Selecciona tu rango de sueldo.' : null,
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
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _cpCtrl,
            keyboardType: TextInputType.number,
            maxLength: 5,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: _lookupPostalCode,
            decoration: InputDecoration(
              labelText: 'Código postal (5 dígitos) *',
              helperText:
                  'Al ingresar 5 dígitos se completan estado, municipio y colonias.',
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
            autovalidateMode: AutovalidateMode.onUserInteraction,
            key: ValueKey('${_lastQueriedCp ?? ''}_${colonias.length}'),
            initialValue:
                colonias.contains(_coloniaNombre) ? _coloniaNombre : null,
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
                : (v) {
                    setState(() => _coloniaNombre = v);
                    _saveDraft();
                  },
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Selecciona una colonia.' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: _calleCtrl,
            maxLength: 100,
            onChanged: (_) => _saveDraft(),
            decoration: const InputDecoration(
              labelText: 'Calle *',
              counterText: '',
            ),
            validator: (v) =>
                AppValidators.requiredText(v, 'La calle', max: 100),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _noExtCtrl,
                  maxLength: 10,
                  onChanged: (_) => _saveDraft(),
                  decoration: const InputDecoration(
                    labelText: 'No. exterior *',
                    counterText: '',
                  ),
                  validator: (v) =>
                      AppValidators.requiredText(v, 'No. exterior', max: 10),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _noIntCtrl,
                  maxLength: 10,
                  onChanged: (_) => _saveDraft(),
                  decoration: const InputDecoration(
                    labelText: 'No. interior',
                    counterText: '',
                  ),
                  validator: (v) => AppValidators.optionalMaxLength(
                    v,
                    'No. interior',
                    max: 10,
                  ),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NoPastePasswordField(
            onPasteBlocked: () => showNoPasteNotice(context),
            child: TextFormField(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              controller: _passwordCtrl,
              obscureText: _obscurePass,
              enableInteractiveSelection: false,
              contextMenuBuilder: null,
              inputFormatters: [
                NoPasteTextInputFormatter(
                  onPasteBlocked: () => showNoPasteNotice(context),
                ),
              ],
              onChanged: (_) {
                setState(() {});
                _syncWebGuard();
              },
              decoration: InputDecoration(
                labelText: 'Contraseña de acceso *',
                helperText:
                    'Mín. 8 caracteres: mayúscula, minúscula, número y símbolo. No se permite pegar.',
                helperMaxLines: 2,
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePass = !_obscurePass),
                  icon: Icon(
                    _obscurePass
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: AppValidators.strongPassword,
            ),
          ),
          const SizedBox(height: 10),
          PasswordRequirementsView(password: _passwordCtrl.text),
          const SizedBox(height: 14),
          NoPastePasswordField(
            onPasteBlocked: () => showNoPasteNotice(context),
            child: TextFormField(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              controller: _confirmPasswordCtrl,
              obscureText: _obscureConfirmPass,
              enableInteractiveSelection: false,
              contextMenuBuilder: null,
              inputFormatters: [
                NoPasteTextInputFormatter(
                  onPasteBlocked: () => showNoPasteNotice(context),
                ),
              ],
              onChanged: (_) => _syncWebGuard(),
              decoration: InputDecoration(
                labelText: 'Confirmar contraseña *',
                suffixIcon: IconButton(
                  onPressed: () => setState(
                      () => _obscureConfirmPass = !_obscureConfirmPass),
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
              child: const Icon(
                Icons.check_circle,
                color: BanorteColors.success,
                size: 36,
              ),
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
                        const Text(
                          'Cuenta asignada:',
                          style: TextStyle(color: BanorteColors.slate),
                        ),
                        Text(
                          cuenta.numeroCuenta,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Estatus:',
                          style: TextStyle(color: BanorteColors.slate),
                        ),
                        StatusBadge.fromStatus(cuenta.estatus),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () {
                setWebLeaveGuard(false);
                context.go('/login');
              },
              child: const Text('Ir a iniciar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final upper = newValue.text.toUpperCase();
    return newValue.copyWith(text: upper);
  }
}
