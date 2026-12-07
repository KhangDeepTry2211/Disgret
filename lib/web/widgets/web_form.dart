// 5.4 Form pieces of the web (spec 038 T036): a labelled field, an error or status line that
// screen readers announce, and a switch row with the shared focus ring.
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../theme/web_theme.dart';
import '../web_config.dart';
import 'web_pressable.dart';

class WebField extends StatefulWidget {
  const WebField({
    required this.controller,
    required this.label,
    this.help,
    this.password = false,
    this.autofocus = false,
    this.autofillHints,
    this.keyboardType,
    this.maxLength,
    this.onSubmitted,
    this.focusNode,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? help;

  /// Hides what is typed, with a button to show it.
  final bool password;
  final bool autofocus;
  final List<String>? autofillHints;
  final TextInputType? keyboardType;
  final int? maxLength;
  final VoidCallback? onSubmitted;
  final FocusNode? focusNode;

  @override
  State<WebField> createState() => _WebFieldState();
}

class _WebFieldState extends State<WebField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      obscureText: widget.password && !_shown,
      autocorrect: false,
      enableSuggestions: !widget.password,
      autofillHints: widget.autofillHints,
      keyboardType: widget.keyboardType,
      maxLength: widget.maxLength,
      // Enter must not drop the keyboard: after an error the student types again right here.
      onEditingComplete: () {},
      onSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.help,
        helperMaxLines: 3,
        // The limit is enforced; a "2/30" counter under every field is only noise.
        counterText: '',
        suffixIcon: widget.password
            ? IconButton(
                tooltip: _shown ? AppStrings.accountHidePassword : AppStrings.accountShowPassword,
                icon: Icon(_shown ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _shown = !_shown),
              )
            : null,
      ),
    );
  }
}

/// A line under a form. [isError] colours it; both kinds are announced.
class WebStatus extends StatelessWidget {
  const WebStatus(this.message, {this.isError = true, super.key});

  final String? message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final text = message;
    if (text == null) return const SizedBox.shrink();
    final p = WebPalette.of(context);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          text,
          style: WebType.body(14, weight: FontWeight.w600, color: isError ? p.warn : p.ink),
        ),
      ),
    );
  }
}

/// A named choice that is on or off.
class WebSwitchRow extends StatelessWidget {
  const WebSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.help,
    super.key,
  });

  final String label;
  final String? help;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      toggled: value,
      child: WebPressable(
        semanticLabel: label,
        radius: WebRadius.row,
        onTap: () => onChanged(!value),
        builder: (context, hovered) => DecoratedBox(
          decoration: BoxDecoration(
            color: hovered ? p.blueTint : const Color(0x00000000),
            borderRadius: BorderRadius.circular(WebRadius.row),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: WebType.body(15, weight: FontWeight.w600, color: p.ink),
                      ),
                      if (help != null) Text(help!, style: WebType.body(13, color: p.ink2)),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // The knob moves with a transform only.
                Container(
                  width: 44,
                  height: 26,
                  padding: const EdgeInsets.all(3),
                  alignment: Alignment.centerLeft,
                  // Off is an outline with a dark knob, so it is seen without the colour.
                  decoration: BoxDecoration(
                    color: value ? p.blue : p.sheet,
                    border: Border.all(color: value ? p.blue : p.ink2, width: 2),
                    borderRadius: BorderRadius.circular(WebRadius.pill),
                  ),
                  child: AnimatedSlide(
                    offset: Offset(value ? 1.1 : 0, 0),
                    duration: animate ? WebConfig.pressDuration : Duration.zero,
                    curve: WebConfig.ease,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: value ? p.sheet : p.ink2,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
