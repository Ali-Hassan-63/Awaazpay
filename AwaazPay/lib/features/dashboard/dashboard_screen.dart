import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';
import '../../providers/voice_provider.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/mic_button.dart';
import '../../shared/widgets/tx_tile.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final data = context.watch<DataProvider>();
    final voice = context.read<VoiceProvider>();
    final user = auth.user;
    final photo = auth.photoPath;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: data.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(children: [
                AvatarCircle(
                  name: user?.name ?? '',
                  size: 50,
                  image: (photo != null && File(photo).existsSync()) ? FileImage(File(photo)) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(context.tr('hello_user', {'name': user?.firstName ?? ''}), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(context.tr('dash_subtitle'), style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ]),
                ),
                IconButton(
                  tooltip: context.tr('notifications'),
                  onPressed: () => context.push('/notifications'),
                  icon: Badge(
                    isLabelVisible: data.unreadNotifications > 0,
                    label: Text('${data.unreadNotifications}'),
                    child: const Icon(Icons.notifications_none_rounded, size: 28),
                  ),
                ),
              ]),
              if (auth.isDemo) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.science_outlined, size: 18, color: AppColors.warning),
                    const SizedBox(width: 8),
                    Expanded(child: Text(context.tr('demo_banner'), style: const TextStyle(fontSize: 12.5))),
                  ]),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(colors: [AppColors.navy, Color(0xFF1F4A7A), AppColors.teal], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  boxShadow: [BoxShadow(color: AppColors.navy.withOpacity(0.3), blurRadius: 24, offset: const Offset(0, 10))],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(context.tr('wallet_balance'), style: const TextStyle(color: Colors.white70)),
                    const Spacer(),
                    IconButton(
                      tooltip: context.tr(data.balanceHidden ? 'show_balance' : 'hide_balance'),
                      onPressed: data.toggleBalance,
                      icon: Icon(data.balanceHidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white),
                    ),
                  ]),
                  Semantics(
                    label: data.balanceHidden ? context.tr('balance_hidden') : Fmt.pkr(data.balance),
                    child: Text(
                      data.balanceHidden ? 'PKR ••••••' : Fmt.pkr(data.balance),
                      style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(context.tr('simulated_wallet'), style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ]),
              ),
              const SizedBox(height: 18),
              Row(children: [
                _Quick(icon: Icons.send_rounded, label: context.tr('send_money'), onTap: () => context.push('/send-money')),
                _Quick(icon: Icons.receipt_long_rounded, label: context.tr('pay_bills'), onTap: () => context.push('/bills')),
                _Quick(icon: Icons.phone_android_rounded, label: context.tr('recharge'), onTap: () => context.push('/recharge')),
                _Quick(icon: Icons.history_rounded, label: context.tr('nav_transactions'), onTap: () => context.go('/transactions')),
              ]),
              const SizedBox(height: 20),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(context.tr('voice_assistant'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(context.tr('tap_to_speak'), style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(context.tr('ex_1'), style: const TextStyle(color: AppColors.teal, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                  MicButton(
                    state: AssistantState.idle,
                    size: 72,
                    semanticLabel: context.tr('voice_assistant'),
                    onPressed: () {
                      context.go('/voice');
                      voice.startListening();
                    },
                  ),
                ]),
              ),
              if (data.recentRecipients.isNotEmpty) ...[
                SectionHeader(title: context.tr('recent_recipients')),
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: data.recentRecipients.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (_, i) {
                      final r = data.recentRecipients[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => context.push('/send-money', extra: r),
                        child: SizedBox(
                          width: 64,
                          child: Column(children: [
                            AvatarCircle(name: r.name, size: 56),
                            const SizedBox(height: 6),
                            Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          ]),
                        ),
                      );
                    },
                  ),
                ),
              ],
              SectionHeader(title: context.tr('recent_transactions'), actionLabel: context.tr('see_all'), onAction: () => context.go('/transactions')),
              if (data.recentTransactions.isEmpty)
                EmptyState(icon: Icons.receipt_long_outlined, message: context.tr('no_transactions'))
              else
                ...data.recentTransactions.map((t) => TxTile(tx: t)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          button: true,
          label: label,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: AppColors.navy.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 4))]),
                  child: Icon(icon, color: AppColors.teal, size: 28),
                ),
                const SizedBox(height: 8),
                Text(label, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
      );
}
