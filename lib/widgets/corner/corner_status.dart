// 5.4 Góc của Gret (spec 031 FR-004): what a card says about an outfit, friend, sea or decoration,
// and the words for what is still needed. Pure; unlock rules stay in the providers.
import '../../data/gret_corner_catalog.dart';
import '../../data/study_unlocks.dart';
import '../../l10n/app_strings.dart';
import '../../providers/gret_corner_providers.dart';

/// How the status pill looks. The text always says the state too.
enum CornerStatusKind { inUse, owned, price, locked }

class CornerStatus {
  const CornerStatus(this.kind, this.text, {this.semantics});

  final CornerStatusKind kind;
  final String text;

  /// What screen readers say when [text] alone is not enough (a bare price).
  final String? semantics;
}

/// The status of an entry; [activeLabel] ("Đang mặc") when it is the one in use.
CornerStatus cornerStatus({
  required Unlock unlock,
  required CornerLock lock,
  String? activeLabel,
  StudyFacts facts = const StudyFacts(),
}) {
  if (activeLabel != null) return CornerStatus(CornerStatusKind.inUse, activeLabel);
  return switch (lock) {
    CornerLock.none => CornerStatus(
      CornerStatusKind.owned,
      unlock.kind == UnlockKind.pearls || unlock.isStudy
          ? AppStrings.cornerOwned
          : AppStrings.cornerFree,
    ),
    CornerLock.pearls => CornerStatus(
      CornerStatusKind.price,
      '${unlock.price}',
      semantics: AppStrings.cornerPearls(unlock.price),
    ),
    CornerLock.streak => CornerStatus(
      CornerStatusKind.locked,
      AppStrings.cornerStreak(unlock.amount),
    ),
    CornerLock.premium => const CornerStatus(CornerStatusKind.locked, AppStrings.cornerSoon),
    CornerLock.study => CornerStatus(
      CornerStatusKind.locked,
      studyProgress(unlock, facts, short: true),
    ),
  };
}

/// "2/5 lần đúng giờ", "6,5/10 giờ"… for a friend earned by studying (spec 020); [short] for the
/// cards.
String studyProgress(Unlock unlock, StudyFacts facts, {bool short = false}) {
  final progress = facts.progressOf(unlock);
  final done = progress.floor().clamp(0, unlock.amount);
  return switch (unlock.kind) {
    UnlockKind.onTimeStarts =>
      short
          ? AppStrings.cornerOnTimeShort(done, unlock.amount)
          : AppStrings.cornerOnTimeProgress(done, unlock.amount),
    UnlockKind.interventionReturns =>
      short
          ? AppStrings.cornerReturnsShort(done, unlock.amount)
          : AppStrings.cornerReturnsProgress(done, unlock.amount),
    UnlockKind.focusHours => AppStrings.cornerHoursProgress(
      progress.clamp(0, unlock.amount).toDouble(),
      unlock.amount,
    ),
    _ => AppStrings.cornerDaysProgress(done, unlock.amount),
  };
}

/// What has to be done to earn a friend (spec 020).
String studyNeed(Unlock unlock) => switch (unlock.kind) {
  UnlockKind.onTimeStarts => AppStrings.cornerNeedOnTime(unlock.amount),
  UnlockKind.interventionReturns => AppStrings.cornerNeedReturns(unlock.amount),
  UnlockKind.focusHours => AppStrings.cornerNeedHours(unlock.amount),
  _ => AppStrings.cornerNeedDays(unlock.amount),
};

String rarityLabel(Rarity rarity) => switch (rarity) {
  Rarity.common => AppStrings.rarityCommon,
  Rarity.rare => AppStrings.rarityRare,
  Rarity.special => AppStrings.raritySpecial,
};

String slotLabel(OutfitSlot slot) => switch (slot) {
  OutfitSlot.head => AppStrings.slotHead,
  OutfitSlot.eyes => AppStrings.slotEyes,
  OutfitSlot.neck => AppStrings.slotNeck,
  OutfitSlot.body => AppStrings.slotBody,
  OutfitSlot.back => AppStrings.slotBack,
};
