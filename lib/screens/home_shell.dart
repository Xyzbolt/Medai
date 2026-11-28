import 'package:flutter/material.dart';

import '../design/app_design.dart';
import 'analytics_screen.dart';
import 'chat_screen.dart';
import 'reminders_screen.dart';

/// Main shell. Navigation is by horizontal swipe between three full-screen
/// pages — there is no navigation bar. Chat sits in the middle and is the
/// page the app opens on, so it can be reached by swiping either way.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  static const int initialPage = 1;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final PageController _controller = PageController(
    initialPage: HomeShell.initialPage,
  );

  int _index = HomeShell.initialPage;

  static const List<Widget> _pages = [
    AnalyticsScreen(),
    ChatScreen(),
    RemindersScreen(),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: PageView(
              controller: _controller,
              onPageChanged: (int index) => setState(() => _index = index),
              children: _pages,
            ),
          ),
          _PageIndicator(index: _index, count: _pages.length),
        ],
      ),
    );
  }
}

/// Minimal swipe affordance: three quiet dots.
class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.index, required this.count});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.md,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < count; i++)
              Container(
                width: 5,
                height: 5,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: i == index ? scheme.primary : AppColors.border,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
