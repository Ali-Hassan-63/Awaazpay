import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../models/chat_message.dart';
import '../../providers/voice_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/mic_button.dart';
import '../../shared/widgets/pin_entry.dart';

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<VoiceProvider>().ensureGreeting());
  }

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollDown() {
    if (_scroll.hasClients) {
      _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  void _send(VoiceProvider v) {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    _text.clear();
    v.handleUtterance(t);
  }

  @override
  Widget build(BuildContext context) {
    final v = context.watch<VoiceProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollDown());
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final showExamples = v.state == AssistantState.idle && v.messages.length <= 1;
    final count = v.messages.length + (v.liveTranscript.isNotEmpty ? 1 : 0);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('voice_assistant')),
        actions: [IconButton(tooltip: context.tr('clear'), icon: const Icon(Icons.delete_sweep_outlined), onPressed: v.clearConversation)],
      ),
      body: SafeArea(
        child: Column(children: [
          _StatusPill(state: v.state),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              itemCount: count,
              itemBuilder: (_, i) {
                if (i >= v.messages.length) {
                  return _Bubble(msg: ChatMessage(v.liveTranscript, true), faded: true);
                }
                return _Bubble(msg: v.messages[i]);
              },
            ),
          ),
          if (showExamples)
            SizedBox(
              height: 44,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                for (final k in ['ex_1', 'ex_2', 'ex_3', 'ex_4', 'ex_5'])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(label: Text(context.tr(k)), onPressed: () => v.handleUtterance(context.trr(k))),
                  ),
              ]),
            ),
          if (v.state == AssistantState.awaitingConfirmation && v.pending != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(children: [
                Expanded(child: AppButton(label: context.tr('no_cancel'), style: AppButtonStyle.outlined, onPressed: v.rejectPending)),
                const SizedBox(width: 12),
                Expanded(child: AppButton(label: context.tr('yes_continue'), style: AppButtonStyle.secondary, onPressed: v.confirmPending)),
              ]),
            ),
          if (v.state == AssistantState.awaitingPin)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: AppCard(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  PinEntry(onSubmit: v.submitPin),
                  TextButton(onPressed: v.rejectPending, child: Text(context.tr('cancel'))),
                ]),
              ),
            ),
          if (!keyboardOpen && v.state != AssistantState.awaitingPin)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: MicButton(
                state: v.state,
                size: 84,
                semanticLabel: context.tr(v.state == AssistantState.listening ? 'stop_listening' : 'start_listening'),
                onPressed: v.toggleListening,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(v),
                  decoration: InputDecoration(hintText: context.tr('type_command'), prefixIcon: const Icon(Icons.keyboard_alt_outlined)),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(tooltip: context.tr('send'), onPressed: () => _send(v), icon: const Icon(Icons.send_rounded)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.state});
  final AssistantState state;
  @override
  Widget build(BuildContext context) {
    final active = state != AssistantState.idle;
    final color = switch (state) {
      AssistantState.listening => AppColors.error,
      AssistantState.processing => AppColors.warning,
      AssistantState.idle => AppColors.textMuted,
      _ => AppColors.teal,
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: color.withOpacity(active ? 0.16 : 0.1), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, size: 10, color: color),
          const SizedBox(width: 8),
          Text(context.tr(state.labelKey), style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.msg, this.faded = false});
  final ChatMessage msg;
  final bool faded;
  @override
  Widget build(BuildContext context) {
    final user = msg.fromUser;
    return Align(
      alignment: user ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        decoration: BoxDecoration(
          color: user ? AppColors.navy.withOpacity(faded ? 0.6 : 1) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: AppColors.navy.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(msg.text, style: TextStyle(color: user ? Colors.white : AppColors.navy, fontSize: 15.5, height: 1.4)),
          if (msg.actionRoute != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                onPressed: () => msg.actionRoute == '/transactions' ? context.go('/transactions') : context.push(msg.actionRoute!),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(msg.actionLabel ?? ''),
              ),
            ),
        ]),
      ),
    );
  }
}
