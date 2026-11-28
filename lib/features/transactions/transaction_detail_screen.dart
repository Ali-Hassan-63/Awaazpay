import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/formatters.dart';
import '../../models/transaction_model.dart';
import '../../providers/data_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';

class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({super.key, required this.id, this.justPaid = false});
  final String id;
  final bool justPaid;

  String _receiptText(BuildContext context, TransactionModel t) => [
        'AwaazPay - ${context.trr('receipt')} (${context.trr('simulated_short')})',
        '${context.trr('txn_id')}: ${t.id}',
        '${context.trr('reference')}: ${t.reference}',
        '${context.trr('type')}: ${context.trr(t.type.labelKey)}',
        '${context.trr('recipient')}: ${t.recipientName}',
        '${context.trr('amount')}: ${Fmt.pkr(t.amount)}',
        '${context.trr('date')}: ${Fmt.date(t.timestamp)} ${Fmt.time(t.timestamp)}',
        '${context.trr('status')}: ${context.trr(t.status.labelKey)}',
      ].join('\n');

  @override
  Widget build(BuildContext context) {
    final t = context.watch<DataProvider>().byId(id);
    if (t == null) {
      return Scaffold(appBar: AppBar(title: Text(context.tr('receipt'))), body: Center(child: EmptyState(icon: Icons.search_off, message: context.tr('not_found'))));
    }
    final c = StatusChip.color(t.status);
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: 4, child: Text(context.tr(k), style: const TextStyle(color: AppColors.textMuted))),
            Expanded(flex: 6, child: SelectableText(v, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
        );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(justPaid ? 'payment_done' : 'receipt')),
        automaticallyImplyLeading: !justPaid,
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: Container(
              width: 84, height: 84,
              decoration: BoxDecoration(color: c.withOpacity(0.15), shape: BoxShape.circle),
              child: Icon(t.status == TxStatus.successful ? Icons.check_rounded : t.status == TxStatus.pending ? Icons.schedule_rounded : Icons.close_rounded, color: c, size: 48),
            ),
          ),
          const SizedBox(height: 14),
          Center(child: Text(Fmt.pkr(t.amount), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800))),
          const SizedBox(height: 6),
          Center(child: StatusChip(status: t.status)),
          const SizedBox(height: 20),
          const SimulatedBanner(),
          const SizedBox(height: 16),
          AppCard(
            child: Column(children: [
              row('txn_id', t.id),
              row('reference', t.reference),
              row('type', context.tr(t.type.labelKey)),
              row('recipient', t.recipientName),
              if (t.recipientPhone != null && t.recipientPhone!.isNotEmpty) row('phone', t.recipientPhone!),
              if (t.meta['category'] != null) row('bill_category', context.tr('cat_${t.meta['category']}')),
              if (t.meta['reference'] != null) row('consumer_ref', t.meta['reference']!),
              if (t.meta['network'] != null) row('network', context.tr('net_${t.meta['network']}')),
              if (t.description != null && t.description!.isNotEmpty) row('description', t.description!),
              row('date', Fmt.date(t.timestamp)),
              row('time', Fmt.time(t.timestamp)),
              row('status', context.tr(t.status.labelKey)),
            ]),
          ),
          const SizedBox(height: 20),
          AppButton(
            label: context.tr('copy_receipt'),
            icon: Icons.copy_rounded,
            style: AppButtonStyle.outlined,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _receiptText(context, t)));
              if (context.mounted) showAppSnack(context, 'receipt_copied', error: false);
            },
          ),
          if (justPaid) ...[
            const SizedBox(height: 12),
            AppButton(label: context.tr('done'), style: AppButtonStyle.secondary, onPressed: () => context.go('/home')),
          ],
        ]),
      ),
    );
  }
}
