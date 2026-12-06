// 5.4 Góc của Gret (spec 031, BuySheet board and contracts/corner-ui.md): the sheet that buys or
// uses one entry, and the wardrobe sheet where owned outfits are put on and taken off.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/gret_corner_catalog.dart';
import '../../data/mascot_mood.dart';
import '../../data/mascot_species.dart';
import '../../l10n/app_strings.dart';
import '../../providers/gret_corner_providers.dart';
import '../../router/app_router.dart';
import '../../theme/app_theme.dart';
import '../mascot/companion_view.dart';
import '../ui/ui.dart';
import 'corner_status.dart';
import 'corner_widgets.dart';

/// Opens the sheet for the entry [id]: "Mua" when it is sold for pearls, "Mặc"/"Chọn"/"Đặt" when
/// it is usable, or what is still needed.
Future<void> showCornerEntrySheet(
  BuildContext context, {
  required String id,
  required String name,
  required String detail,
  required Widget preview,
  required Unlock unlock,
  required bool Function(GretCornerState corner) inUse,
  required String useLabel,
  required Future<void> Function() onUse,
  Future<void> Function()? onStopUsing,
  String stopLabel = AppStrings.cornerTakeOff,
}) {
  final messenger = ScaffoldMessenger.of(context);
  return showAppBottomSheet<void>(
    context,
    builder: (_) => _EntrySheet(
      id: id,
      name: name,
      detail: detail,
      preview: preview,
      unlock: unlock,
      inUse: inUse,
      useLabel: useLabel,
      onUse: onUse,
      onStopUsing: onStopUsing,
      stopLabel: stopLabel,
      onBought: () => messenger.showSnackBar(SnackBar(content: Text(AppStrings.cornerGot(name)))),
    ),
  );
}

class _EntrySheet extends ConsumerStatefulWidget {
  const _EntrySheet({
    required this.id,
    required this.name,
    required this.detail,
    required this.preview,
    required this.unlock,
    required this.inUse,
    required this.useLabel,
    required this.onUse,
    required this.onStopUsing,
    required this.stopLabel,
    required this.onBought,
  });

  final String id;
  final String name;
  final String detail;
  final Widget preview;
  final Unlock unlock;
  final bool Function(GretCornerState corner) inUse;
  final String useLabel;
  final Future<void> Function() onUse;
  final Future<void> Function()? onStopUsing;
  final String stopLabel;
  final VoidCallback onBought;

  @override
  ConsumerState<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends ConsumerState<_EntrySheet> {
  /// Set by the first tap, so a quick second tap cannot act or close another screen.
  bool _busy = false;

  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    final navigator = Navigator.of(context);
    await action();
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final corner = ref.watch(gretCornerProvider);
    final balance = ref.watch(pearlBalanceProvider);
    final notifier = ref.read(gretCornerProvider.notifier);
    final lock = notifier.lockOf(widget.unlock, id: widget.id);
    final price = widget.unlock.price;
    final inUse = widget.inUse(corner);
    final stop = widget.onStopUsing;

    Widget note(String text) => Text(
      text,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
    );

    Widget primary(String label, VoidCallback? onPressed, {bool buy = false}) => GradientPillButton(
      label: label,
      height: AppButton.compact,
      trailingIcon: buy ? AppIcons.next : null,
      bubbles: buy,
      onPressed: onPressed,
    );

    final List<Widget> body = switch (lock) {
      CornerLock.pearls when balance >= price => [
        _BalanceRow(label: AppStrings.cornerAfterBuy, pearls: balance - price),
        primary(
          AppStrings.cornerObtain(price),
          () => _act(() async {
            if (!await notifier.obtain(widget.id)) return;
            await widget.onUse();
            widget.onBought();
          }),
          buy: true,
        ),
      ],
      CornerLock.pearls => [
        _BalanceRow(label: AppStrings.cornerShort(price - balance)),
        note(AppStrings.cornerPearlsHint),
        primary(AppStrings.cornerObtain(price), null, buy: true),
      ],
      CornerLock.streak => [note(AppStrings.cornerNeedStreak(widget.unlock.amount))],
      CornerLock.premium => [note(AppStrings.cornerPremium)],
      CornerLock.study => [
        note(
          '${studyNeed(widget.unlock)}\n'
          '${AppStrings.cornerSoFar(studyProgress(widget.unlock, ref.watch(studyFactsProvider)))}',
        ),
      ],
      CornerLock.none when inUse && stop != null => [primary(widget.stopLabel, () => _act(stop))],
      CornerLock.none when inUse => [note(AppStrings.cornerInUse)],
      CornerLock.none => [primary(widget.useLabel, () => _act(widget.onUse))],
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CornerPreviewBox(
          height: AppCorner.sheetPreviewHeight,
          radius: AppCorner.sheetPreviewRadius,
          child: widget.preview,
        ),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        Text(widget.name, textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
        note(widget.detail),
        for (final child in body) ...[const SizedBox(height: AppSpacing.sm + AppSpacing.xs), child],
        const SizedBox(height: AppSpacing.sm + 2),
        GlassPillButton(
          label: lock == CornerLock.pearls ? AppStrings.cornerLater : AppStrings.close,
          onPressed: () => _act(() async {}),
        ),
      ],
    );
  }
}

/// "Sau khi mua còn lại" with the pearls left, or how many are missing.
class _BalanceRow extends StatelessWidget {
  const _BalanceRow({required this.label, this.pearls});

  final String label;
  final int? pearls;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final left = pearls;

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppTokens.of(context).tint,
          borderRadius: AppRadius.inputBorder,
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.titleSmall)),
            if (left != null) ...[
              const PearlIcon(),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$left',
                style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.secondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The wardrobe of "Gret của tôi": every usable outfit; a tap puts it on or takes it off.
Future<void> showWardrobeSheet(BuildContext context) {
  return showAppBottomSheet<void>(context, builder: (_) => const _WardrobeSheet());
}

class _WardrobeSheet extends ConsumerWidget {
  const _WardrobeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final corner = ref.watch(gretCornerProvider);
    ref.watch(pearlBalanceProvider);
    ref.watch(bestStreakProvider);
    final notifier = ref.read(gretCornerProvider.notifier);
    final owned = [
      for (final item in GretCornerCatalog.items)
        if (notifier.lockOf(item.unlock, id: item.id) == CornerLock.none) item,
    ];
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.cornerWardrobeTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
        // Outfits are drawn on Gret only (spec 004), so the wardrobe always shows Gret.
        CornerPreviewBox(
          height: AppCorner.sheetPreviewHeight,
          radius: AppCorner.sheetPreviewRadius,
          child: CompanionView(
            mood: MascotMood.happy,
            size: AppCorner.sheetMascot,
            outfit: {
              for (final entry in corner.worn.entries)
                entry.key: GretCornerCatalog.itemById(entry.value)!.asset,
            },
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          corner.mascot != MascotSpecies.gret
              ? AppStrings.cornerGretOnly
              : owned.isEmpty
              ? AppStrings.cornerWardrobeEmpty
              : AppStrings.cornerWardrobeHint,
          textAlign: TextAlign.center,
          style: muted,
        ),
        if (owned.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
          CornerGrid(
            columns: 3,
            children: [
              for (final item in owned)
                CornerCard(
                  key: ValueKey('wardrobe-item-${item.id}'),
                  preview: CompanionView(
                    mood: MascotMood.happy,
                    size: AppCorner.cardItem,
                    outfit: {item.slot: item.asset},
                    bob: false,
                  ),
                  name: item.name,
                  status: cornerStatus(
                    unlock: item.unlock,
                    lock: CornerLock.none,
                    activeLabel: corner.worn[item.slot] == item.id
                        ? AppStrings.cornerWearing
                        : null,
                  ),
                  onTap: () => corner.worn[item.slot] == item.id
                      ? notifier.takeOff(item.slot)
                      : notifier.wear(item.id),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        GlassPillButton(
          label: AppStrings.cornerShopMore,
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push(AppRoutes.gretShopFor('wardrobe'));
          },
        ),
      ],
    );
  }
}
