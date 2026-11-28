import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/formatters.dart';
import '../../models/transaction_model.dart';
import 'app_card.dart';

IconData txIcon(TxType t) => switch (t) {
      TxType.sendMoney => Icons.north_east_rounded,
      TxType.billPayment => Icons.receipt_long_rounded,
      TxType.mobileRecharge => Icons.phone_android_rounded,
    };

Color txColor(TxType t) => switch (t) {
      TxType.sendMoney => AppColors.navy,
      TxType.billPayment => AppColors.warning,
      TxType.mobileRecharge => AppColors.teal,
    };

class TxTile extends StatelessWidget {
  const TxTile({super.key, required this.tx});
  final TransactionModel tx;

  @override
  Widget build(BuildContext context) {
    final c = txColor(tx.type);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => context.push('/transaction/${tx.id}'),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: c.withOpacity(0.12), shape: BoxShape.circle),
            child: Icon(txIcon(tx.type), color: c),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tx.recipientName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 2),
              Text('${context.tr(tx.type.labelKey)} · ${Fmt.date(tx.timestamp)}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('- ${Fmt.pkr(tx.amount)}', style: TextStyle(fontWeight: FontWeight.w700, color: tx.status == TxStatus.failed ? AppColors.textMuted : AppColors.navy)),
            const SizedBox(height: 4),
            StatusChip(status: tx.status),
          ]),
        ]),
      ),
    );
  }
}
