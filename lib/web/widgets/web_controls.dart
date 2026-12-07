// 5.4 Small controls shared by the web screens (spec 038, phase 2): the segmented switch of
// Thống kê, a progress bar, and the round check of a task.
import 'package:material_ui/material_ui.dart';

import '../../theme/web_theme.dart';
import 'web_pressable.dart';

/// A row of options in a rounded track; the open one is filled dark.
class WebSegmented extends StatelessWidget {
  const WebSegmented({
    required this.labels,
    required this.selected,
    required this.onSelect,
    this.semanticLabel,
    super.key,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return Semantics(
      container: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.blueTint,
          borderRadius: BorderRadius.circular(WebRadius.row),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          // The choices go to a second line in a very narrow window.
          child: Wrap(
            children: [
              for (var i = 0; i < labels.length; i++)
                WebPressable(
                  semanticLabel: labels[i],
                  selected: i == selected,
                  radius: WebRadius.control,
                  onTap: () => onSelect(i),
                  builder: (context, hovered) => Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: i == selected ? p.button : const Color(0x00000000),
                      borderRadius: BorderRadius.circular(WebRadius.control),
                    ),
                    // Centred without taking the whole line.
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        labels[i],
                        style: WebType.body(
                          15,
                          weight: i == selected ? FontWeight.w700 : FontWeight.w500,
                          color: i == selected ? p.onButton : p.ink2,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A thin bar showing [value] from 0 to 1.
class WebProgressBar extends StatelessWidget {
  const WebProgressBar({required this.value, this.height = 8, this.color, super.key});

  final double value;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    final fill = value.clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: p.rule)),
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fill,
                  heightFactor: 1,
                  child: ColoredBox(color: color ?? p.blue),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The round check of a task: filled blue with a tick when done, an empty ring otherwise.
class WebCheck extends StatelessWidget {
  const WebCheck({
    required this.done,
    required this.label,
    required this.onChanged,
    this.size = 26,
    super.key,
  });

  final bool done;

  /// Name of the task for screen readers ("Đọc giáo trình").
  final String label;
  final ValueChanged<bool>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = WebPalette.of(context);
    return WebPressable(
      semanticLabel: label,
      selected: done,
      onTap: onChanged == null ? null : () => onChanged!(!done),
      builder: (context, hovered) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? p.blue : (hovered ? p.blueTint : const Color(0x00000000)),
          border: Border.all(color: done ? p.blue : p.ink2, width: 1.6),
        ),
        child: done ? Icon(Icons.check_rounded, size: size * .62, color: p.onNight) : null,
      ),
    );
  }
}
