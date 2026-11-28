import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/exceptions.dart';
import '../../core/utils/formatters.dart';
import '../../models/transaction_model.dart';
import '../../providers/data_provider.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'pin_entry.dart';

class ReviewLine {
  final String labelKey;
  final String value;
  const ReviewLine(this.labelKey, this.value);
}

/// Review -> explicit confirmation -> PIN -> TransactionService -> receipt.
class PaymentFlow {
  static Future<void> run(BuildContext context, {required TransactionRequest request, required List<ReviewLine> lines}) async {
    final data = context.read<DataProvider>();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => _ReviewSheet(request: request, lines: lines),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await PinDialog.show(context, (pin) => data.executeTransaction(request, pin));
    if (!context.mounted) return;
    if (result is TransactionModel) {
      context.pushReplacement('/transaction/${result.id}', extra: true);
    } else if (result is AppException) {
      showAppSnack(context, result.key, params: result.params);
    }
  }
}

class _ReviewSheet extends StatelessWidget {
  const _ReviewSheet({required this.request, required this.lines});
  final TransactionRequest request;
  final List<ReviewLine> lines;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 44, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 16),
          Text(context.tr('review_payment'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          const SimulatedBanner(),
          const SizedBox(height: 14),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(child: Text(context.tr(l.labelKey), style: const TextStyle(color: AppColors.textMuted))),
                Flexible(child: Text(l.value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600))),
              ]),
            ),
          const Divider(height: 24),
          Row(children: [
            Expanded(child: Text(context.tr('total'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
            Text(Fmt.pkr(request.amount), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
          ]),
          const SizedBox(height: 18),
          AppButton(label: context.tr('confirm_and_pin'), icon: Icons.lock_outline, style: AppButtonStyle.secondary, onPressed: () => Navigator.pop(context, true)),
          const SizedBox(height: 10),
          AppButton(label: context.tr('cancel'), style: AppButtonStyle.outlined, onPressed: () => Navigator.pop(context, false)),
        ]),
      ),
    );
  }
}
