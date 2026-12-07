// 6.4 Shared parts of the study-group pages (spec 038): the gate that needs an account and the
// sharing consent, the group badge, the accessory picture, the words for a rule, and choices drawn
// as pills.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/group_rules.dart';
import '../../data/models/friends.dart';
import '../../data/models/groups.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/web_account_strings.dart';
import '../../l10n/web_group_strings.dart';
import '../../providers/account_providers.dart';
import '../../providers/friends_providers.dart';
import '../../theme/web_theme.dart';
import '../account/web_accounts_phase.dart';
import '../account/web_profile_form.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../friends/web_friend_parts.dart';
import '../shell/web_tabs.dart';
import '../widgets/web_button.dart';
import '../widgets/web_page.dart';
import '../widgets/web_pressable.dart';
import '../widgets/web_sheet.dart';

DizzyAccessory? webAccessory(String itemId) => DizzyAccessory.values.asNameMap()[itemId];

String webItemName(String itemId) => WebGroups.items[itemId] ?? itemId;

/// "9" or "9,5".
String webGrade(double value) {
  final text = value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
  return text.replaceAll('.', ',');
}

/// Reads "9,5" or "9.5".
double? webParseGrade(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

String webRuleText(Achievement a) => switch (a.type) {
  AchievementType.countGte => WebGroups.ruleCount(webGrade(a.threshold), webGrade(a.grade)),
  AchievementType.avgGte => WebGroups.ruleAvg(webGrade(a.threshold)),
  AchievementType.allPass => WebGroups.ruleAllPass(webGrade(GroupRules.passGrade)),
};

String webDay(DateTime t) => '${t.day}/${t.month}/${t.year}';

Color webGroupColor(GroupColor color) => switch (color) {
  GroupColor.blue => const Color(0xFF2849D6),
  GroupColor.green => const Color(0xFF1F7A5C),
  GroupColor.pink => const Color(0xFFB83B5E),
  GroupColor.amber => const Color(0xFF9A5B13),
  GroupColor.violet => const Color(0xFF6B46B8),
};

class WebGroupBadge extends StatelessWidget {
  const WebGroupBadge({required this.name, required this.color, this.size = 56, super.key});

  final String name;
  final GroupColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty
        ? '?'
        : words.length == 1
        ? words.first.characters.take(2).toString()
        : '${words.first.characters.first}${words[1].characters.first}';
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: webGroupColor(color),
          borderRadius: BorderRadius.circular(size * .26),
        ),
        child: Text(
          initials.toUpperCase(),
          style: WebType.display(size * .34, color: const Color(0xFFFFFFFF)),
        ),
      ),
    );
  }
}

/// Dizzy wearing the reward, on the night square of the boards.
class WebItemPicture extends StatelessWidget {
  const WebItemPicture({required this.itemId, this.size = 96, super.key});

  final String itemId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final item = webAccessory(itemId);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: WebPalette.of(context).night,
        borderRadius: BorderRadius.circular(size * .22),
      ),
      child: DizzyView(
        expression: DizzyExpression.cheer,
        accessories: {?item},
        size: size * .86,
        animate: false,
      ),
    );
  }
}

/// One choice among a few, as a pill.
class WebPill extends StatelessWidget {
  const WebPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final String? semanticLabel;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebPressable(
      semanticLabel: semanticLabel ?? label,
      selected: selected,
      onTap: onTap,
      builder: (context, hovered) => Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? p.button : (hovered ? p.blueTint : const Color(0x00000000)),
          borderRadius: BorderRadius.circular(WebRadius.pill),
          border: Border.all(color: selected ? p.button : p.rule, width: 1.4),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: WebType.body(14, weight: FontWeight.w600, color: selected ? p.onButton : p.ink),
          ),
        ),
      ),
    );
  }
}

/// Runs a group action, reloads what [after] says and says when it did not work.
Future<bool> webGroupRun(
  WidgetRef ref,
  Future<void> Function() action, {
  required VoidCallback after,
  String? done,
}) async {
  final notice = ref.read(webFriendsNoticeProvider.notifier);
  try {
    await action();
    notice.show(done);
    after();
    return true;
  } on Exception catch (error) {
    notice.show(webFriendsError(error));
    return false;
  }
}

/// Groups need an account and, like friends, the sharing consent (ADR-0019, ADR-0025): until then
/// the page says what is missing. [builder] gets the student's share profile.
class WebSharingGate extends ConsumerWidget {
  const WebSharingGate({required this.title, required this.builder, super.key});

  final String title;
  final Widget Function(ShareProfile me) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final soft = WebType.body(15, color: p.ink2);
    Widget page(List<Widget> children) => WebPage(
      title: title,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: WebSheet(
            semanticLabel: title,
            child: SizedBox(
              width: double.infinity,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
          ),
        ),
      ],
    );

    final phase = ref.watch(webAccountsPhaseProvider);
    if (phase != WebAccountsPhase.ready) {
      return page([Text(webAccountsPhaseText(phase), style: soft)]);
    }
    if (!ref.watch(accountStateProvider).isSignedIn) {
      return page([
        Text(WebGroups.needsAccount, style: soft),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            WebButton(
              label: AppStrings.accountSignIn,
              onPressed: () => context.go(WebRoutes.signIn),
            ),
            WebButton(
              label: AppStrings.accountSignUp,
              kind: WebButtonKind.outline,
              onPressed: () => context.go(WebRoutes.signUp),
            ),
          ],
        ),
      ]);
    }
    return ref
        .watch(friendAccountProvider)
        .when(
          skipLoadingOnReload: true,
          loading: () => page([Text(WebGroups.loading, style: soft)]),
          error: (error, _) => page([
            Text(webFriendsError(error), style: soft),
            const SizedBox(height: 14),
            WebButton(
              label: WebAccount.retry,
              kind: WebButtonKind.outline,
              onPressed: () => ref.invalidate(friendAccountProvider),
            ),
          ]),
          data: (joined) => joined == null
              ? page([
                  Text(AppStrings.consentTitle, style: WebType.display(24, color: p.ink)),
                  const SizedBox(height: 12),
                  WebProfileForm(
                    onDone: () => ref.invalidate(friendAccountProvider),
                    onCancel: () => context.go(WebRoutes.today),
                  ),
                ])
              : builder(joined.profile),
        );
  }
}
