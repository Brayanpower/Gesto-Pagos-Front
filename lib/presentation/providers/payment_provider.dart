import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/entities/transaction_record.dart';
import 'banking_provider.dart';
import 'core_providers.dart';
import 'history_provider.dart';

enum PaymentOutcomePhase {
  idle,
  submitting,
  success,
  rejected,
  pendingTimeout,
  communicationError,
}

class PaymentState {
  const PaymentState({
    this.phase = PaymentOutcomePhase.idle,
    this.currentIdempotencyKey,
    this.result,
    this.pendingUpc,
    this.message,
  });

  final PaymentOutcomePhase phase;
  final String? currentIdempotencyKey;
  final ServicePaymentResult? result;
  final String? pendingUpc;
  final String? message;

  bool get isSubmitting => phase == PaymentOutcomePhase.submitting;
}

class PaymentNotifier extends Notifier<PaymentState> {
  static const Uuid _uuid = Uuid();

  @override
  PaymentState build() => const PaymentState();

  void reset() {
    state = const PaymentState();
  }

  Future<String> solicitarOtpCorreoCompra() {
    return ref.read(paymentRepositoryProvider).solicitarOtpCorreoCompra();
  }

  Future<void> executePayment({
    String? numeroCuenta,
    required int idServicio,
    required int idProducto,
    required double montoPago,
    String? telefono,
    String? referencia,
    String? explicitIdempotencyKey,
    String? canalValidacion,
    String? codigoValidacion,
  }) async {
    if (state.isSubmitting) return;

    final idempotencyKey = explicitIdempotencyKey ?? _uuid.v4();
    state = PaymentState(
      phase: PaymentOutcomePhase.submitting,
      currentIdempotencyKey: idempotencyKey,
    );

    try {
      final result = await ref.read(paymentRepositoryProvider).realizarPago(
            ServicePaymentInput(
              numeroCuenta: numeroCuenta,
              idServicio: idServicio,
              idProducto: idProducto,
              montoPago: montoPago,
              telefono: telefono,
              referencia: referencia,
              claveIdempotencia: idempotencyKey,
              canalValidacion: canalValidacion,
              codigoValidacion: codigoValidacion,
            ),
          );

      await ref.read(bankingProvider.notifier).refreshBalance();
      await ref.read(historyProvider.notifier).loadHistory(page: 0);
      state = PaymentState(
        phase: PaymentOutcomePhase.success,
        currentIdempotencyKey: idempotencyKey,
        result: result,
        message: result.mensaje ?? 'Compra realizada exitosamente.',
      );
    } on PaymentTimeoutException catch (e) {
      await ref.read(bankingProvider.notifier).refreshBalance();
      await ref.read(historyProvider.notifier).loadHistory(page: 0);
      state = PaymentState(
        phase: PaymentOutcomePhase.pendingTimeout,
        currentIdempotencyKey: idempotencyKey,
        pendingUpc: e.upc,
        message: e.message,
      );
    } on BusinessException catch (e) {
      await ref.read(bankingProvider.notifier).refreshBalance();
      await ref.read(historyProvider.notifier).loadHistory(page: 0);
      state = PaymentState(
        phase: PaymentOutcomePhase.rejected,
        currentIdempotencyKey: idempotencyKey,
        message: e.message,
      );
    } on ValidationException catch (e) {
      state = PaymentState(
        phase: PaymentOutcomePhase.rejected,
        currentIdempotencyKey: idempotencyKey,
        message: e.fieldErrors.values.isNotEmpty ? e.fieldErrors.values.first : e.message,
      );
    } on AppException catch (e) {
      await ref.read(bankingProvider.notifier).refreshBalance();
      await ref.read(historyProvider.notifier).loadHistory(page: 0);
      state = PaymentState(
        phase: PaymentOutcomePhase.communicationError,
        currentIdempotencyKey: idempotencyKey,
        message: e.message,
      );
    } catch (_) {
      state = PaymentState(
        phase: PaymentOutcomePhase.communicationError,
        currentIdempotencyKey: idempotencyKey,
        message: 'Error inesperado de comunicación al procesar el pago.',
      );
    }
  }

  Future<void> conciliarPendiente(String upc) async {
    if (state.isSubmitting) return;
    final key = state.currentIdempotencyKey;
    state = PaymentState(
      phase: PaymentOutcomePhase.submitting,
      currentIdempotencyKey: key,
      pendingUpc: upc,
    );

    try {
      final result = await ref.read(paymentRepositoryProvider).conciliarPorUpc(upc);
      await ref.read(bankingProvider.notifier).refreshBalance();

      final status = result.estatus.toUpperCase();
      if (status == 'EXITOSA') {
        state = PaymentState(
          phase: PaymentOutcomePhase.success,
          currentIdempotencyKey: key,
          result: result,
          message: 'Transacción confirmada como EXITOSA tras conciliar.',
        );
      } else if (status == 'REVERSADA' || status == 'RECHAZADA') {
        state = PaymentState(
          phase: PaymentOutcomePhase.rejected,
          currentIdempotencyKey: key,
          result: result,
          message: result.mensaje ?? 'La operación no fue aplicada; el saldo fue restituido.',
        );
      } else {
        state = PaymentState(
          phase: PaymentOutcomePhase.pendingTimeout,
          currentIdempotencyKey: key,
          pendingUpc: result.upc.isNotEmpty ? result.upc : upc,
          result: result,
          message: 'La operación continúa en proceso de conciliación ($status).',
        );
      }
    } on AppException catch (e) {
      state = PaymentState(
        phase: PaymentOutcomePhase.pendingTimeout,
        currentIdempotencyKey: key,
        pendingUpc: upc,
        message: e.message,
      );
    }
  }
}

final paymentProvider = NotifierProvider<PaymentNotifier, PaymentState>(
  PaymentNotifier.new,
);
