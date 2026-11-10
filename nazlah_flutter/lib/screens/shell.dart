import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/store.dart';
import '../design/tokens.dart';
import '../l10n.dart';
import 'account.dart';
import 'home.dart';
import 'map.dart';
import 'saved.dart';

/// Lets any screen switch tabs (e.g. "show on map").
class ShellTabs extends ValueNotifier<int> {
  ShellTabs() : super(0);
  static final instance = ShellTabs();
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _fade = AnimationController(vsync: this, duration: DMotion.quick, value: 1);
  final _tabs = ShellTabs.instance;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_onTab);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Pick up a location turned on in Settings, without prompting again.
    if (s == AppLifecycleState.resumed) AppScope.read(context).refreshLocation(ask: false);
  }

  void _onTab() {
    if (_tabs.value == _index) return;
    setState(() => _index = _tabs.value);
    if (DMotion.of(context, DMotion.quick) == Duration.zero) return;
    _fade.forward(from: 0.35);
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTab);
    WidgetsBinding.instance.removeObserver(this);
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    final items = [
      (Icons.home_outlined, Icons.home_rounded, t('tab.home')),
      (Icons.map_outlined, Icons.map_rounded, t('tab.map')),
      (Icons.bookmark_outline_rounded, Icons.bookmark_rounded, t('tab.saved')),
      (Icons.person_outline_rounded, Icons.person_rounded, t('tab.account')),
    ];
    return Scaffold(
      body: FadeTransition(
        opacity: _fade,
        child: IndexedStack(
          index: _index,
          children: const [HomeScreen(), MapScreen(), SavedScreen(), AccountScreen()],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: DColors.surface,
          border: Border(top: BorderSide(color: DColors.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _TabItem(
                      icon: items[i].$1,
                      activeIcon: items[i].$2,
                      label: items[i].$3,
                      selected: i == _index,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _tabs.value = i;
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.icon, required this.activeIcon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? DColors.text : DColors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: DMotion.of(context, DMotion.base),
              curve: DMotion.curve,
              width: selected ? 56 : 40,
              height: 30,
              decoration: BoxDecoration(
                color: selected ? DColors.surfaceHigh : Colors.transparent,
                borderRadius: BorderRadius.circular(DRadius.pill),
              ),
              child: Icon(selected ? activeIcon : icon, color: fg, size: 22),
            ),
            const SizedBox(height: 2),
            Text(label, style: DType.caption.copyWith(color: fg, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
