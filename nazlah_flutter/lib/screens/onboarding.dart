import 'package:flutter/material.dart';

import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';

/// Four calm pages: what Dalil is, then its three core features.
/// Language is chosen on page one so everything after is in the right language.
/// The last page asks for location (the app works without it, less precisely).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  static const _count = 4;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    _pages.nextPage(duration: DMotion.of(context, DMotion.base), curve: DMotion.curve);
  }

  Future<void> _finish({required bool askLocation}) async {
    final state = AppScope.read(context);
    if (askLocation) await state.refreshLocation();
    await state.finishOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    final last = _page == _count - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Top bar: language on the first page, skip after.
            SizedBox(
              height: DSize.touch + DSpace.md,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: DSpace.md),
                child: Row(
                  children: [
                    if (_page == 0) ...[
                      DChip(label: t('lang.ar'), selected: state.isAr, onTap: () => state.setLanguage('ar')),
                      const SizedBox(width: DSpace.xs),
                      DChip(label: t('lang.en'), selected: !state.isAr, onTap: () => state.setLanguage('en')),
                    ],
                    const Spacer(),
                    if (!last)
                      TextButton(
                        onPressed: () => _finish(askLocation: false),
                        child: Text(t('onb.skip'), style: DType.label.copyWith(color: DColors.textMuted, fontWeight: FontWeight.w600)),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _Page(
                    art: const _BrandArt(),
                    title: t('onb.1.title'),
                    body: t('onb.1.body'),
                  ),
                  _Page(
                    art: const _NearestArt(),
                    title: t('onb.2.title'),
                    body: t('onb.2.body'),
                  ),
                  _Page(
                    art: const _ExitArt(),
                    title: t('onb.3.title'),
                    body: t('onb.3.body'),
                  ),
                  _Page(
                    art: const _TripArt(),
                    title: t('onb.4.title'),
                    body: t('onb.4.body'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(DSpace.md, 0, DSpace.md, DSpace.md),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _count; i++)
                        AnimatedContainer(
                          duration: DMotion.of(context, DMotion.base),
                          curve: DMotion.curve,
                          width: i == _page ? 24 : 8,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i == _page ? DColors.text : DColors.hairline,
                            borderRadius: BorderRadius.circular(DRadius.pill),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: DSpace.lg),
                  if (last) ...[
                    ActionButton(label: t('onb.allow'), onTap: () => _finish(askLocation: true)),
                    const SizedBox(height: DSpace.xs),
                    TextButton(
                      onPressed: () => _finish(askLocation: false),
                      child: Text(t('onb.later'), style: DType.label.copyWith(color: DColors.textMuted, fontWeight: FontWeight.w600)),
                    ),
                  ] else
                    _NextButton(label: t('onb.next'), onTap: _next),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.art, required this.title, required this.body});
  final Widget art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Center(child: art)),
          Semantics(header: true, child: Text(title, style: DType.display.copyWith(color: DColors.text))),
          const SizedBox(height: DSpace.sm),
          Text(body, style: DType.body.copyWith(color: DColors.textMuted, fontSize: 17)),
          const SizedBox(height: DSpace.lg),
        ],
      ),
    );
  }
}

class _NextButton extends StatelessWidget {
  const _NextButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        semanticLabel: label,
        child: Container(
          height: DSize.button,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: DColors.paper, borderRadius: BorderRadius.circular(DRadius.md)),
          child: Text(label, style: DType.headline.copyWith(color: DColors.paperInk, fontWeight: FontWeight.w700)),
        ),
      );
}

// ───────────────────────── Illustrations (built from app parts) ─────────────────────────

class _BrandArt extends StatelessWidget {
  const _BrandArt();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PosterBands(colors: [LineColor.blue, LineColor.yellow, LineColor.green], height: 120, bendAt: 0.45),
        const SizedBox(height: DSpace.lg),
        const DalilMark(size: 96),
      ],
    );
  }
}

class _NearestArt extends StatelessWidget {
  const _NearestArt();

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PosterBands(colors: [LineColor.blue], height: 90, bendAt: 0.55),
          Padding(
            padding: const EdgeInsets.all(DSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('home.nearest'), style: DType.label.copyWith(color: DColors.textMuted)),
                const SizedBox(height: DSpace.xxs),
                Text(t('onb.sampleStation'), style: DType.display.copyWith(color: DColors.text)),
                const SizedBox(height: DSpace.xs),
                Row(
                  children: [
                    const LineBadge(LineColor.blue),
                    const SizedBox(width: DSpace.sm),
                    Text(t.walk(4, 310), style: DType.label.copyWith(color: DColors.textMuted)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExitArt extends StatelessWidget {
  const _ExitArt();

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    return Paper(
      padding: const EdgeInsets.all(DSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: DColors.paperInk, borderRadius: BorderRadius.circular(DRadius.md)),
                child: Text('2', style: DType.display.copyWith(color: DColors.paper, height: 1)),
              ),
              const SizedBox(width: DSpace.md),
              Expanded(child: Text(t.exit('2'), style: DType.title.copyWith(color: DColors.paperInk))),
            ],
          ),
          const SizedBox(height: DSpace.lg),
          Text('4', style: DType.number.copyWith(color: DColors.paperInk, fontSize: 88)),
          Text(t('onb.minWalk'), style: DType.label.copyWith(color: DColors.paperMuted)),
        ],
      ),
    );
  }
}

class _TripArt extends StatelessWidget {
  const _TripArt();

  @override
  Widget build(BuildContext context) {
    final t = T.of(context);
    Widget step(Widget lead, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: DSpace.xs),
          child: Row(
            children: [
              SizedBox(width: 40, child: Center(child: lead)),
              const SizedBox(width: DSpace.sm),
              Expanded(child: Text(text, style: DType.headline.copyWith(color: DColors.text))),
            ],
          ),
        );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DSpace.md),
      decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.lg)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          step(const Icon(Icons.directions_walk_rounded, color: DColors.text), t('onb.step1')),
          step(const LineBadge(LineColor.blue), t('onb.step2')),
          step(const LineBadge(LineColor.yellow), t('onb.step3')),
          step(const Icon(Icons.flag_outlined, color: DColors.text), t('onb.step4')),
        ],
      ),
    );
  }
}
