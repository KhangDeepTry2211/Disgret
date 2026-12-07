// 6.4 Small parts of the moments page (spec 038): the initial avatar, a picture from the cache or
// the store, the line the page announces, and running a friends action with an honest message.
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/friends_providers.dart';
import '../../services/auth_service.dart';
import '../../services/friends_service.dart';
import '../../services/friends_store.dart';
import '../../theme/web_theme.dart';

/// What the page says after an action; screen readers announce it.
class WebFriendsNoticeNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void show(String? message) => state = message;
}

final webFriendsNoticeProvider = NotifierProvider<WebFriendsNoticeNotifier, String?>(
  WebFriendsNoticeNotifier.new,
);

/// The words for a failed load or action (as on the phone).
String webFriendsError(Object error) => switch (error) {
  FriendsDenied() => AppStrings.friendsDenied,
  AuthFailure() => AppStrings.friendsSignInAgain,
  _ => AppStrings.friendsFailed,
};

/// Runs [action], reloads the page's data on success and says when it did not work.
Future<bool> webFriendsRun(
  WidgetRef ref,
  Future<void> Function(FriendsService service, String me) action, {
  String? done,
}) async {
  final service = ref.read(friendsServiceProvider);
  final me = ref.read(myUidProvider);
  if (service == null || me == null) return false;
  final actions = ref.read(friendsActionsProvider);
  final notice = ref.read(webFriendsNoticeProvider.notifier);
  try {
    await action(service, me);
    notice.show(done);
    actions.refresh();
    return true;
  } on Exception catch (error) {
    notice.show(webFriendsError(error));
    return false;
  }
}

class WebAvatar extends StatelessWidget {
  const WebAvatar({required this.name, required this.uid, this.size = 40, super.key});

  final String name;
  final String uid;
  final double size;

  static const List<Color> _colors = [
    Color(0xFF3D5BD9),
    Color(0xFFB83B5E),
    Color(0xFF1F7A5C),
    Color(0xFF9A5B13),
    Color(0xFF6B46B8),
  ];

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    final color = _colors[uid.codeUnits.fold(0, (a, b) => a + b) % _colors.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Text(
          initial,
          style: WebType.body(size * .38, weight: FontWeight.w700, color: const Color(0xFFFFFFFF)),
        ),
      ),
    );
  }
}

/// One moment's picture: from the browser's copy, or downloaded once.
class WebMomentImage extends ConsumerWidget {
  const WebMomentImage({
    required this.photo,
    required this.label,
    this.fit = BoxFit.cover,
    super.key,
  });

  final FriendPhoto photo;
  final String label;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final image = ref.watch(friendImageProvider(photo));
    final Uint8List? bytes = image.value;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        semanticLabel: label,
        errorBuilder: (_, _, _) => _missing(p),
      );
    }
    if (image.isLoading) return ColoredBox(color: p.rule);
    return _missing(p);
  }

  Widget _missing(WebPalette p) => ColoredBox(
    color: p.rule,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Text(
          AppStrings.photoLoadFailed,
          textAlign: TextAlign.center,
          style: WebType.body(13, color: p.ink2),
        ),
      ),
    ),
  );
}
