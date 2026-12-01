// 6.4 Gửi ảnh (spec 034 US3; SendPhoto board): a photo from the phone's camera or gallery, a label
// the app makes from a saved session or milestone, an optional short caption, the chosen friends
// and a reminder not to show documents. Nothing leaves the phone before "Gửi".
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/friends_rules.dart';
import '../../data/models/friends.dart';
import '../../l10n/app_strings.dart';
import '../../providers/app_providers.dart';
import '../../providers/friends_providers.dart';
import '../../providers/term_providers.dart';
import '../../router/app_router.dart';
import '../../services/friends_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/friends/friend_widgets.dart';
import '../../widgets/friends/person_menu.dart';
import '../../widgets/ui/ui.dart';

class FriendsPostScreen extends ConsumerStatefulWidget {
  const FriendsPostScreen({this.milestoneId, super.key});

  /// The milestone to show off: its label is preselected and its photo offered.
  final String? milestoneId;

  @override
  ConsumerState<FriendsPostScreen> createState() => _FriendsPostScreenState();
}

class _FriendsPostScreenState extends ConsumerState<FriendsPostScreen> {
  final _caption = TextEditingController();
  Uint8List? _picture;
  int? _label;

  /// Friends left out; everyone is chosen at first.
  final Set<String> _leftOut = {};
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final id = widget.milestoneId;
    if (id != null) _picture = ref.read(milestoneRepositoryProvider).photo(id);
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick(PhotoFrom from) async {
    setState(() => _error = null);
    try {
      final bytes = await ref.read(photoPickerProvider)(from);
      if (bytes != null && mounted) setState(() => _picture = bytes);
    } on PlatformException {
      if (!mounted) return;
      setState(
        () => _error = from == PhotoFrom.camera
            ? AppStrings.postCameraFailed
            : AppStrings.postPickFailed,
      );
    }
  }

  Future<void> _send(LabelOption option, List<String> recipients) async {
    final service = ref.read(friendsServiceProvider);
    final me = ref.read(myUidProvider);
    final picture = _picture;
    if (_busy || service == null || me == null || picture == null) return;
    final actions = ref.read(friendsActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await service.send(
        me: me,
        picture: picture,
        label: option.label,
        recipients: recipients,
        caption: _caption.text,
      );
    } on SendRefused catch (refused) {
      error = switch (refused.problem) {
        SendProblem.dailyLimit => AppStrings.postDailyLimit,
        SendProblem.noRecipient => AppStrings.postNeedRecipient,
        SendProblem.noLabel => AppStrings.postNoLabel,
        SendProblem.captionTooLong || null => AppStrings.postBadPicture,
      };
    } on Exception {
      error = AppStrings.postFailed;
    }
    if (!mounted) return;
    if (error != null) {
      // The photo and caption stay, so sending can be tried again.
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    actions.refresh();
    messenger.showSnackBar(const SnackBar(content: Text(AppStrings.postSent)));
    router.canPop() ? router.pop() : router.go(AppRoutes.friends);
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(friendsOverviewProvider);
    final options = FriendsRules.labelOptions(
      sessions: ref.watch(allSessionsProvider),
      milestones: ref.watch(milestonesProvider),
      now: ref.watch(clockProvider)(),
    );
    final wanted = options.indexWhere((item) => item.milestoneId == widget.milestoneId);
    final chosen = options.isEmpty
        ? null
        : options[(_label ?? (widget.milestoneId != null && wanted >= 0 ? wanted : 0)).clamp(
            0,
            options.length - 1,
          )];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const GlassAppBar(title: Text(AppStrings.postTitle)),
      body: SkyBackdrop(
        child: SafeArea(
          child: GlassScope(
            blur: false,
            child: overview.when(
              skipLoadingOnReload: true,
              loading: () => const SkeletonCards(padding: EdgeInsets.all(AppSpacing.md)),
              error: (error, _) => Center(
                child: FriendsProblem(
                  error: error,
                  onRetry: ref.read(friendsActionsProvider).reload,
                ),
              ),
              data: (people) {
                if (people == null) {
                  return _Blocked(
                    title: AppStrings.postTitle,
                    message: AppStrings.postNeedJoin,
                    action: AppStrings.postOpenFriends,
                    onPressed: () => context.go(AppRoutes.friends),
                  );
                }
                if (people.friends.isEmpty) {
                  return _Blocked(
                    title: AppStrings.feedNoFriends,
                    message: AppStrings.postNeedFriends,
                    action: AppStrings.friendsAdd,
                    onPressed: () => context.pushReplacement(AppRoutes.friendsManage),
                  );
                }
                if (chosen == null) {
                  return _Blocked(
                    title: AppStrings.postNoLabelTitle,
                    message: AppStrings.postNoLabel,
                    action: AppStrings.close,
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go(AppRoutes.friends),
                  );
                }
                return _form(context, people, options, chosen);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(
    BuildContext context,
    FriendsOverview people,
    List<LabelOption> options,
    LabelOption chosen,
  ) {
    final theme = Theme.of(context);
    final recipients = [
      for (final uid in people.friends)
        if (!_leftOut.contains(uid)) uid,
    ];
    final camera = ref.watch(cameraAvailableProvider);
    final picture = _picture;

    return Column(
      children: [
        Expanded(
          child: ListView(
            key: const ValueKey('friends-post'),
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppFriends.photoRadius),
                child: AspectRatio(
                  aspectRatio: AppFriends.previewAspect,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (picture == null)
                        ColoredBox(color: AppTokens.of(context).tint)
                      else
                        Image.memory(
                          picture,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          semanticLabel: AppStrings.postPreview,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(
                              AppIcons.brokenPhoto,
                              semanticLabel: AppStrings.photoLoadFailed,
                            ),
                          ),
                        ),
                      if (picture == null)
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (camera) ...[
                                GradientPillButton(
                                  label: AppStrings.postTake,
                                  height: AppButton.compact,
                                  onPressed: () => _pick(PhotoFrom.camera),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                              GlassPillButton(
                                label: AppStrings.postPick,
                                icon: AppIcons.photoLibrary,
                                onPressed: () => _pick(PhotoFrom.library),
                              ),
                            ],
                          ),
                        ),
                      Positioned(
                        left: AppSpacing.sm,
                        right: AppSpacing.sm,
                        bottom: AppSpacing.sm,
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: LabelChip(chosen.label),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (picture != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy ? null : () => setState(() => _picture = null),
                    child: const Text(AppStrings.postChange),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              const FriendsHint(AppStrings.postLabel),
              if (options.length > 1) ...[
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (var i = 0; i < options.length; i++)
                      ChoiceChip(
                        label: Text(labelText(options[i].label)),
                        selected: identical(options[i], chosen),
                        onSelected: (_) => setState(() => _label = i),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              TextField(
                key: const ValueKey('friends-caption'),
                controller: _caption,
                maxLength: FriendsRules.captionMax,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: AppStrings.postCaption),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(child: Text(AppStrings.postTo, style: theme.textTheme.titleSmall)),
                  FilterChip(
                    label: const Text(AppStrings.postEveryone),
                    selected: _leftOut.isEmpty,
                    onSelected: (all) =>
                        setState(() => all ? _leftOut.clear() : _leftOut.addAll(people.friends)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final uid in people.friends)
                    _Recipient(
                      key: ValueKey('recipient-$uid'),
                      profile: people.profiles[uid],
                      selected: !_leftOut.contains(uid),
                      onTap: () => setState(
                        () => _leftOut.contains(uid) ? _leftOut.remove(uid) : _leftOut.add(uid),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const FriendsHint(AppStrings.postFootnote),
              const SizedBox(height: AppSpacing.sm),
              GlassCard(
                child: Row(
                  children: [
                    Icon(AppIcons.documents, color: theme.colorScheme.secondary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        AppStrings.postDocumentWarning,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                    ),
                  ),
                ),
              GradientPillButton(
                label: AppStrings.postSend,
                height: AppButton.compact,
                onPressed: _busy || picture == null || recipients.isEmpty
                    ? null
                    : () => _send(chosen, recipients),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A friend to send to (SendPhoto board). Chosen: a check on the avatar and full strength, so the
/// state is not told by colour alone.
class _Recipient extends StatelessWidget {
  const _Recipient({required this.profile, required this.selected, required this.onTap, super.key});

  final ShareProfile? profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = personName(profile);
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        onTap: onTap,
        child: SizedBox(
          width: AppFriends.avatar,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  Opacity(
                    opacity: selected ? 1 : AppFriends.unchosen,
                    child: FriendAvatar(profile),
                  ),
                  if (selected)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: AppFriends.badge,
                        height: AppFriends.badge,
                        decoration: BoxDecoration(
                          gradient: AppTokens.of(context).buttonGradient,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          AppIcons.done,
                          size: AppSpacing.md,
                          color: AppColors.onNavy,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Why posting is not possible now, with the one thing to do about it.
class _Blocked extends StatelessWidget {
  const _Blocked({
    required this.title,
    required this.message,
    required this.action,
    required this.onPressed,
  });

  final String title;
  final String message;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Text(message, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GradientPillButton(label: action, height: AppButton.compact, onPressed: onPressed),
      ],
    );
  }
}
