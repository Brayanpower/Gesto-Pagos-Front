import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/api_endpoints.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/entities/catalog_product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/banking_provider.dart';
import '../../providers/core_providers.dart';
import '../../providers/payment_provider.dart';

class ProductCheckoutScreen extends ConsumerStatefulWidget {
  const ProductCheckoutScreen({
    super.key,
    required this.idServicio,
    required this.idProducto,
  });

  final String idServicio;
  final String idProducto;

  @override
  ConsumerState<ProductCheckoutScreen> createState() =>
      _ProductCheckoutScreenState();
}

class _ProductCheckoutScreenState extends ConsumerState<ProductCheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _telefonoCtrl = TextEditingController();
  final _referenciaCtrl = TextEditingController();
  final _montoCtrl = TextEditingController();

  CatalogProduct? _product;
  bool _loadingProduct = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      ref.read(paymentProvider.notifier).reset();
      if (ref.read(bankingProvider).cuenta == null &&
          ref.read(authProvider).session?.isCliente == true) {
        await ref.read(bankingProvider.notifier).loadDashboard();
      }
      await _loadDetail();
    });
  }

  @override
  void dispose() {
    _telefonoCtrl.dispose();
    _referenciaCtrl.dispose();
    _montoCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loadingProduct = true;
      _loadError = null;
    });
    try {
      final product = await ref
          .read(catalogRepositoryProvider)
          .obtenerDetalleProducto(widget.idServicio, widget.idProducto);
      if (!mounted) return;
      if (product.tienePrecioFijo) {
        _montoCtrl.text = product.precioNumerico.toStringAsFixed(2);
      }
      setState(() {
        _product = product;
        _loadingProduct = false;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.message;
        _loadingProduct = false;
      });
    }
  }

  Future<void> _confirmAndPay() async {
    final product = _product;
    if (product == null || !_formKey.currentState!.validate()) return;

    final monto = double.parse(_montoCtrl.text.trim());
    final authResult = await showDialog<({String canal, String codigo})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PaymentMfaConfirmDialog(
        product: product,
        monto: monto,
        telefono: _telefonoCtrl.text.trim(),
        referencia: _referenciaCtrl.text.trim(),
        onSendEmailOtp: () =>
            ref.read(paymentProvider.notifier).solicitarOtpCorreoCompra(),
      ),
    );

    if (authResult == null || !mounted) return;

    final cuenta = ref.read(bankingProvider).cuenta;
    await ref.read(paymentProvider.notifier).executePayment(
          numeroCuenta: cuenta?.numeroCuenta,
          idServicio: int.parse(product.idServicio),
          idProducto: int.parse(product.idProducto),
          montoPago: monto,
          telefono: _telefonoCtrl.text.trim().isEmpty
              ? null
              : _telefonoCtrl.text.trim(),
          referencia: _referenciaCtrl.text.trim().isEmpty
              ? null
              : _referenciaCtrl.text.trim(),
          canalValidacion: authResult.canal,
          codigoValidacion: authResult.codigo,
        );

    if (!mounted) return;
    _showPurchaseNotificationSnackBar(ref.read(paymentProvider), product);
  }

  void _showPurchaseNotificationSnackBar(
    PaymentState outcome,
    CatalogProduct product,
  ) {
    final String text;
    final Color bgColor;
    switch (outcome.phase) {
      case PaymentOutcomePhase.success:
        text =
            'Compra aprobada (${product.nombreProducto}). Comprobante enviado a tu correo.';
        bgColor = BanorteColors.success;
      case PaymentOutcomePhase.rejected:
      case PaymentOutcomePhase.communicationError:
        text =
            'Operación rechazada (${product.nombreProducto}). Notificación enviada a tu correo.';
        bgColor = BanorteColors.danger;
      case PaymentOutcomePhase.pendingTimeout:
        text =
            'Operación en proceso de conciliación (UPC ${outcome.pendingUpc ?? ''}).';
        bgColor = BanorteColors.warning;
      case PaymentOutcomePhase.idle:
      case PaymentOutcomePhase.submitting:
        return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: bgColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showReferenceHelpDialog(String idServicio) {
    final helpUrl =
        '${AppConfig.apiBaseUrl}${ApiEndpoints.gestopagoReferenciaServicio(idServicio)}';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Guía de referencia'),
        content: SizedBox(
          width: 360,
          child: Image.network(
            helpUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Text(
              'Imagen guía no disponible para este servicio.',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final payment = ref.watch(paymentProvider);
    final isCliente = ref.watch(authProvider).session?.isCliente == true;
    final cuenta = ref.watch(bankingProvider).cuenta;

    if (_loadingProduct) {
      return const AppLoadingView(message: 'Consultando detalles del producto...');
    }
    if (_loadError != null || _product == null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: AppErrorView(
          message: _loadError ?? 'Producto no encontrado.',
          onRetry: _loadDetail,
        ),
      );
    }

    final product = _product!;
    if (payment.phase != PaymentOutcomePhase.idle &&
        payment.phase != PaymentOutcomePhase.submitting) {
      return _buildOutcomeView(payment, product);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: payment.isSubmitting ? null : () => context.go('/catalogo'),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Detalle y Checkout de Servicio',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (!isCliente) ...[
                const AppAlertBanner(
                  message:
                      'Iniciaste sesión como ROLE_ADMIN. Únicamente los usuarios ROLE_CLIENTE con cuenta de ahorro ACTIVA pueden ejecutar compras.',
                  isError: false,
                ),
                const SizedBox(height: 14),
              ] else if (cuenta != null && !cuenta.isActiva) ...[
                AppAlertBanner(
                  message:
                      'Tu cuenta de ahorro (${cuenta.numeroCuenta}) tiene estatus ${cuenta.estatus} y aún no puede operar compras.',
                  isError: true,
                ),
                const SizedBox(height: 14),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.servicio,
                                    style: const TextStyle(
                                      color: BanorteColors.crimson,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    product.nombreProducto,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(
                              label: product.tienePrecioFijo
                                  ? AppFormatters.formatMxn(product.precioNumerico)
                                  : 'MONTO LIBRE',
                              color: BanorteColors.crimson,
                              backgroundColor: BanorteColors.crimsonSoft,
                            ),
                          ],
                        ),
                        if (product.legend.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            product.legend,
                            style: const TextStyle(
                              color: BanorteColors.slate,
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        if (isCliente && cuenta != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: BanorteColors.surfaceBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: BanorteColors.cardBorder),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Cargo a cuenta ${AppFormatters.maskAccount(cuenta.numeroCuenta)}',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Disponible: ${AppFormatters.formatMxn(cuenta.saldo)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: BanorteColors.success,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (product.requiereReferencia) ...[
                          TextFormField(
                            autovalidateMode: AutovalidateMode.onUserInteraction,
                            controller: _referenciaCtrl,
                            maxLength: 100,
                            decoration: InputDecoration(
                              counterText: '',
                              labelText: product.tipoReferencia.isNotEmpty
                                  ? 'Referencia (${product.tipoReferencia}) *'
                                  : 'Referencia o número de contrato *',
                              prefixIcon: const Icon(Icons.qr_code_scanner),
                              suffixIcon: product.tieneAyudaImagen
                                  ? IconButton(
                                      tooltip: 'Ver guía de referencia',
                                      onPressed: () =>
                                          _showReferenceHelpDialog(product.idServicio),
                                      icon: const Icon(Icons.help_outline),
                                    )
                                  : null,
                            ),
                            validator: (v) => AppValidators.reference(v, required: true),
                          ),
                          const SizedBox(height: 14),
                        ],
                        TextFormField(
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          controller: _telefonoCtrl,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(
                            labelText: product.requiereReferencia
                                ? 'Teléfono de contacto (opcional, 10 dígitos)'
                                : 'Número telefónico destino (10 dígitos) *',
                            counterText: '',
                            prefixIcon: const Icon(Icons.phone_android),
                          ),
                          validator: (v) => AppValidators.phone10(
                            v,
                            optional: product.requiereReferencia,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          controller: _montoCtrl,
                          readOnly: product.tienePrecioFijo,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: product.tienePrecioFijo
                              ? null
                              : [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                          decoration: InputDecoration(
                            labelText: 'Monto a pagar (MXN) *',
                            prefixText: '\$ ',
                            helperText: product.tienePrecioFijo
                                ? 'Precio autorizado fijo del catálogo.'
                                : 'Monto abierto permitido de \$1.00 a \$50,000.00.',
                          ),
                          validator: (v) => AppValidators.amount(
                            v,
                            min: 1.0,
                            max: 50000.0,
                            maxIntegerDigits: 10,
                          ),
                        ),
                        const SizedBox(height: 22),
                        ElevatedButton(
                          onPressed: (!isCliente ||
                                  (cuenta != null && !cuenta.isActiva) ||
                                  payment.isSubmitting)
                              ? null
                              : _confirmAndPay,
                          child: payment.isSubmitting
                              ? const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Text('Procesando operación segura...'),
                                  ],
                                )
                              : const Text('Continuar al pago'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOutcomeView(PaymentState payment, CatalogProduct product) {
    final isSuccess = payment.phase == PaymentOutcomePhase.success;
    final isPending = payment.phase == PaymentOutcomePhase.pendingTimeout;
    final result = payment.result;

    final IconData icon;
    final Color color;
    final Color bg;
    final String title;

    switch (payment.phase) {
      case PaymentOutcomePhase.success:
        icon = Icons.check_circle;
        color = BanorteColors.success;
        bg = BanorteColors.successSoft;
        title = '¡Compra exitosa!';
      case PaymentOutcomePhase.rejected:
        icon = Icons.cancel;
        color = BanorteColors.danger;
        bg = BanorteColors.dangerSoft;
        title = 'Operación rechazada';
      case PaymentOutcomePhase.pendingTimeout:
        icon = Icons.schedule;
        color = BanorteColors.warning;
        bg = BanorteColors.warningSoft;
        title = 'Operación pendiente de conciliación';
      case PaymentOutcomePhase.communicationError:
        icon = Icons.cancel;
        color = BanorteColors.danger;
        bg = BanorteColors.dangerSoft;
        title = 'Operación rechazada';
      case PaymentOutcomePhase.idle:
      case PaymentOutcomePhase.submitting:
        icon = Icons.info;
        color = BanorteColors.info;
        bg = BanorteColors.infoSoft;
        title = '';
    }

    final isRejectedOutcome = payment.phase == PaymentOutcomePhase.rejected ||
        payment.phase == PaymentOutcomePhase.communicationError;
    final rawMessage = payment.message?.trim();
    final String? displayMessage;
    if (rawMessage == null || rawMessage.isEmpty) {
      displayMessage = null;
    } else if (isRejectedOutcome) {
      final lower = rawMessage.toLowerCase();
      final isTechnicalOrGeneric = lower == 'operación rechazada' ||
          lower == 'operacion rechazada' ||
          rawMessage.contains('{') ||
          lower.contains('proveedor') ||
          lower.contains('rechazada') ||
          lower.contains('error inesperado') ||
          lower.contains('tiempo de espera') ||
          lower.contains('servidor');
      displayMessage = isTechnicalOrGeneric ? null : rawMessage;
    } else {
      displayMessage = rawMessage;
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                      child: Icon(icon, color: color, size: 38),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                  if (displayMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      displayMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: BanorteColors.slate, fontSize: 13.5),
                    ),
                  ],
                  if (result != null || payment.pendingUpc != null) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: BanorteColors.surfaceBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: BanorteColors.cardBorder),
                      ),
                      child: Column(
                        children: [
                          _rowDetail('Producto', product.nombreProducto),
                          _rowDetail('Folio UPC', result?.upc ?? payment.pendingUpc ?? '—'),
                          if (result != null) ...[
                            _rowDetail('Monto', AppFormatters.formatMxn(result.monto)),
                            if (result.numAutorizacion != null)
                              _rowDetail('Autorización', result.numAutorizacion!),
                            if (result.folioProveedor != null)
                              _rowDetail('Folio proveedor', result.folioProveedor!),
                            if (result.saldoDisponible != null)
                              _rowDetail(
                                'Saldo actual',
                                AppFormatters.formatMxn(result.saldoDisponible),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (isPending && (payment.pendingUpc?.isNotEmpty ?? false)) ...[
                    ElevatedButton.icon(
                      onPressed: () => ref
                          .read(paymentProvider.notifier)
                          .conciliarPendiente(payment.pendingUpc!),
                      icon: const Icon(Icons.sync),
                      label: const Text('Verificar / conciliar estado real'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (isSuccess)
                    ElevatedButton(
                      onPressed: () => context.go('/historial'),
                      child: const Text('Ver comprobante en historial'),
                    )
                  else ...[
                    if (isRejectedOutcome) ...[
                      ElevatedButton(
                        onPressed: () => context.go('/historial'),
                        child: const Text('Ver en historial'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton(
                      onPressed: () => ref.read(paymentProvider.notifier).reset(),
                      child: const Text('Volver al formulario'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => context.go('/catalogo'),
                    child: const Text('Explorar más servicios'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rowDetail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: BanorteColors.slate, fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentMfaConfirmDialog extends StatefulWidget {
  const _PaymentMfaConfirmDialog({
    required this.product,
    required this.monto,
    required this.telefono,
    required this.referencia,
    required this.onSendEmailOtp,
  });

  final CatalogProduct product;
  final double monto;
  final String telefono;
  final String referencia;
  final Future<String> Function() onSendEmailOtp;

  @override
  State<_PaymentMfaConfirmDialog> createState() =>
      _PaymentMfaConfirmDialogState();
}

class _PaymentMfaConfirmDialogState extends State<_PaymentMfaConfirmDialog> {
  final _dialogFormKey = GlobalKey<FormState>();
  final _otpCtrl = TextEditingController();

  String _canal = 'TOTP';
  bool _sendingOtp = false;
  int _cooldown = 0;
  Timer? _cooldownTimer;
  String? _statusMsg;
  bool _statusIsError = false;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _sendEmailCode() async {
    if (_sendingOtp || _cooldown > 0) return;
    setState(() {
      _sendingOtp = true;
      _statusMsg = null;
      _statusIsError = false;
    });
    try {
      final msg = await widget.onSendEmailOtp();
      if (!mounted) return;
      setState(() {
        _sendingOtp = false;
        _statusMsg = msg;
        _statusIsError = false;
      });
      _startCooldown();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sendingOtp = false;
        _statusMsg = e.toString();
        _statusIsError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Autorizar operación'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _dialogFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${widget.product.servicio} · ${widget.product.nombreProducto}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Monto a cargar: ${AppFormatters.formatMxn(widget.monto)}',
                  style: const TextStyle(
                    color: BanorteColors.crimson,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                if (widget.telefono.isNotEmpty)
                  Text('Teléfono: ${widget.telefono}',
                      style: const TextStyle(fontSize: 13)),
                if (widget.referencia.isNotEmpty)
                  Text('Referencia: ${widget.referencia}',
                      style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 14),
                const Text(
                  'Método de verificación (2FA)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'TOTP',
                      icon: Icon(Icons.qr_code_2, size: 17),
                      label: Text('Google Auth'),
                    ),
                    ButtonSegment(
                      value: 'EMAIL',
                      icon: Icon(Icons.mark_email_read_outlined, size: 17),
                      label: Text('Correo OTP'),
                    ),
                  ],
                  selected: {_canal},
                  onSelectionChanged: (sel) {
                    setState(() {
                      _canal = sel.first;
                      _statusMsg = null;
                    });
                  },
                ),
                if (_canal == 'EMAIL') ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed:
                        (_sendingOtp || _cooldown > 0) ? null : _sendEmailCode,
                    icon: _sendingOtp
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_outlined, size: 18),
                    label: Text(
                      _cooldown > 0
                          ? 'Reenviar en ${_cooldown}s'
                          : 'Enviar código a mi correo',
                    ),
                  ),
                ],
                if (_statusMsg != null) ...[
                  const SizedBox(height: 8),
                  AppAlertBanner(
                    message: _statusMsg!,
                    isError: _statusIsError,
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  controller: _otpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: _canal == 'EMAIL'
                        ? 'Código recibido por correo (6 dígitos) *'
                        : 'Código de Google Authenticator (6 dígitos) *',
                    counterText: '',
                    prefixIcon: const Icon(Icons.verified_user_outlined),
                  ),
                  validator: (v) => AppValidators.otp6(v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_dialogFormKey.currentState!.validate()) {
              Navigator.of(context).pop(
                (canal: _canal, codigo: _otpCtrl.text.trim()),
              );
            }
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(150, 44)),
          child: const Text('Confirmar y pagar'),
        ),
      ],
    );
  }
}
