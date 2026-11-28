import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_provider.dart';
import '../../providers/settings_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _key = TextEditingController(text: context.read<SettingsProvider>().geminiKey);

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Widget _section(String title, List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.teal))),
        AppCard(padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12), child: Column(children: children)),
      ]);

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final geminiActive = s.geminiKey.isNotEmpty || const String.fromEnvironment('GEMINI_API_KEY').isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 30), children: [
          _section(context.tr('language'), [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: SegmentedButton<String>(
                segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'ur', label: Text('اردو'))],
                selected: {s.language},
                onSelectionChanged: (v) => s.setLanguage(v.first),
              ),
            ),
          ]),
          _section(context.tr('accessibility'), [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('text_size')),
                const SizedBox(height: 8),
                SegmentedButton<double>(
                  segments: [
                    ButtonSegment(value: 1.0, label: Text(context.tr('size_normal'))),
                    ButtonSegment(value: 1.25, label: Text(context.tr('size_large'))),
                    ButtonSegment(value: 1.5, label: Text(context.tr('size_xl'))),
                  ],
                  selected: {s.textScale},
                  onSelectionChanged: (v) => s.setTextScale(v.first),
                ),
              ]),
            ),
            SwitchListTile(title: Text(context.tr('high_contrast')), value: s.highContrast, onChanged: s.setHighContrast),
          ]),
          _section(context.tr('voice_preferences'), [
            SwitchListTile(title: Text(context.tr('spoken_responses')), value: s.speakResponses, onChanged: s.setSpeakResponses),
            SwitchListTile(title: Text(context.tr('auto_listen')), subtitle: Text(context.tr('auto_listen_sub')), value: s.autoListen, onChanged: s.setAutoListen),
            ListTile(
              title: Text(context.tr('speech_speed')),
              subtitle: Slider(value: s.speechRate, min: 0.25, max: 0.8, divisions: 11, onChanged: s.setSpeechRate),
            ),
          ]),
          _section(context.tr('notification_prefs'), [
            SwitchListTile(title: Text(context.tr('notify_payments')), value: s.notifyPayments, onChanged: s.setNotifyPayments),
            SwitchListTile(title: Text(context.tr('notify_promos')), value: s.notifyPromos, onChanged: s.setNotifyPromos),
          ]),
          _section(context.tr('ai_settings'), [
            ListTile(
              leading: Icon(geminiActive ? Icons.auto_awesome : Icons.rule_rounded, color: AppColors.teal),
              title: Text(context.tr(geminiActive ? 'gemini_active' : 'rules_active')),
              subtitle: Text(context.tr('gemini_hint')),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: TextField(
                controller: _key,
                obscureText: true,
                decoration: InputDecoration(labelText: context.tr('gemini_key'), prefixIcon: const Icon(Icons.key_rounded)),
                onSubmitted: s.setGeminiKey,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppButton(
                label: context.tr('save_key'),
                style: AppButtonStyle.outlined,
                onPressed: () {
                  s.setGeminiKey(_key.text);
                  showAppSnack(context, 'key_saved', error: false);
                },
              ),
            ),
          ]),
          _section(context.tr('demo_data'), [
            ListTile(
              leading: Icon(auth.isDemo ? Icons.science_outlined : Icons.cloud_done_outlined, color: AppColors.teal),
              title: Text(context.tr(auth.isDemo ? 'mode_demo' : 'mode_firebase')),
            ),
            if (auth.isDemo)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppButton(
                  label: context.tr('reset_demo'),
                  icon: Icons.restart_alt_rounded,
                  style: AppButtonStyle.outlined,
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(ctx.trr('reset_demo')),
                        content: Text(ctx.trr('reset_demo_confirm')),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.trr('cancel'))),
                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.trr('confirm'))),
                        ],
                      ),
                    );
                    if (ok == true && context.mounted) {
                      await context.read<DataProvider>().resetDemo();
                      if (context.mounted) showAppSnack(context, 'demo_reset_done', error: false);
                    }
                  },
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}
