// 5.4 Settings of the web (spec 038 T054): for now only the away notification. The browser's
// permission question is asked here, from a press, and nowhere else (FR-021). Account, name and
// theme settings come with T036.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/web_core_strings.dart';
import '../../l10n/web_strings.dart';
import '../../theme/web_theme.dart';
import '../away/tab_presence.dart';
import '../web_providers.dart';
import '../widgets/web_button.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';

class WebSettingsScreen extends ConsumerStatefulWidget {
  const WebSettingsScreen({super.key});

  @override
  ConsumerState<WebSettingsScreen> createState() => _WebSettingsScreenState();
}

class _WebSettingsScreenState extends ConsumerState<WebSettingsScreen> {
  Future<void> _allow() async {
    final tab = ref.read(tabPresenceProvider);
    var permission = tab.notifyPermission;
    if (permission == NotifyPermission.ask) {
      // The browser's question takes the focus from the page; that is not the student leaving.
      permission = await ref.read(webBlurHoldProvider).during(tab.requestNotifyPermission);
    }
    if (!mounted) return;
    if (permission == NotifyPermission.granted) {
      await ref.read(webNotifyProvider.notifier).choose(true);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final permission = ref.watch(tabPresenceProvider).notifyPermission;
    final on = ref.watch(webNotifyProvider) && permission == NotifyPermission.granted;
    final status = switch (permission) {
      NotifyPermission.unsupported => WebCore.awayNotifyUnsupported,
      NotifyPermission.denied => WebCore.awayNotifyDenied,
      _ => on ? WebCore.awayNotifyIsOn : WebCore.awayNotifyIsOff,
    };
    final canChange = permission == NotifyPermission.ask || permission == NotifyPermission.granted;
    return WebPage(
      title: WebStrings.settingsTitle,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: WebSheet(
            semanticLabel: WebCore.awayCardTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(WebCore.awayCardTitle, style: WebType.display(24, color: p.ink)),
                const SizedBox(height: 10),
                Text(WebCore.awayCardBody, style: WebType.body(15, color: p.ink2)),
                const SizedBox(height: 18),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    status,
                    style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
                  ),
                ),
                if (canChange) ...[
                  const SizedBox(height: 14),
                  // One button that changes its words, so the keyboard stays on it.
                  WebButton(
                    label: on ? WebCore.awayNotifyOff : WebCore.awayNotifyAllow,
                    kind: on ? WebButtonKind.outline : WebButtonKind.primary,
                    onPressed: on
                        ? () => ref.read(webNotifyProvider.notifier).choose(false)
                        : _allow,
                  ),
                ],
                const SizedBox(height: 18),
                Text(WebCore.awayPrivacy, style: WebType.body(14, color: p.ink2)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
