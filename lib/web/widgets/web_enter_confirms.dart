// 5.4 Enter confirms a dialog from its text fields (spec 038 phase 8): Flutter's time picker only
// closes from its OK button, which is three Tabs away from the minutes.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class WebEnterConfirms extends StatelessWidget {
  const WebEnterConfirms({required this.child, super.key});

  /// A Material dialog with an OK button.
  final Widget child;

  KeyEventResult _onKey(BuildContext context, KeyEvent event) {
    final enter =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (event is! KeyDownEvent || !enter) return KeyEventResult.ignored;
    // On a button, Enter keeps pressing that button.
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.findAncestorWidgetOfExactType<EditableText>() == null) {
      return KeyEventResult.ignored;
    }
    final label = MaterialLocalizations.of(context).okButtonLabel;
    VoidCallback? confirm;
    void search(Element element) {
      final widget = element.widget;
      if (widget is TextButton && widget.child is Text && (widget.child! as Text).data == label) {
        confirm = widget.onPressed;
      } else {
        element.visitChildren(search);
      }
    }

    context.visitChildElements(search);
    if (confirm == null) return KeyEventResult.ignored;
    confirm!();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: (_, event) => _onKey(context, event),
    child: child,
  );
}
