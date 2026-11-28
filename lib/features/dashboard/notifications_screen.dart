import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/formatters.dart';
import '../../providers/data_provider.dart';
import '../../shared/widgets/app_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<DataProvider>().markNotificationsSeen());
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<DataProvider>().notifications;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('notifications'))),
      body: list.isEmpty
          ? Center(child: EmptyState(icon: Icons.notifications_none_rounded, message: context.tr('no_notifications')))
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = list[i];
                return AppCard(
                  child: Row(children: [
                    const CircleAvatar(backgroundColor: Color(0x1F00A89D), child: Icon(Icons.notifications_rounded, color: AppColors.teal)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(n.body, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(Fmt.dateTime(n.time), style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
                      ]),
                    ),
                  ]),
                );
              },
            ),
    );
  }
}
