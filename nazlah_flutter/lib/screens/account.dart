import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';
import 'saved.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.md, DSpace.md, DSpace.xxl),
        children: [
          Semantics(header: true, child: Text(t('account.title'), style: DType.display.copyWith(color: DColors.text))),
          const SizedBox(height: DSpace.md),
          Paper(
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(color: DColors.paperInk, shape: BoxShape.circle),
                  child: const Icon(Icons.person_rounded, color: DColors.paper, size: 30),
                ),
                const SizedBox(width: DSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('account.guest'), style: DType.headline.copyWith(color: DColors.paperInk)),
                      Text(t('account.guestSub'), style: DType.label.copyWith(color: DColors.paperMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: DSpace.xl),
          SectionHeader(t('account.places')),
          LocationList(state: state, editMode: true),
          const SizedBox(height: DSpace.xl),
          SectionHeader(t('account.prefs')),
          _Group(children: [
            _Row(
              icon: Icons.translate_rounded,
              title: t('account.language'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DChip(label: t('lang.ar'), selected: state.isAr, onTap: () => state.setLanguage('ar')),
                  const SizedBox(width: DSpace.xxs),
                  DChip(label: t('lang.en'), selected: !state.isAr, onTap: () => state.setLanguage('en')),
                ],
              ),
            ),
          ]),
          const SizedBox(height: DSpace.xl),
          SectionHeader(t('account.about')),
          _Group(children: [
            _Row(
              icon: Icons.lock_outline_rounded,
              title: t('account.privacy'),
              onTap: () => _openText(context, t('account.privacy'), [t(kIsWeb ? 'privacy.bodyWeb' : 'privacy.body')]),
            ),
            _Row(
              icon: Icons.dataset_outlined,
              title: t('account.sources'),
              onTap: () => _openText(context, t('account.sources'), [t('sources.intro'), ...state.catalog.attribution]),
            ),
          ]),
          const SizedBox(height: DSpace.xxl),
          Column(
            children: [
              const DalilMark(size: 32),
              const SizedBox(height: DSpace.xs),
              Text(t('account.made'), style: DType.caption.copyWith(color: DColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }

  void _openText(BuildContext context, String title, List<String> paragraphs) {
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.all(DSpace.md),
          children: [
            for (final p in paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: DSpace.md),
                child: Text(p, style: DType.body.copyWith(color: DColors.text)),
              ),
          ],
        ),
      ),
    ));
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: DColors.surface, borderRadius: BorderRadius.circular(DRadius.md)),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 56),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, this.trailing, this.onTap});
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: DSpace.md, vertical: DSpace.xs),
      child: Row(
        children: [
          Icon(icon, color: DColors.textMuted, size: 22),
          const SizedBox(width: DSpace.md),
          Expanded(child: Text(title, style: DType.body.copyWith(color: DColors.text))),
          trailing ??
              Icon(
                Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: DColors.textMuted,
              ),
        ],
      ),
    );
    return onTap == null ? content : Pressable(onTap: onTap, semanticLabel: title, child: content);
  }
}
