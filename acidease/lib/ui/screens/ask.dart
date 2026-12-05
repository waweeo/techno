import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/models.dart';
import '../../logic/insights.dart';
import '../../logic/lito.dart';
import '../theme.dart';
import '../widgets/lito_mood.dart';
import '../widgets/playful.dart';
import 'shell.dart';
import 'warning.dart';

const _chatBg = Color(0xFFF4F6FA);

/// Ask: chat with the scripted, on-device Lito. Lito "types" before answering and offers quick replies.
class AskScreen extends StatefulWidget {
  const AskScreen({super.key});
  @override
  State<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends State<AskScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  int _shown = -1;

  /// Messages from this index on are new this visit and slide in.
  int? _firstNew;

  /// While Lito is "typing": his reply (at this index) is held back and the typing dots show.
  int? _holdFrom;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Keeps the newest message in view: jumps on first show, animates for new messages.
  void _toBottom({bool jump = false}) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_scroll.hasClients) return;
    final end = _scroll.position.maxScrollExtent;
    jump
        ? _scroll.jumpTo(end)
        : _scroll.animateTo(end, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  });

  Future<void> _send([String? quick]) async {
    final text = (quick ?? _input.text).trim();
    if (text.isEmpty || _holdFrom != null) return;
    final app = context.read<AppState>();
    if (quick == null) _input.clear();
    setState(() => _holdFrom = app.chat.length + 1);
    final hits = await app.sendChat(text);
    if (!mounted) return;
    if (hits.isNotEmpty) {
      setState(() => _holdFrom = null);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WarningScreen(hits: hits, original: text),
        ),
      );
      return;
    }
    _toBottom();
    await Future<void>.delayed(const Duration(milliseconds: 750));
    if (!mounted) return;
    setState(() => _holdFrom = null);
    _toBottom();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final all = app.chat;
    _firstNew ??= all.length;
    if (all.length != _shown) {
      _toBottom(jump: _shown < 0);
      _shown = all.length;
    }
    final typing = _holdFrom != null;
    final chat = typing ? all.take(math.min(all.length, _holdFrom!)).toList() : all;
    final screening = app.lito.stage == LitoStage.awaitingScreening;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: _chatBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 20, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
                boxShadow: [
                  BoxShadow(color: AE.ink.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  LitoMood(level: screening ? 2 : 0, size: 58),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Lito', style: AE.display(30, spacing: -0.8)),
                        const SizedBox(height: 4),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Row(
                            key: ValueKey(typing),
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: typing ? AE.cobalt : AE.green, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  typing ? 'Lito is typing…' : 'On this phone. No internet needed.',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AE.body(14, w: FontWeight.w600, color: AE.muted),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(LucideIcons.lock, size: 18, color: AE.faint),
                ],
              ),
            ),
            Expanded(
              child: chat.isEmpty && !typing
                  ? const _Empty()
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 18, 16, 12),
                      itemCount: chat.length + (typing ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == chat.length) return const _Typing(key: ValueKey('typing'));
                        final m = chat[i];
                        final firstOfRun = i == 0 || chat[i - 1].fromUser != m.fromUser;
                        final b = _Bubble(m, avatar: !m.fromUser && firstOfRun);
                        return i >= _firstNew! ? Reveal(key: ObjectKey(m), dy: 14, child: b) : b;
                      },
                    ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              onEnd: _toBottom, // the chat area changed size: keep the newest message in view
              child: typing
                  ? const SizedBox(width: double.infinity)
                  : SizedBox(
                      height: 46,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          for (final (i, q) in quickReplies(app.lito).indexed)
                            Padding(
                              padding: const EdgeInsets.only(right: 8, bottom: 6),
                              child: Reveal(
                                key: ValueKey(q),
                                index: i,
                                dy: 8,
                                child: Bouncy(
                                  onTap: () => _send(q),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: AE.cobalt.withValues(alpha: 0.35), width: 1.5),
                                    ),
                                    child: Text(
                                      q,
                                      style: AE.body(14.5, w: FontWeight.w700, color: AE.cobalt),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(14, 4, 14, 12 + bottom),
              child: Container(
                height: 58,
                padding: const EdgeInsets.fromLTRB(18, 4, 5, 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(29),
                  boxShadow: [
                    BoxShadow(color: AE.ink.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 4)),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        textCapitalization: TextCapitalization.sentences,
                        style: AE.body(17),
                        decoration: InputDecoration(
                          isCollapsed: true,
                          border: InputBorder.none,
                          hintText: 'Describe a symptom',
                          hintStyle: AE.body(17, color: AE.faint),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('Voice input is coming soon.'))),
                      icon: const Icon(LucideIcons.mic, color: AE.muted, size: 22),
                    ),
                    Bouncy(
                      onTap: _send,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(color: AE.cobalt, shape: BoxShape.circle),
                        child: const Icon(LucideIcons.send, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(30, 30, 30, 10),
    child: Column(
      children: [
        const LitoMood(level: 0, size: 120),
        const SizedBox(height: 12),
        Text('Tell Lito what you feel.', style: AE.display(26), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(
          'Type it your way, or tap one of the ideas below.\n'
          'For example: "I wake up with a sour taste and my throat feels tight when I lie down."',
          textAlign: TextAlign.center,
          style: AE.body(15.5, color: AE.muted, height: 1.45),
        ),
      ],
    ),
  );
}

/// Three dots bouncing in a Lito bubble.
class _Typing extends StatefulWidget {
  const _Typing({super.key});
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _Avatar(),
        const SizedBox(width: 8),
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
          decoration: _litoBubble,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Transform.translate(
                    offset: Offset(0, -5 * math.max(0, math.sin((_c.value - i * 0.16) * math.pi * 2))),
                    child: Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: AE.cobalt.withValues(alpha: 0.4 + 0.2 * i),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

final _litoBubble = BoxDecoration(
  color: Colors.white,
  borderRadius: const BorderRadius.only(
    topLeft: Radius.circular(6),
    topRight: Radius.circular(20),
    bottomLeft: Radius.circular(20),
    bottomRight: Radius.circular(20),
  ),
  boxShadow: [BoxShadow(color: AE.ink.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 3))],
);

class _Bubble extends StatelessWidget {
  final ChatMsg m;
  final bool avatar;
  const _Bubble(this.m, {this.avatar = false});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (m.fromUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: BoxConstraints(maxWidth: w * 0.76),
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF3A6CF0), AE.cobalt]),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: Text(m.text, style: AE.body(16.5, color: Colors.white, height: 1.4)),
        ),
      );
    }
    final card = m.card == null ? null : LitoCard.fromJson(m.card!);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        avatar ? const _Avatar() : const SizedBox(width: 32),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            constraints: BoxConstraints(maxWidth: w * (card != null ? 0.84 : 0.74)),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 15),
            decoration: _litoBubble,
            child: card == null ? Text(m.text, style: AE.body(16.5, height: 1.4)) : _Card(card),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final LitoCard c;
  const _Card(this.c);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(c.lead, style: AE.body(16.5, height: 1.4)),
        if (c.dots.isNotEmpty) ...[
          Container(height: 1.2, color: const Color(0xFFD9DDE3), margin: const EdgeInsets.symmetric(vertical: 12)),
          Text(
            c.dotsTitle,
            style: AE.body(14.5, w: FontWeight.w600, color: AE.muted),
          ),
          const SizedBox(height: 8),
          // Dots fill in one after another.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: c.dots.length.toDouble()),
            duration: Duration(milliseconds: 220 * c.dots.length),
            builder: (_, v, _) => Row(
              children: [
                for (final (i, on) in c.dots.indexed)
                  AnimatedScale(
                    scale: i < v ? 1 : 0.6,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.elasticOut,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 26,
                      height: 26,
                      margin: const EdgeInsets.only(right: 6),
                      decoration: BoxDecoration(
                        color: on && i < v ? AE.red : const Color(0xFFDDE1E7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            c.dotsCaption,
            style: AE.body(14.5, w: FontWeight.w600, color: AE.muted),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.only(left: 13),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: AE.cobalt, width: 3.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Try this week',
                style: AE.body(15, w: FontWeight.w800, color: AE.cobalt),
              ),
              const SizedBox(height: 3),
              Text(c.tip, style: AE.body(16.5, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(c.source, style: AE.body(13.5, color: AE.muted, height: 1.4)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            if (c.link1.isNotEmpty)
              _Link(c.link1, () async {
                final app = context.read<AppState>();
                final symptom = c.link1.replaceFirst(RegExp(r'^Track\s+'), '');
                await app.trackSymptom(symptom);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Logged ${symptom.toLowerCase()} for today. It is now on your symptom list.'),
                    ),
                  );
                }
              }),
            if (c.link2.isNotEmpty) _Link(c.link2, () => shellTab.value = 1),
          ],
        ),
      ],
    );
  }
}

class _Link extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _Link(this.text, this.onTap);
  @override
  Widget build(BuildContext context) => Bouncy(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
      decoration: BoxDecoration(color: const Color(0xFFE6EDFD), borderRadius: BorderRadius.circular(20)),
      child: Text(
        text,
        style: AE.body(14.5, w: FontWeight.w800, color: AE.cobalt),
      ),
    ),
  );
}

/// Drawn Lito in a white circle beside his messages.
class _Avatar extends StatelessWidget {
  const _Avatar();
  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: AE.ink.withValues(alpha: 0.08), blurRadius: 6, offset: const Offset(0, 2))],
    ),
    child: const Center(child: LitoStill(level: 0, size: 22)),
  );
}
