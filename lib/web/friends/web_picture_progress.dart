// 6.4 Progress and refusal words of a picture being prepared (spec 038).
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_friend_strings.dart';
import '../../theme/web_theme.dart';
import '../widgets/web_controls.dart';
import 'web_pictures.dart';

String webPictureProblem(PictureProblem problem) => switch (problem) {
  PictureProblem.unreadable => WebMoments.pictureUnreadable,
  PictureProblem.heic => WebMoments.pictureHeic,
  PictureProblem.tooLarge => WebMoments.pictureTooLarge,
};

/// A bar that moves one third for each stage, with the stage in words.
class WebPictureProgress extends StatelessWidget {
  const WebPictureProgress({required this.stage, this.color, super.key});

  final PictureStage stage;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final words = switch (stage) {
      PictureStage.reading => WebMoments.stageReading,
      PictureStage.shrinking => WebMoments.stageShrinking,
      PictureStage.compressing => WebMoments.stageCompressing,
    };
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(words, style: WebType.body(15, color: color ?? WebPalette.of(context).ink)),
          const SizedBox(height: 10),
          SizedBox(
            width: 200,
            child: WebProgressBar(value: (stage.index + 1) / (PictureStage.values.length + 1)),
          ),
        ],
      ),
    );
  }
}
