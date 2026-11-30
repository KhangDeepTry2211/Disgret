// 5.3 Gret và biển sống: what a mood is called and what Gret says in it (spec 003). The drawings
// live in gret_view.dart and friend_view.dart (spec 030).
import '../../data/mascot_mood.dart';
import '../../l10n/app_strings.dart';

export '../../data/mascot_species.dart' show MascotSpecies, MascotStyle;

class MascotLook {
  MascotLook._();

  /// Short Vietnamese description of the mood for screen readers.
  static String moodLabel(MascotMood mood) => switch (mood) {
    MascotMood.happy => AppStrings.moodHappy,
    MascotMood.neutral => AppStrings.moodNeutral,
    MascotMood.sad => AppStrings.moodSad,
    MascotMood.focused => AppStrings.moodFocused,
    MascotMood.sleeping => AppStrings.moodSleeping,
    MascotMood.celebrating => AppStrings.moodCelebrating,
    MascotMood.love => AppStrings.moodLove,
    MascotMood.surprised => AppStrings.moodSurprised,
    MascotMood.proud => AppStrings.moodProud,
    MascotMood.wink => AppStrings.moodWink,
  };

  /// What Gret can say in this mood when tapped.
  static List<String> lines(MascotMood mood) => switch (mood) {
    MascotMood.happy => AppStrings.gretHappy,
    MascotMood.neutral => AppStrings.gretNeutral,
    MascotMood.sad => AppStrings.gretSad,
    MascotMood.focused => AppStrings.gretFocused,
    MascotMood.sleeping => AppStrings.gretSleeping,
    MascotMood.celebrating => AppStrings.gretCelebrating,
    MascotMood.love => AppStrings.gretLove,
    MascotMood.surprised => AppStrings.gretSurprised,
    MascotMood.proud => AppStrings.gretProud,
    MascotMood.wink => AppStrings.gretWink,
  };
}
