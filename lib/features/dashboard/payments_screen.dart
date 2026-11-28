import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../shared/widgets/app_card.dart';

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, Color color, String title, String sub, String route) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: AppCard(
            onTap: () => context.push(route),
            child: Row(children: [
              Container(width: 56, height: 56, decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(18)), child: Icon(icon, color: color, size: 30)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(sub, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav_payments'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const SimulatedBanner(),
          const SizedBox(height: 18),
          item(Icons.send_rounded, AppColors.navy, context.tr('send_money'), context.tr('send_money_sub'), '/send-money'),
          item(Icons.receipt_long_rounded, AppColors.warning, context.tr('pay_bills'), context.tr('pay_bills_sub'), '/bills'),
          item(Icons.phone_android_rounded, AppColors.teal, context.tr('recharge'), context.tr('recharge_sub'), '/recharge'),
        ]),
      ),
    );
  }
}
