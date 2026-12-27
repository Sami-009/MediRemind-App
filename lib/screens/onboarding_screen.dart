import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'app_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;
  final _pages = const [
    ('Never miss a dose', 'Add your medicines and get timely reminders every day.', Icons.alarm_rounded),
    ('Track your health', 'Mark doses as taken, skipped, or missed and see your history.', Icons.fact_check_rounded),
    ('Stay in control', 'View insights, manage schedules, and keep your routine on track.', Icons.insights_rounded),
  ];

  void _finish() async {
    await context.read<AppProvider>().setOnboardingDone();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _finish, child: const Text('Skip'))),
          Expanded(child: PageView.builder(
            controller: _controller,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) {
              final p = _pages[i];
              return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                CircleAvatar(radius: 64, backgroundColor: const Color(0xFFE8F3F0), child: Icon(p.$3, size: 64, color: const Color(0xFF2E7D6B))),
                const SizedBox(height: 32),
                Text(p.$1, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Text(p.$2, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey.shade700), textAlign: TextAlign.center),
              ]);
            },
          )),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(_pages.length, (i) => AnimatedContainer(
            duration: const Duration(milliseconds: 200), margin: const EdgeInsets.all(4), height: 8, width: _index == i ? 24 : 8,
            decoration: BoxDecoration(color: _index == i ? const Color(0xFF2E7D6B) : Colors.grey.shade300, borderRadius: BorderRadius.circular(99)),
          ))),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: () {
              if (_index < _pages.length - 1) { _controller.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut); }
              else { _finish(); }
            },
            child: Text(_index < _pages.length - 1 ? 'Next' : 'Get Started'),
          )),
        ]),
      )),
    );
  }
}
