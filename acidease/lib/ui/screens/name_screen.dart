import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/lito_mood.dart';
import '../widgets/playful.dart';
import 'shell.dart';

/// After "Get started": the name Lito uses ("Good evening, Ana"). The log starts empty.
class NameScreen extends StatefulWidget {
  const NameScreen({super.key});
  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _name = TextEditingController();
  bool _busy = false;

  Future<void> _go() async {
    setState(() => _busy = true);
    final app = context.read<AppState>();
    final name = _name.text.trim();
    await app.updateSettings(app.settings.copyWith(name: name, onboarded: true));
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Shell()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, elevation: 0, scrolledUnderElevation: 0),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Lito says hello, and says your name back once you type it.
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Color(0xFFE6EDFD), shape: BoxShape.circle),
                    child: const LitoStill(level: 0, size: 50),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 22),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(
                        color: AE.cobalt,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                          bottomLeft: Radius.circular(6),
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (c, a) => ScaleTransition(
                          scale: Tween(begin: 0.85, end: 1.0).animate(a),
                          alignment: Alignment.centerLeft,
                          child: FadeTransition(opacity: a, child: c),
                        ),
                        child: Text(
                          name.isEmpty ? "Hi! I'm Lito." : 'Nice to meet you, $name!',
                          key: ValueKey(name.isEmpty),
                          style: AE.body(16.5, w: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Reveal(child: Text('What should\nLito call you?', style: AE.display(40, spacing: -1.2))),
              const SizedBox(height: 22),
              Reveal(
                index: 1,
                child: TextField(
                  controller: _name,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  style: AE.body(20, w: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Your first name',
                    hintStyle: AE.body(20, color: AE.faint),
                    filled: true,
                    fillColor: AE.tile,
                    prefixIcon: const Icon(LucideIcons.smile, color: AE.cobalt),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: const BorderSide(color: AE.cobalt, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _name.text.trim().isEmpty ? null : _go(),
                ),
              ),
              const SizedBox(height: 14),
              Reveal(
                index: 2,
                child: Row(
                  children: [
                    const Icon(LucideIcons.lock, size: 16, color: AE.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your log starts empty and stays on this phone.',
                        style: AE.body(15, color: AE.muted),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  _busy ? 'Setting up…' : 'Continue',
                  icon: LucideIcons.arrowRight,
                  color: AE.cobalt,
                  onTap: name.isEmpty || _busy ? null : _go,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
