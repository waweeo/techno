import 'package:flutter/material.dart';

import '../widgets/common.dart';
import 'ask.dart';
import 'me.dart';
import 'patterns.dart';
import 'report.dart';
import 'today.dart';

/// Current tab. Any screen can switch tabs with `shellTab.value = n` (0 Today, 1 Patterns, 2 Ask, 3 Report, 4 Me).
final shellTab = ValueNotifier<int>(0);

const _tabs = [TodayScreen(), PatternsScreen(), AskScreen(), ReportScreen(), MeScreen()];

class Shell extends StatelessWidget {
  final int initialTab;
  const Shell({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: shellTab,
      builder: (context, i, _) => Scaffold(
        backgroundColor: Colors.white,
        // The floating bar is see-through: screens draw behind it and pad their ends by MediaQuery bottom padding.
        extendBody: true,
        // Hidden tabs keep their state but are paused (no animations ticking off-screen, e.g. Lito on Today).
        body: IndexedStack(
          index: i,
          children: [for (final (n, tab) in _tabs.indexed) TickerMode(enabled: n == i, child: tab)],
        ),
        bottomNavigationBar: BottomNav(index: i, onTap: (n) => shellTab.value = n),
      ),
    );
  }
}
