// 6.4 "Tạo nhóm" (spec 038 T110, board WebGroupNew): name, colour, who can join, and the first
// achievements with their accessories. The founder is the only admin until members join.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/group_rules.dart';
import '../../data/models/friends.dart';
import '../../data/models/groups.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/friends_providers.dart';
import '../../providers/groups_providers.dart';
import '../../theme/web_theme.dart';
import '../friends/web_friend_parts.dart';
import '../shell/web_tabs.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_form.dart';
import '../widgets/web_page.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sheet.dart';
import 'web_achievement_editor.dart';
import 'web_group_parts.dart';

class WebGroupNewScreen extends ConsumerWidget {
  const WebGroupNewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => WebSharingGate(
    title: WebGroups.createTitle,
    builder: (me) => _Form(me: me),
  );
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.me});

  final ShareProfile me;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final TextEditingController _name = TextEditingController();
  final List<AchievementDraft> _drafts = [AchievementDraft()];
  GroupColor _color = GroupColor.blue;
  int _joinMode = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  Future<void> _create() async {
    final service = ref.read(groupsServiceProvider);
    final me = ref.read(myUidProvider);
    if (_busy || service == null || me == null) return;
    // A blank card left as it was is not an achievement.
    final drafts = [..._drafts.where((d) => !d.isUntouched)];
    final problem = !GroupRules.isValidName(_name.text)
        ? WebGroups.badName
        : drafts.every((d) => d.isValid)
        ? null
        : WebGroups.badAchievement;
    setState(() {
      _error = problem;
      _busy = problem == null;
    });
    if (problem != null) return;
    try {
      final id = await service.create(
        me: me,
        myName: widget.me.shareName,
        name: _name.text,
        color: _color,
        joinMode: JoinMode.values[_joinMode],
        achievements: [
          for (final (i, d) in drafts.indexed)
            service.newAchievement(
              title: d.title.text,
              type: d.type,
              threshold: d.threshold,
              grade: d.minGrade,
              itemId: d.itemId,
              order: i,
            ),
        ],
      );
      ref.invalidate(myGroupsProvider);
      if (mounted) context.go(WebRoutes.group(id));
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = webFriendsError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 1100;
    final soft = WebType.body(14, color: p.ink2);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(text, style: WebType.display(22, color: p.ink)),
    );

    final info = WebSheet(
      semanticLabel: WebGroups.info,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(WebGroups.info),
          Row(
            children: [
              WebGroupBadge(name: _name.text, color: _color, size: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  label: WebGroups.color,
                  container: true,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final color in GroupColor.values)
                        WebPressable(
                          semanticLabel: WebGroups.colors[color.index],
                          selected: _color == color,
                          onTap: () => setState(() => _color = color),
                          builder: (context, hovered) => Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: webGroupColor(color),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _color == color ? p.ink : const Color(0x00000000),
                                width: 3,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: GroupRules.nameMax,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: WebGroups.name, counterText: ''),
          ),
          const SizedBox(height: 14),
          Text(WebGroups.whoJoins, style: soft),
          const SizedBox(height: 6),
          // Pills wrap where a segmented track would not fit the column.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, label) in WebGroups.joinModes.indexed)
                WebPill(
                  label: label,
                  selected: _joinMode == i,
                  onTap: () => setState(() => _joinMode = i),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(WebGroups.createRules, style: soft),
          const SizedBox(height: 8),
          Text(WebGroups.friendsSeeGroups, style: soft),
          const SizedBox(height: 8),
          Text(WebGroups.intro, style: soft),
        ],
      ),
    );
    final achievements = WebSheet(
      semanticLabel: WebGroups.achievements,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(WebGroups.achievements),
          for (final draft in _drafts)
            WebAchievementEditor(
              key: ObjectKey(draft),
              draft: draft,
              onChanged: () => setState(() {}),
              onRemove: () => setState(() {
                _drafts.remove(draft);
                // Disposed after the frame, when its fields are gone.
                WidgetsBinding.instance.addPostFrameCallback((_) => draft.dispose());
              }),
            ),
          if (_drafts.length < GroupRules.maxAchievements)
            WebButton(
              label: WebGroups.addAchievement,
              kind: WebButtonKind.outline,
              icon: Icons.add_rounded,
              onPressed: () => setState(() => _drafts.add(AchievementDraft())),
            ),
        ],
      ),
    );
    final preview = WebSheet(
      semanticLabel: WebGroups.preview,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          heading(WebGroups.preview),
          WebItemPicture(itemId: _drafts.isEmpty ? '' : _drafts.last.itemId, size: 150),
          const SizedBox(height: 10),
          Text(WebGroups.previewNote, textAlign: TextAlign.center, style: soft),
          WebStatus(_error),
          const SizedBox(height: 14),
          WebButton(
            label: WebGroups.create,
            kind: WebButtonKind.accent,
            onPressed: _busy ? null : _create,
          ),
        ],
      ),
    );
    return WebPage(
      title: WebGroups.createTitle,
      eyebrow: WebGroups.createLead,
      children: [
        if (narrow || MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              info,
              const SizedBox(height: WebSpacing.gap),
              achievements,
              const SizedBox(height: WebSpacing.gap),
              preview,
            ],
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 380, child: info),
              const SizedBox(width: WebSpacing.gap),
              Expanded(child: achievements),
              const SizedBox(width: WebSpacing.gap),
              SizedBox(width: 260, child: preview),
            ],
          ),
      ],
    );
  }
}
