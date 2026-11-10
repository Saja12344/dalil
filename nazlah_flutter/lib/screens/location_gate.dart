import 'package:flutter/material.dart';

import '../data/store.dart';
import '../design/tokens.dart';
import '../design/widgets.dart';
import '../l10n.dart';

/// Makes sure we have the user's real position before something that depends
/// on it (planning a trip). If location is off or refused, explains why and
/// sends them to turn it on; closes by itself as soon as a position arrives.
Future<bool> ensureLiveLocation(BuildContext context) async {
  final state = AppScope.read(context);
  if (state.hasLiveLocation) return true;
  await state.refreshLocation();
  if (state.hasLiveLocation) return true;
  if (!context.mounted) return false;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    backgroundColor: DColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(DRadius.lg))),
    builder: (_) => const _LocationSheet(),
  );
  return ok == true;
}

class _LocationSheet extends StatefulWidget {
  const _LocationSheet();

  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Back from Settings: check again without prompting.
    if (s == AppLifecycleState.resumed) AppScope.read(context).refreshLocation(ask: false);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = T.of(context);
    if (state.hasLiveLocation) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(true);
      });
    }
    final body = switch (state.locationState) {
      LocationState.off => t('loc.offBody'),
      LocationState.blocked => t('loc.blockedBody'),
      _ => t('loc.deniedBody'),
    };
    final action = switch (state.locationState) {
      LocationState.off => t('loc.openSettings'),
      LocationState.blocked => t('loc.openAppSettings'),
      _ => t('loc.allow'),
    };
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(DSpace.md, DSpace.lg, DSpace.md, DSpace.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: DColors.surfaceHigh, borderRadius: BorderRadius.circular(DRadius.md)),
              child: const Icon(Icons.near_me_outlined, color: DColors.text, size: 28),
            ),
            const SizedBox(height: DSpace.md),
            Text(t('loc.title'), style: DType.title.copyWith(color: DColors.text)),
            const SizedBox(height: DSpace.xs),
            Text(body, style: DType.body.copyWith(color: DColors.textMuted)),
            const SizedBox(height: DSpace.lg),
            ActionButton(label: action, onTap: state.openLocationFix),
            const SizedBox(height: DSpace.xs),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(t('loc.notNow'), style: DType.label.copyWith(color: DColors.textMuted, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
