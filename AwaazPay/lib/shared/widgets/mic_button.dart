import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/voice_provider.dart';

/// Central voice button with an animated listening state.
class MicButton extends StatefulWidget {
  const MicButton({super.key, required this.state, required this.onPressed, this.size = 120, this.semanticLabel = 'Voice assistant'});
  final AssistantState state;
  final VoidCallback onPressed;
  final double size;
  final String semanticLabel;

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant MicButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.state == AssistantState.listening) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final listening = widget.state == AssistantState.listening;
    final busy = widget.state == AssistantState.processing;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => SizedBox(
            width: s * 1.7,
            height: s * 1.7,
            child: Stack(alignment: Alignment.center, children: [
              if (listening)
                for (final shift in [0.0, 0.5])
                  Builder(builder: (_) {
                    final t = (_c.value + shift) % 1;
                    return Container(
                      width: s * (1 + 0.7 * t),
                      height: s * (1 + 0.7 * t),
                      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.teal.withOpacity(0.28 * (1 - t))),
                    );
                  }),
              Container(
                width: s,
                height: s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: listening ? [AppColors.error, const Color(0xFFFF7B7B)] : [AppColors.teal, const Color(0xFF2DD4C7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [BoxShadow(color: (listening ? AppColors.error : AppColors.teal).withOpacity(0.45), blurRadius: 24, offset: const Offset(0, 10))],
                ),
                child: busy
                    ? const Padding(padding: EdgeInsets.all(34), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 4))
                    : Icon(listening ? Icons.graphic_eq_rounded : Icons.mic_rounded, color: Colors.white, size: s * 0.46),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
