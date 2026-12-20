import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/analytics/analytics.dart';
import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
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

  static const _pageNames = ['home', 'map', 'trips', 'account'];

  @override
  void initState() {
    super.initState();
    _tabs.addListener(_onTab);
    WidgetsBinding.instance.addObserver(this);
    Analytics.screen(_pageNames[_index]);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Pick up a location turned on in Settings, without prompting again.
    if (s == AppLifecycleState.resumed) AppScope.read(context).refreshLocation(ask: false);
  }

  void _onTab() {
    if (_tabs.value == _index) return;
    setState(() => _index = _tabs.value);
    Analytics.screen(_pageNames[_index]);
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
    if (kIsWeb) return _site(t, items);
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

  /// Website layout: a top bar with the brand and links, and pages kept to a
  /// readable width on large screens. The map still fills the window.
  Widget _site(T t, List<(IconData, IconData, String)> items) {
    const maxWidth = 760.0;
    Widget page(Widget child) => Center(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: maxWidth), child: child),
        );
    return Scaffold(
      body: Column(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: DColors.surface,
              border: Border(bottom: BorderSide(color: DColors.hairline)),
            ),
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 60,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DSpace.md),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: t.ar ? 'دليل، الرئيسية' : 'Dalil, home',
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: () => _tabs.value = 0,
                          borderRadius: BorderRadius.circular(DRadius.sm),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const DalilMark(size: 28),
                              const SizedBox(width: DSpace.xs),
                              Text(t.ar ? 'دليل' : 'Dalil', style: DType.headline.copyWith(color: DColors.text, fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: DSpace.md),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: Row(
                            children: [
                              for (var i = 0; i < items.length; i++)
                                _SiteLink(label: items[i].$3, selected: i == _index, onTap: () => _tabs.value = i),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: FadeTransition(
              opacity: _fade,
              child: IndexedStack(
                index: _index,
                children: [page(const HomeScreen()), const MapScreen(), page(const SavedScreen()), page(const AccountScreen())],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SiteLink extends StatelessWidget {
  const _SiteLink({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DRadius.sm),
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: DSpace.sm),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: selected ? DColors.text : Colors.transparent, width: 2)),
          ),
          child: Text(
            label,
            style: DType.label.copyWith(
              color: selected ? DColors.text : DColors.textMuted,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
