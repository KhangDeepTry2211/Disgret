// 5.4 Cửa hàng (spec 031, Shop, ShopOutfits and ShopScenes boards): friends, outfits and seas
// with the pearls earned by studying (spec 004, ADR-0009). Seas also hold the home decorations
// (spec 021) and the café look. The catalog and the rules live in lib/data and the providers.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/gret_corner_catalog.dart';
import '../data/mascot_mood.dart';
import '../data/mascot_species.dart';
import '../data/sea_cafe.dart';
import '../data/sea_time.dart';
import '../l10n/app_strings.dart';
import '../providers/app_providers.dart';
import '../providers/gret_corner_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/cafe/cafe_diorama_painter.dart';
import '../widgets/cafe/sea_cafe_painter.dart';
import '../widgets/corner/corner_sheets.dart';
import '../widgets/corner/corner_status.dart';
import '../widgets/corner/corner_widgets.dart';
import '../widgets/mascot/companion_view.dart';
import '../widgets/ui/ui.dart';

/// The shop's tabs, named in the route (`?tab=`).
enum GretShopTab { mascots, wardrobe, sea }

class GretShopScreen extends ConsumerStatefulWidget {
  const GretShopScreen({this.initialTab = GretShopTab.wardrobe, super.key});

  final GretShopTab initialTab;

  @override
  ConsumerState<GretShopScreen> createState() => _GretShopScreenState();
}

class _GretShopScreenState extends ConsumerState<GretShopScreen> {
  late GretShopTab _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: GlassAppBar(
        title: const Text(AppStrings.cornerShop),
        actions: [PearlChip(pearls: ref.watch(pearlBalanceProvider))],
      ),
      body: SkyBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: PillSegments<GretShopTab>(
                  options: const [
                    (GretShopTab.mascots, AppStrings.cornerTabMascots),
                    (GretShopTab.wardrobe, AppStrings.cornerTabWardrobe),
                    (GretShopTab.sea, AppStrings.cornerTabSea),
                  ],
                  selected: _tab,
                  onSelected: (tab) => setState(() => _tab = tab),
                ),
              ),
              // Many cards scroll here, so their glass is solid instead of blurred.
              Expanded(
                child: GlassScope(
                  blur: false,
                  child: switch (_tab) {
                    GretShopTab.mascots => const _MascotTab(),
                    GretShopTab.wardrobe => const _WardrobeTab(),
                    GretShopTab.sea => const _SeaTab(),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

EdgeInsets _listPadding(BuildContext context) => EdgeInsets.fromLTRB(
  AppSpacing.md,
  AppSpacing.sm,
  AppSpacing.md,
  AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
);

// ---------- Linh vật ----------

class _MascotTab extends ConsumerWidget {
  const _MascotTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final corner = ref.watch(gretCornerProvider);
    ref.watch(pearlBalanceProvider);
    final facts = ref.watch(studyFactsProvider);
    final notifier = ref.read(gretCornerProvider.notifier);

    return ListView(
      key: const ValueKey('corner-mascot-list'),
      padding: _listPadding(context),
      children: [
        CornerGrid(
          columns: 2,
          children: [
            for (final mascot in GretCornerCatalog.mascots)
              CornerCard(
                key: ValueKey('corner-mascot-${mascot.species.name}'),
                preview: CompanionView(
                  mood: MascotMood.happy,
                  size: AppCorner.cardMascot,
                  species: mascot.species,
                  bob: false,
                ),
                name: mascot.name,
                status: cornerStatus(
                  unlock: mascot.unlock,
                  lock: notifier.lockOf(mascot.unlock, id: mascot.id),
                  activeLabel: corner.mascot == mascot.species ? AppStrings.cornerInUse : null,
                  facts: facts,
                ),
                onTap: () => showCornerEntrySheet(
                  context,
                  id: mascot.id,
                  name: mascot.name,
                  detail: mascot.kind,
                  // A friend already earned greets with love (spec 020).
                  preview: CompanionView(
                    mood: notifier.lockOf(mascot.unlock, id: mascot.id) == CornerLock.none
                        ? MascotMood.love
                        : MascotMood.happy,
                    size: AppCorner.sheetMascot,
                    species: mascot.species,
                  ),
                  unlock: mascot.unlock,
                  inUse: (state) => state.mascot == mascot.species,
                  useLabel: AppStrings.cornerChoose,
                  onUse: () async => notifier.chooseMascot(mascot.species),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------- Tủ đồ ----------

class _WardrobeTab extends ConsumerStatefulWidget {
  const _WardrobeTab();

  @override
  ConsumerState<_WardrobeTab> createState() => _WardrobeTabState();
}

class _WardrobeTabState extends ConsumerState<_WardrobeTab> {
  /// The position shown; null shows all.
  OutfitSlot? _slot;

  /// The item last tapped, tried on in the box without owning it.
  CornerItem? _trying;

  static const List<OutfitSlot> _filters = [
    OutfitSlot.head,
    OutfitSlot.eyes,
    OutfitSlot.neck,
    OutfitSlot.body,
    OutfitSlot.back,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final corner = ref.watch(gretCornerProvider);
    ref.watch(pearlBalanceProvider);
    ref.watch(bestStreakProvider);
    final notifier = ref.read(gretCornerProvider.notifier);
    final trying = _trying;
    final worn = [for (final id in corner.worn.values) GretCornerCatalog.itemById(id)?.name]
        .nonNulls
        .join(', ');
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return ListView(
      key: const ValueKey('corner-outfit-list'),
      padding: _listPadding(context),
      children: [
        CornerPreviewBox(
          key: const ValueKey('corner-try-on'),
          height: AppCorner.tryOnHeight,
          chip: trying != null && corner.worn[trying.slot] != trying.id
              ? AppStrings.cornerTrying(trying.name)
              : worn.isEmpty
              ? AppStrings.cornerNothingWorn
              : AppStrings.cornerWornList(worn),
          child: CompanionView(
            mood: MascotMood.happy,
            size: AppCorner.tryOnMascot,
            outfit: {
              for (final entry in corner.worn.entries)
                entry.key: GretCornerCatalog.itemById(entry.value)!.asset,
              if (trying != null) trying.slot: trying.asset,
            },
          ),
        ),
        if (corner.mascot != MascotSpecies.gret) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(AppStrings.cornerGretOnly, style: muted),
        ],
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            for (final slot in [null, ..._filters])
              ChoiceChip(
                key: ValueKey('corner-filter-${slot?.name ?? 'all'}'),
                label: Text(slot == null ? AppStrings.cornerFilterAll : slotLabel(slot)),
                selected: _slot == slot,
                showCheckmark: true,
                onSelected: (_) => setState(() => _slot = slot),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        CornerGrid(
          columns: 3,
          children: [
            for (final item in GretCornerCatalog.items)
              if (_slot == null || item.slot == _slot)
                CornerCard(
                  key: ValueKey('corner-item-${item.id}'),
                  preview: CompanionView(
                    mood: MascotMood.happy,
                    size: AppCorner.cardItem,
                    outfit: {item.slot: item.asset},
                    bob: false,
                  ),
                  name: item.name,
                  status: cornerStatus(
                    unlock: item.unlock,
                    lock: notifier.lockOf(item.unlock, id: item.id),
                    activeLabel: corner.worn[item.slot] == item.id
                        ? AppStrings.cornerWearing
                        : null,
                  ),
                  onTap: () {
                    setState(() => _trying = item);
                    showCornerEntrySheet(
                      context,
                      id: item.id,
                      name: item.name,
                      detail: AppStrings.cornerOutfitDetail(
                        slotLabel(item.slot),
                        rarityLabel(item.rarity),
                      ),
                      preview: CompanionView(
                        mood: MascotMood.happy,
                        size: AppCorner.sheetMascot,
                        outfit: {item.slot: item.asset},
                      ),
                      unlock: item.unlock,
                      inUse: (state) => state.worn[item.slot] == item.id,
                      useLabel: AppStrings.cornerWear,
                      onUse: () async => notifier.wear(item.id),
                      onStopUsing: () => notifier.takeOff(item.slot),
                    );
                  },
                ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(AppStrings.cornerPearlsHint, textAlign: TextAlign.center, style: muted),
      ],
    );
  }
}

// ---------- Biển ----------

class _SeaTab extends ConsumerWidget {
  const _SeaTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final corner = ref.watch(gretCornerProvider);
    ref.watch(pearlBalanceProvider);
    ref.watch(bestStreakProvider);
    final notifier = ref.read(gretCornerProvider.notifier);
    final isNight = SeaTime.isNight(ref.watch(clockProvider)());
    final muted = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return ListView(
      key: const ValueKey('corner-sea-list'),
      padding: _listPadding(context),
      children: [
        for (final sea in GretCornerCatalog.seas) ...[
          Builder(
            builder: (context) {
              final lock = notifier.lockOf(sea.unlock, id: sea.id);
              final chosen = corner.sea == sea.place;
              final picture = ClipRRect(
                borderRadius: BorderRadius.circular(AppCorner.pictureRadius),
                child: SizedBox(
                  height: AppCorner.seaPictureHeight,
                  width: double.infinity,
                  child: SeaPicture(place: sea.place, isNight: isNight),
                ),
              );
              return CornerTile(
                key: ValueKey('corner-sea-${sea.place.name}'),
                selected: chosen,
                // An open sea is chosen at once; everything else opens the sheet.
                onTap: () => lock == CornerLock.none && !chosen
                    ? notifier.chooseSea(sea.place)
                    : showCornerEntrySheet(
                        context,
                        id: sea.id,
                        name: sea.name,
                        detail: AppStrings.cornerTabSea,
                        preview: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppCorner.pictureRadius),
                            child: SeaPicture(place: sea.place, isNight: isNight),
                          ),
                        ),
                        unlock: sea.unlock,
                        inUse: (state) => state.sea == sea.place,
                        useLabel: AppStrings.cornerChoose,
                        onUse: () async => notifier.chooseSea(sea.place),
                      ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeSemantics(child: picture),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(sea.name, style: theme.textTheme.titleMedium),
                              Text(switch (sea.unlock.kind) {
                                UnlockKind.pearls => AppStrings.cornerSeaByPearls,
                                UnlockKind.streak => AppStrings.cornerSeaByStreak,
                                _ => AppStrings.cornerSeaDefault,
                              }, style: muted),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        // Bounded, so a long lock text cannot squeeze the name out.
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: AppCorner.seaPillWidth),
                          child: CornerPill(
                            cornerStatus(
                              unlock: sea.unlock,
                              lock: lock,
                              activeLabel: chosen ? AppStrings.cornerInUse : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm + 2),
        ],
        // Decorations for Gret's home (spec 021).
        const SizedBox(height: AppSpacing.sm),
        Text(AppStrings.cornerDecorTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(AppStrings.cornerDecorHint, style: muted),
        const SizedBox(height: AppSpacing.sm),
        CornerGrid(
          columns: 3,
          children: [
            for (final decoration in GretCornerCatalog.decorations)
              CornerCard(
                key: ValueKey('corner-decor-${decoration.id}'),
                preview: SvgPicture.asset(decoration.asset, height: AppCorner.cardItem),
                name: decoration.name,
                status: cornerStatus(
                  unlock: decoration.unlock,
                  lock: notifier.lockOf(decoration.unlock, id: decoration.id),
                  activeLabel: corner.decor[decoration.spot] == decoration.id
                      ? AppStrings.cornerPlaced
                      : null,
                ),
                onTap: () => showCornerEntrySheet(
                  context,
                  id: decoration.id,
                  name: decoration.name,
                  detail: AppStrings.cornerDecorDetail,
                  preview: SvgPicture.asset(decoration.asset, height: AppCorner.sheetMascot),
                  unlock: decoration.unlock,
                  inUse: (state) => state.decor[decoration.spot] == decoration.id,
                  useLabel: AppStrings.cornerPlace,
                  stopLabel: AppStrings.cornerPutAway,
                  onUse: () async => notifier.placeDecoration(decoration.id),
                  onStopUsing: () async => notifier.removeDecoration(decoration.spot),
                ),
              ),
          ],
        ),
        // How Quán San Hô looks during café sessions (spec 021).
        const SizedBox(height: AppSpacing.md),
        Text(AppStrings.cornerCafeTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        PillSegments<CafeLook>(
          options: const [
            (CafeLook.cosy, AppStrings.cafeCosy),
            (CafeLook.diorama, AppStrings.cafeDiorama),
          ],
          selected: corner.cafeLook,
          onSelected: notifier.chooseCafeLook,
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadius.cardBorder,
          child: SizedBox(
            height: AppCorner.cafePreviewHeight,
            child: CustomPaint(
              key: ValueKey('corner-cafe-preview-${corner.cafeLook.name}'),
              size: Size.infinite,
              painter: corner.cafeLook == CafeLook.cosy
                  ? SeaCafePainter(isNight: isNight)
                  : CafeDioramaPainter(isNight: isNight),
            ),
          ),
        ),
      ],
    );
  }
}
