import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/localization_service.dart';
import '../../core/services/bill_service.dart';
import '../../core/utils/formatters.dart';
import '../../models/bill_info.dart';
import '../../models/transaction_model.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/payment_flow.dart';

const _catIcons = {
  'electricity': Icons.bolt_rounded,
  'gas': Icons.local_fire_department_rounded,
  'water': Icons.water_drop_rounded,
  'internet': Icons.wifi_rounded,
};

class BillPaymentScreen extends StatefulWidget {
  const BillPaymentScreen({super.key});
  @override
  State<BillPaymentScreen> createState() => _BillPaymentScreenState();
}

class _BillPaymentScreenState extends State<BillPaymentScreen> {
  String _cat = 'electricity';
  final _ref = TextEditingController();
  BillInfo? _bill;
  bool _notFound = false;

  @override
  void dispose() {
    _ref.dispose();
    super.dispose();
  }

  void _fetch() {
    final bill = BillService.lookup(_cat, _ref.text);
    setState(() {
      _bill = bill;
      _notFound = bill == null;
    });
  }

  void _pay() {
    final b = _bill!;
    final req = TransactionRequest(
      type: TxType.billPayment,
      amount: b.amount,
      recipientName: b.biller,
      meta: {'category': b.category, 'reference': b.reference, 'customer': b.customerName},
    );
    PaymentFlow.run(context, request: req, lines: [
      ReviewLine('bill_category', context.trr('cat_${b.category}')),
      ReviewLine('biller', b.biller),
      ReviewLine('consumer_ref', b.reference),
      ReviewLine('customer', b.customerName),
      ReviewLine('due_date', Fmt.date(b.dueDate)),
      ReviewLine('amount', Fmt.pkr(b.amount)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final samples = BillService.sampleReferences(_cat);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('pay_bills'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(context.tr('select_category'), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(children: [
              for (final c in AppConstants.billCategories)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => setState(() {
                        _cat = c;
                        _bill = null;
                        _notFound = false;
                        _ref.clear();
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: _cat == c ? AppColors.teal.withOpacity(0.15) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _cat == c ? AppColors.teal : AppColors.border, width: 2),
                        ),
                        child: Column(children: [
                          Icon(_catIcons[c], color: _cat == c ? AppColors.teal : AppColors.navy, size: 28),
                          const SizedBox(height: 6),
                          Text(context.tr('cat_$c'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 18),
            AppTextField(
              controller: _ref, label: context.tr('consumer_ref'), icon: Icons.tag_rounded,
              keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              Text('${context.tr('sample_refs')}:', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              for (final s in samples)
                ActionChip(label: Text(s, style: const TextStyle(fontSize: 12)), onPressed: () => setState(() => _ref.text = s)),
            ]),
            const SizedBox(height: 12),
            AppButton(label: context.tr('fetch_bill'), icon: Icons.search_rounded, style: AppButtonStyle.secondary, onPressed: _ref.text.trim().isEmpty ? null : _fetch),
            if (_notFound) Padding(padding: const EdgeInsets.only(top: 14), child: Text(context.tr('bill_not_found'), style: const TextStyle(color: AppColors.error))),
            if (_bill != null) ...[
              const SizedBox(height: 18),
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(_catIcons[_bill!.category], color: AppColors.teal),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_bill!.biller, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                  ]),
                  const Divider(height: 24),
                  _row(context.tr('customer'), _bill!.customerName),
                  _row(context.tr('consumer_ref'), _bill!.reference),
                  _row(context.tr('due_date'), Fmt.date(_bill!.dueDate)),
                  _row(context.tr('payable_amount'), Fmt.pkr(_bill!.amount), bold: true),
                ]),
              ),
              const SizedBox(height: 10),
              const SimulatedBanner(),
              const SizedBox(height: 14),
              AppButton(label: context.tr('review'), icon: Icons.fact_check_outlined, onPressed: _pay),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(k, style: const TextStyle(color: AppColors.textMuted))),
          Text(v, style: TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w600, fontSize: bold ? 18 : 14)),
        ]),
      );
}
