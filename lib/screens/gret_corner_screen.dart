// 5.4 Gret của tôi (spec 031, Wardrobe board): the companion in the chosen sea, what is in use,
// the wardrobe and the way into the shop (specs 004, 014, ADR-0009). Pearls are earned only by
// studying.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/gret_corner_catalog.dart';
import '../data/mascot_mood.dart';
import '../data/mascot_species.dart';
import '../data/sea_time.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/gret_corner_providers.dart';
import '../providers/sea_providers.dart';
import '../router/app_router.dart';
import '../theme/app_theme.dart';
import '../widgets/corner/corner_sheets.dart';
import '../widgets/corner/corner_widgets.dart';
import '../widgets/mascot/companion_view.dart';
import '../widgets/sea/sea_scene.dart';
import '../widgets/ui/ui.dart';
import 'gret_shop_screen.dart';

class GretCornerScreen extends ConsumerStatefulWidget {
  const GretCornerScreen({super.key});

  @override
  ConsumerState<GretCornerScreen> createState() => _GretCornerScreenState();
}

class _GretCornerScreenState extends ConsumerState<GretCornerScreen> {
  /// The sea shown in the picture; may be a locked one the user is only looking at.
  SeaPlace? _preview;

  Future<void> _browse(int step) async {
    final seas = GretCornerCatalog.seas;
    final current = _preview ?? ref.read(gretCornerProvider).sea;
    final index = seas.indexWhere((sea) => sea.place == current);
    final next = seas[(index + step) % seas.length].place;
    setState(() => _preview = next);
    // Browsing to an open sea chooses it; a locked one is only previewed.
    await ref.read(gretCornerProvider.notifier).chooseSea(next);
  }

  void _openShop(GretShopTab tab) {
    // The shop may change the sea, so the picture follows the choice again.
    setState(() => _preview = null);
    context.push(AppRoutes.gretShopFor(tab.name));
  }

  @override
  Widget build(BuildContext context) {
    final corner = ref.watch(gretCornerProvider);
    final isNight = SeaTime.isNight(ref.watch(clockProvider)());
    final mascot = GretCornerCatalog.mascotOf(corner.mascot);
    final sea = GretCornerCatalog.seaOf(corner.sea);
    final worn = [for (final id in corner.worn.values) ?GretCornerCatalog.itemById(id)];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: GlassAppBar(
        title: const Text(AppStrings.cornerTitle),
        actions: [PearlChip(pearls: ref.watch(pearlBalanceProvider))],
      ),
      body: SkyBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              _Picture(
                place: _preview ?? corner.sea,
                onPrevious: () => _browse(-1),
                onNext: () => _browse(1),
              ),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              _Row(
                key: const ValueKey('corner-row-mascot'),
                label: AppStrings.cornerRowMascot,
                value: mascot.name,
                thumbs: [
                  CompanionView(
                    mood: MascotMood.happy,
                    size: AppCorner.thumb,
                    species: corner.mascot,
                    bob: false,
                  ),
                ],
                onTap: () => _openShop(GretShopTab.mascots),
              ),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              _Row(
                key: const ValueKey('corner-row-outfit'),
                label: AppStrings.cornerRowOutfit,
                value: worn.isEmpty
                    ? AppStrings.cornerNothingWorn
                    : worn.map((item) => item.name).join(', '),
                thumbs: [
                  for (final item in worn.take(AppCorner.rowThumbs))
                    CompanionView(
                      mood: MascotMood.happy,
                      size: AppCorner.thumb,
                      outfit: {item.slot: item.asset},
                      bob: false,
                    ),
                ],
                onTap: () => showWardrobeSheet(context),
              ),
              const SizedBox(height: AppSpacing.sm + AppSpacing.xs),
              _Row(
                key: const ValueKey('corner-row-scene'),
                label: AppStrings.cornerRowScene,
                value: sea.name,
                thumbs: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppCorner.thumbRadius),
                    child: SeaPicture(place: corner.sea, isNight: isNight),
                  ),
                ],
                onTap: () => _openShop(GretShopTab.sea),
              ),
              const SizedBox(height: AppSpacing.md),
              GradientPillButton(
                label: AppStrings.cornerEnterShop,
                trailingIcon: AppIcons.next,
                height: AppButton.compact,
                onPressed: () => _openShop(GretShopTab.wardrobe),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The current look in the previewed sea, with arrows to browse the seas.
class _Picture extends ConsumerWidget {
  const _Picture({required this.place, required this.onPrevious, required this.onNext});

  final SeaPlace place;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(gretLookProvider);
    final sea = ref.watch(seaStateProvider);
    final info = GretCornerCatalog.seaOf(place);
    ref.watch(bestStreakProvider);
    ref.watch(pearlBalanceProvider);
    final lock = ref.read(gretCornerProvider.notifier).lockOf(info.unlock, id: info.id);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppCorner.heroRadius),
      child: SizedBox(
        height: AppCorner.heroHeight,
        child: SeaScene(
          clarity: sea.clarity,
          mood: MascotMood.happy,
          variant: SeaSceneVariant.full,
          look: GretLook(
            species: look.species,
            outfit: look.outfit,
            place: place,
            decor: look.decor,
          ),
          // A Builder, so both the chip and its text take the sky's colours that the scene sets.
          overlay: Builder(
            builder: (context) {
              final sky = Theme.of(context);
              return DecoratedBox(
                decoration: ShapeDecoration(
                  color: sky.colorScheme.surface,
                  shape: const StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (lock != CornerLock.none) ...[
                        const Icon(AppIcons.lock, size: AppSpacing.md),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      Flexible(
                        child: Text(switch (lock) {
                          CornerLock.none => info.name,
                          CornerLock.pearls =>
                            '${info.name} · ${AppStrings.cornerPearls(info.unlock.price)}',
                          _ => '${info.name} · ${AppStrings.cornerSeaLocked(info.unlock.amount)}',
                        }, style: sky.textTheme.labelLarge),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          foreground: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RoundIconButton(
                  icon: AppIcons.previous,
                  tooltip: AppStrings.cornerPreviousSea,
                  variant: RoundIconVariant.onDark,
                  onPressed: onPrevious,
                ),
                RoundIconButton(
                  icon: AppIcons.next,
                  tooltip: AppStrings.cornerNextSea,
                  variant: RoundIconVariant.onDark,
                  onPressed: onNext,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A glass row: what it is, what is in use, small pictures and a chevron.
class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.thumbs,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final List<Widget> thumbs;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return CornerTile(
      onTap: onTap,
      radius: AppCorner.rowRadius,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppCorner.rowHeight - AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: theme.textTheme.labelMedium?.copyWith(color: muted)),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            for (final thumb in thumbs) ...[
              const SizedBox(width: AppSpacing.sm),
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: AppCorner.thumb,
                  child: CornerThumb(child: thumb),
                ),
              ),
            ],
            const SizedBox(width: AppSpacing.sm),
            Icon(AppIcons.next, color: muted),
          ],
        ),
      ),
    );
  }
}
