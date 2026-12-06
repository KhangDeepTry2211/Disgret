// 5.3 The gentle up-and-down of a mascot (specs 027, 030): one loop, off with "remove animations".
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

class Bobbing extends StatefulWidget {
  const Bobbing({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  State<Bobbing> createState() => _BobbingState();
}

class _BobbingState extends State<Bobbing> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: AppNight.bob);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Bobbing oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final move = widget.enabled && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (move && !_bob.isAnimating) {
      _bob.repeat(reverse: true);
    } else if (!move) {
      _bob
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bob,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -AppNight.bobBy * AppEasing.inOut.transform(_bob.value)),
        child: child,
      ),
    );
  }
}
