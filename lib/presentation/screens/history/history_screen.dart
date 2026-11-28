import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/banorte_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../domain/entities/transaction_record.dart';
import '../../providers/history_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(historyProvider.notifier).loadHistory(page: 0));
  }

  Future<void> _pickDateRange(HistoryState history) async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: now,
      initialDateRange: (history.fechaInicio != null && history.fechaFin != null)
          ? DateTimeRange(start: history.fechaInicio!, end: history.fechaFin!)
          : null,
    );
    if (range != null) {
      ref.read(historyProvider.notifier).setDateRange(range.start, range.end);
    }
  }

  void _showDetailModal(PurchaseHistoryItem item) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.receipt_long, color: BanorteColors.crimson),
            SizedBox(width: 8),
            Expanded(child: Text('Detalle de operación')),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow('Folio UPC', item.upc),
              _detailRow('Servicio', item.nombreServicio),
              _detailRow('Producto', item.nombreProducto),
              _detailRow('Importe', AppFormatters.formatMxn(item.monto)),
              _detailRow('Cuenta', AppFormatters.maskAccount(item.numeroCuenta)),
              if (item.telefono != null && item.telefono!.isNotEmpty)
                _detailRow('Teléfono', item.telefono!),
              if (item.referencia != null && item.referencia!.isNotEmpty)
                _detailRow('Referencia', item.referencia!),
              if (item.numAutorizacion != null)
                _detailRow('Autorización', item.numAutorizacion!),
              if (item.folioProveedor != null)
                _detailRow('Folio proveedor', item.folioProveedor!),
              if (item.saldoAnterior != null)
                _detailRow('Saldo anterior', AppFormatters.formatMxn(item.saldoAnterior)),
              if (item.saldoPosterior != null)
                _detailRow('Saldo posterior', AppFormatters.formatMxn(item.saldoPosterior)),
              _detailRow('Fecha y hora', AppFormatters.formatDateTime(item.fechaOperacion)),
              _detailRow('Estatus', item.estatus),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(minimumSize: const Size(120, 44)),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: BanorteColors.slate, fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Historial de Compras',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '${history.totalElements} movimiento(s)',
                style: const TextStyle(color: BanorteColors.slate, fontSize: 13.5),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    label: const Text('Solo exitosas'),
                    selected: history.onlySuccessful,
                    onSelected: (v) =>
                        ref.read(historyProvider.notifier).toggleOnlySuccessful(v),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _pickDateRange(history),
                    icon: const Icon(Icons.date_range, size: 18),
                    label: Text(
                      (history.fechaInicio != null && history.fechaFin != null)
                          ? '${history.fechaInicio!.day}/${history.fechaInicio!.month} - ${history.fechaFin!.day}/${history.fechaFin!.month}'
                          : 'Filtrar por fecha',
                    ),
                  ),
                  if (history.fechaInicio != null)
                    TextButton(
                      onPressed: () =>
                          ref.read(historyProvider.notifier).setDateRange(null, null),
                      child: const Text('Limpiar fechas'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(child: _buildList(history)),
              if (history.totalPages > 1) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: (!history.isLoading && history.page > 0)
                          ? () => ref
                              .read(historyProvider.notifier)
                              .loadHistory(page: history.page - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('Anterior'),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'Página ${history.page + 1} de ${history.totalPages}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 16),
                    OutlinedButton.icon(
                      onPressed: (!history.isLoading &&
                              history.page + 1 < history.totalPages)
                          ? () => ref
                              .read(historyProvider.notifier)
                              .loadHistory(page: history.page + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Siguiente'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(HistoryState history) {
    if (history.isLoading && history.items.isEmpty) {
      return const AppLoadingView(message: 'Consultando tu historial...');
    }
    if (history.errorMessage != null && history.items.isEmpty) {
      return AppErrorView(
        message: history.errorMessage!,
        onRetry: () =>
            ref.read(historyProvider.notifier).loadHistory(page: history.page),
      );
    }
    if (history.items.isEmpty) {
      return const AppEmptyView(
        icon: Icons.receipt_long_outlined,
        title: 'No hay compras para mostrar',
        subtitle: 'Tus operaciones aparecerán aquí con su referencia, estatus y comprobante.',
      );
    }

    return Card(
      child: ListView.separated(
        itemCount: history.items.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (ctx, idx) {
          final item = history.items[idx];
          return InkWell(
            onTap: () => _showDetailModal(item),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: BanorteColors.crimsonSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.receipt, color: BanorteColors.crimson),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${item.nombreProducto} (${item.nombreServicio})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ref/UPC: ${item.upc} · ${AppFormatters.formatDateTime(item.fechaOperacion)}',
                          style: const TextStyle(color: BanorteColors.mutedText, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppFormatters.formatMxn(item.monto),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      StatusBadge.fromStatus(item.estatus, compact: true),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
