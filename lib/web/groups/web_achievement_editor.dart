// 6.4 One achievement being set up (spec 038, board WebGroupNew): title, how it is earned with its
// numbers, and the accessory it gives. Only admins reach this.
import 'package:material_ui/material_ui.dart';

import '../../data/group_rules.dart';
import '../../data/models/groups.dart';
import '../../l10n/web_group_strings.dart';
import '../../theme/web_theme.dart';
import '../widgets/web_button.dart';
import 'web_group_parts.dart';

class AchievementDraft {
  AchievementDraft({Achievement? from}) {
    if (from == null) return;
    title.text = from.title;
    type = from.type;
    itemId = from.itemId;
    if (from.type == AchievementType.countGte) {
      count.text = webGrade(from.threshold);
      grade.text = webGrade(from.grade);
    } else if (from.type == AchievementType.avgGte) {
      average.text = webGrade(from.threshold);
    }
  }

  final TextEditingController title = TextEditingController();
  final TextEditingController count = TextEditingController(text: '3');
  final TextEditingController grade = TextEditingController(text: '10');
  final TextEditingController average = TextEditingController(text: '9');
  AchievementType type = AchievementType.countGte;
  String itemId = 'bow';

  double get threshold => switch (type) {
    AchievementType.countGte => webParseGrade(count.text) ?? -1,
    AchievementType.avgGte => webParseGrade(average.text) ?? -1,
    AchievementType.allPass => 0,
  };

  double get minGrade => type == AchievementType.countGte ? webParseGrade(grade.text) ?? -1 : 0;

  /// Nothing was changed: a group may be created without achievements.
  bool get isUntouched =>
      title.text.trim().isEmpty &&
      type == AchievementType.countGte &&
      itemId == 'bow' &&
      count.text == '3' &&
      grade.text == '10';

  bool get isValid => GroupRules.isValidAchievement(
    title: title.text,
    type: type,
    threshold: threshold,
    grade: minGrade,
  );

  void dispose() {
    title.dispose();
    count.dispose();
    grade.dispose();
    average.dispose();
  }
}

class WebAchievementEditor extends StatefulWidget {
  const WebAchievementEditor({
    required this.draft,
    required this.onChanged,
    this.onRemove,
    super.key,
  });

  final AchievementDraft draft;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;

  @override
  State<WebAchievementEditor> createState() => _WebAchievementEditorState();
}

class _WebAchievementEditorState extends State<WebAchievementEditor> {
  void _set(VoidCallback change) {
    setState(change);
    widget.onChanged();
  }

  Widget _number(TextEditingController controller, String label) => SizedBox(
    width: 130,
    child: TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => widget.onChanged(),
      decoration: InputDecoration(labelText: label, isDense: true),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final d = widget.draft;
    final small = WebType.body(13, weight: FontWeight.w600, color: p.ink2);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(WebRadius.row),
        border: Border.all(color: p.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: d.title,
            maxLength: GroupRules.titleMax,
            onChanged: (_) => widget.onChanged(),
            decoration: const InputDecoration(
              labelText: WebGroups.achievementTitle,
              counterText: '',
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          Text(WebGroups.type, style: small),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in AchievementType.values)
                WebPill(
                  label: WebGroups.types[type.index],
                  selected: d.type == type,
                  onTap: () => _set(() => d.type = type),
                ),
            ],
          ),
          if (d.type != AchievementType.allPass) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: d.type == AchievementType.countGte
                  ? [_number(d.count, WebGroups.countField), _number(d.grade, WebGroups.gradeField)]
                  : [_number(d.average, WebGroups.avgField)],
            ),
          ],
          const SizedBox(height: 10),
          Text(WebGroups.item, style: small),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in WebGroups.items.entries)
                WebPill(
                  label: entry.value,
                  selected: d.itemId == entry.key,
                  onTap: () => _set(() => d.itemId = entry.key),
                ),
            ],
          ),
          if (widget.onRemove != null) ...[
            const SizedBox(height: 6),
            WebButton(
              label: WebGroups.removeAchievement,
              kind: WebButtonKind.link,
              onPressed: widget.onRemove,
            ),
          ],
        ],
      ),
    );
  }
}
