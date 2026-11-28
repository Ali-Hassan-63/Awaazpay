import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/awaaz_logo.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final faqs = [for (var i = 1; i <= 5; i++) (context.tr('faq_q$i'), context.tr('faq_a$i'))];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('help_support'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Text(context.tr('voice_examples'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final k in ['ex_1', 'ex_2', 'ex_3', 'ex_4', 'ex_5'])
                Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
                  const Icon(Icons.mic_none_rounded, size: 18, color: AppColors.teal),
                  const SizedBox(width: 8),
                  Expanded(child: Text(context.tr(k))),
                ])),
            ]),
          ),
          const SizedBox(height: 20),
          Text(context.tr('faq'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 8),
          for (final f in faqs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: EdgeInsets.zero,
                child: ExpansionTile(
                  shape: const Border(),
                  title: Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(f.$2)],
                ),
              ),
            ),
          const SizedBox(height: 12),
          AppCard(child: Text(context.tr('support_contact'))),
        ]),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('about'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const Center(child: AwaazLogo(size: 96)),
          const SizedBox(height: 16),
          const Center(child: Text('AwaazPay', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
          const Center(child: Text('v1.0.0', style: TextStyle(color: AppColors.textMuted))),
          const SizedBox(height: 20),
          Text(context.tr('about_body'), style: const TextStyle(height: 1.5)),
          const SizedBox(height: 16),
          const SimulatedBanner(),
        ]),
      ),
    );
  }
}
