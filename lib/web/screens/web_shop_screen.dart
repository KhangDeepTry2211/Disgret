// 5.4 Cửa hàng of the web (spec 038 T035, board WebShop): seas, outfits for Dizzy and the four
// faces of the mascot, bought with pearls earned by studying (ADR-0009, ADR-0018). It uses the
// phone's catalogue and `GretCornerNotifier`, so a purchase made here shows on the phone and the
// other way round, and a bought item is never lost.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/gret_corner_catalog.dart';
import '../../l10n/web_core_strings.dart';
import '../../providers/gret_corner_providers.dart';
import '../../theme/web_theme.dart';
import '../data/web_shop.dart';
import '../dizzy/dizzy_expression.dart';
import '../dizzy/dizzy_view.dart';
import '../web_config.dart';
import '../widgets/web_button.dart';
import '../widgets/web_page.dart';
import '../widgets/web_sheet.dart';

class WebShopScreen extends ConsumerStatefulWidget {
  const WebShopScreen({super.key});

  @override
  ConsumerState<WebShopScreen> createState() => _WebShopScreenState();
}

class _WebShopScreenState extends ConsumerState<WebShopScreen> {
  String _status = '';

  void _say(String text) => setState(() => _status = text);

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final state = ref.watch(gretCornerProvider);
    final balance = ref.watch(pearlBalanceProvider);
    final narrow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint;

    final seas = _Seas(state: state, balance: balance, onSay: _say);
    final faces = _Faces();
    final items = _Items(state: state, balance: balance, onSay: _say);
    return WebPage(
      eyebrow: WebCore.shopEyebrow,
      title: WebCore.shopTitle,
      action: Wrap(
        spacing: 18,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            container: true,
            label: '$balance ${WebCore.shopBalanceLabel}',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _Pearl(size: 26),
                      const SizedBox(width: 8),
                      Text('$balance', style: WebType.display(36, color: p.ink)),
                    ],
                  ),
                  Text(WebCore.shopBalanceLabel, style: WebType.body(13, color: p.ink2)),
                ],
              ),
            ),
          ),
          WebButton(
            label: WebCore.shopHow,
            kind: WebButtonKind.outline,
            onPressed: () => showDialog<void>(context: context, builder: (_) => const _HowDialog()),
          ),
        ],
      ),
      children: [
        Semantics(liveRegion: true, label: _status, child: const SizedBox.shrink()),
        seas,
        const SizedBox(height: WebSpacing.gap + 2),
        if (narrow) ...[
          faces,
          const SizedBox(height: WebSpacing.gap),
          items,
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 13, child: faces),
                const SizedBox(width: WebSpacing.gap + 2),
                Expanded(flex: 10, child: items),
              ],
            ),
          ),
      ],
    );
  }
}

class _Pearl extends StatelessWidget {
  const _Pearl({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WebArt.pearlHighlight, WebArt.pearlBody],
        ),
      ),
    );
  }
}

/// The button of one entry, from its [ShopState].
class _ShopButton extends StatelessWidget {
  const _ShopButton({
    required this.state,
    required this.name,
    required this.unlock,
    required this.balance,
    required this.onBuy,
    required this.onUse,
    this.onTakeOff,
    this.wide = false,
  });

  final bool wide;
  final ShopState state;
  final String name;
  final Unlock unlock;
  final int balance;
  final VoidCallback onBuy;
  final VoidCallback onUse;

  /// Offered on an outfit that is worn.
  final VoidCallback? onTakeOff;

  @override
  Widget build(BuildContext context) {
    final button = _face(context);
    return wide ? SizedBox(width: double.infinity, child: button) : button;
  }

  Widget _face(BuildContext context) {
    final p = WebPalette.of(context);
    switch (state) {
      case ShopState.inUse:
        return WebButton(
          label: WebCore.inUse,
          semanticLabel: onTakeOff == null ? '${WebCore.inUse}: $name' : WebCore.takeOffLabel(name),
          kind: WebButtonKind.outline,
          onPressed: onTakeOff,
        );
      case ShopState.usable:
        return WebButton(
          label: WebCore.use,
          semanticLabel: WebCore.useLabel(name),
          onPressed: onUse,
        );
      case ShopState.canBuy:
        return WebButton(
          label: '${WebCore.unlockPearls(unlock.price)} ${unlock.price}',
          semanticLabel: WebCore.buyLabel(name, unlock.price),
          icon: Icons.circle,
          onPressed: onBuy,
        );
      case ShopState.tooExpensive:
        return Column(
          crossAxisAlignment: wide ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
          children: [
            WebButton(
              label: '${WebCore.unlockPearls(unlock.price)} ${unlock.price}',
              semanticLabel: '$name: ${WebCore.missing(WebShop.missing(unlock, balance))}',
              icon: Icons.lock_outline_rounded,
              onPressed: null,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                WebCore.missing(WebShop.missing(unlock, balance)),
                style: WebType.body(12, color: p.ink2),
              ),
            ),
          ],
        );
      case ShopState.lockedStreak:
        return WebButton(
          label: WebCore.lockedStreak(unlock.amount),
          semanticLabel: '$name: ${WebCore.lockedStreak(unlock.amount)}',
          icon: Icons.lock_outline_rounded,
          onPressed: null,
        );
      case ShopState.lockedOther:
        return WebButton(
          label: WebCore.lockedPremium,
          semanticLabel: '$name: ${WebCore.lockedPremium}',
          icon: Icons.lock_outline_rounded,
          onPressed: null,
        );
    }
  }
}

class _Seas extends ConsumerWidget {
  const _Seas({required this.state, required this.balance, required this.onSay});

  final GretCornerState state;
  final int balance;
  final ValueChanged<String> onSay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final notifier = ref.read(gretCornerProvider.notifier);
    final width = MediaQuery.sizeOf(context).width;
    final columns = width < 700 ? 1 : (width < WebConfig.narrowBreakpoint ? 2 : 4);
    final seas = GretCornerCatalog.seas;
    return WebSheet(
      semanticLabel: WebCore.shopSeas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Semantics(
                container: true,
                header: true,
                child: Text(WebCore.shopSeas, style: WebType.display(26, color: p.ink)),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Text(
                  WebCore.shopSeasNote,
                  textAlign: TextAlign.right,
                  style: WebType.body(14, color: p.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          for (var start = 0; start < seas.length; start += columns)
            Padding(
              padding: EdgeInsets.only(top: start == 0 ? 0 : 20),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < columns; i++) ...[
                      if (i > 0) const SizedBox(width: 20),
                      Expanded(
                        child: start + i < seas.length
                            ? _SeaCard(
                                info: seas[start + i],
                                lock: notifier.lockOf(
                                  seas[start + i].unlock,
                                  id: seas[start + i].id,
                                ),
                                inUse: state.sea == seas[start + i].place,
                                balance: balance,
                                onBuy: () async {
                                  final s = seas[start + i];
                                  if (await notifier.obtain(s.id)) {
                                    onSay(WebCore.bought(s.name));
                                  }
                                },
                                onUse: () => notifier.chooseSea(seas[start + i].place),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SeaCard extends StatelessWidget {
  const _SeaCard({
    required this.info,
    required this.lock,
    required this.inUse,
    required this.balance,
    required this.onBuy,
    required this.onUse,
  });

  final SeaInfo info;
  final CornerLock lock;
  final bool inUse;
  final int balance;
  final VoidCallback onBuy;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final look = WebShop.seaLook(info.place);
    final state = WebShop.stateOf(lock: lock, unlock: info.unlock, inUse: inUse, balance: balance);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(WebRadius.row + 4),
            child: SizedBox(
              height: 150,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [look.sky[0], look.sky[1], look.water[0], look.water[1]],
                    stops: const [0, .45, .55, 1],
                  ),
                ),
                child: const Center(
                  child: DizzyView(expression: DizzyExpression.calm, size: 96, animate: false),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(info.name, style: WebType.display(21, color: p.ink)),
        const SizedBox(height: 4),
        Expanded(
          child: Text(look.note, style: WebType.body(14, color: p.ink2)),
        ),
        const SizedBox(height: 12),
        // The board draws the button of a sea across the whole card.
        _ShopButton(
          state: state,
          name: info.name,
          unlock: info.unlock,
          balance: balance,
          onBuy: onBuy,
          onUse: onUse,
          wide: true,
        ),
      ],
    );
  }
}

class _Faces extends StatelessWidget {
  static Widget _face(WebPalette p, (String, String, String) face, DizzyExpression expression) =>
      Semantics(
        container: true,
        label: '${face.$1}: ${face.$2}',
        child: ExcludeSemantics(
          child: Column(
            children: [
              Container(
                height: 130,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.blueTint,
                  borderRadius: BorderRadius.circular(WebRadius.row),
                ),
                child: DizzyView(expression: expression, size: 96, animate: false),
              ),
              const SizedBox(height: 8),
              Text(
                face.$1,
                style: WebType.body(15, weight: FontWeight.w700, color: p.ink),
              ),
              Text(
                face.$2,
                textAlign: TextAlign.center,
                style: WebType.body(13, color: p.ink2),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final perRow = MediaQuery.sizeOf(context).width < WebConfig.narrowBreakpoint ? 2 : 4;
    final faces = [
      (WebCore.mascotFaces[0], DizzyExpression.calm),
      (WebCore.mascotFaces[1], DizzyExpression.surprised),
      (WebCore.mascotFaces[2], DizzyExpression.cheer),
      (WebCore.mascotFaces[3], DizzyExpression.sleep),
    ];
    return WebSheet(
      semanticLabel: WebCore.shopMascots,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Text(WebCore.shopMascots, style: WebType.display(26, color: p.ink)),
          ),
          const SizedBox(height: 4),
          Text(WebCore.shopMascotsNote, style: WebType.body(14, color: p.ink2)),
          const SizedBox(height: 18),
          // Four across when there is room, two by two otherwise. Rows (not a LayoutBuilder),
          // because the card measures its height with IntrinsicHeight.
          for (var start = 0; start < faces.length; start += perRow)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = start; i < start + perRow; i++) ...[
                    if (i > start) const SizedBox(width: 16),
                    Expanded(
                      child: i < faces.length
                          ? _face(p, faces[i].$1, faces[i].$2)
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 18),
          Divider(color: p.rule, height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(WebCore.shopColours, style: WebType.display(20, color: p.ink)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  WebCore.shopColoursNote,
                  textAlign: TextAlign.right,
                  style: WebType.body(13, color: p.ink2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final name in const ['Xanh mặc định', 'San hô', 'Bạc hà'])
                Semantics(
                  container: true,
                  label: '$name: ${WebCore.shopSoon}',
                  child: ExcludeSemantics(
                    child: Container(
                      width: 170,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.blueTint,
                        borderRadius: BorderRadius.circular(WebRadius.row),
                      ),
                      child: Column(
                        children: [
                          Text(
                            name,
                            style: WebType.body(14, weight: FontWeight.w700, color: p.ink),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            name == 'Xanh mặc định' ? WebCore.inUse : WebCore.shopSoon,
                            style: WebType.body(13, color: p.ink2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Items extends ConsumerWidget {
  const _Items({required this.state, required this.balance, required this.onSay});

  final GretCornerState state;
  final int balance;
  final ValueChanged<String> onSay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = WebPalette.of(context);
    final notifier = ref.read(gretCornerProvider.notifier);
    return WebSheet(
      semanticLabel: WebCore.shopItems,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            container: true,
            header: true,
            child: Text(WebCore.shopItems, style: WebType.display(26, color: p.ink)),
          ),
          const SizedBox(height: 4),
          Text(WebCore.shopItemsNote, style: WebType.body(14, color: p.ink2)),
          const SizedBox(height: 14),
          for (final item in GretCornerCatalog.items)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: p.rule)),
              ),
              child: Row(
                children: [
                  _ItemTile(item: item),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: WebType.body(17, weight: FontWeight.w700, color: p.ink),
                        ),
                        const SizedBox(height: 8),
                        _ShopButton(
                          state: WebShop.stateOf(
                            lock: notifier.lockOf(item.unlock, id: item.id),
                            unlock: item.unlock,
                            inUse: state.worn[item.slot] == item.id,
                            balance: balance,
                          ),
                          name: item.name,
                          unlock: item.unlock,
                          balance: balance,
                          onBuy: () async {
                            if (await notifier.obtain(item.id)) onSay(WebCore.bought(item.name));
                          },
                          onUse: () => notifier.wear(item.id),
                          onTakeOff: () => notifier.takeOff(item.slot),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item});

  final CornerItem item;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final accessory = WebShop.accessoryOf(item.id);
    return ExcludeSemantics(
      child: Container(
        width: 84,
        height: 84,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.blueTint,
          borderRadius: BorderRadius.circular(WebRadius.row),
        ),
        child: accessory != null
            ? DizzyView(
                expression: DizzyExpression.calm,
                accessories: {accessory},
                size: 64,
                animate: false,
              )
            : SvgPicture.asset(item.asset, width: 56, height: 56),
      ),
    );
  }
}

class _HowDialog extends StatelessWidget {
  const _HowDialog();

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return AlertDialog(
      backgroundColor: p.sheet,
      title: Text(WebCore.howTitle, style: WebType.display(24, color: p.ink)),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in WebCore.howLines)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(padding: EdgeInsets.only(top: 3), child: _Pearl(size: 16)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(line, style: WebType.body(15, color: p.ink)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [WebButton(label: WebCore.howClose, onPressed: () => Navigator.of(context).pop())],
    );
  }
}
