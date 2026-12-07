// 5.4 Keyboard focus follows the page (spec 038): when the control that had it is replaced, the
// focus goes to the one that takes its place instead of getting lost.
import 'package:material_ui/material_ui.dart';

/// Focuses [node] once the next frame has built it.
void webFocusAfterBuild(FocusNode node) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (node.context?.mounted ?? false) node.requestFocus();
  });
}
