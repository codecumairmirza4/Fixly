import 'package:material_ui/material_ui.dart';

/// Keeps the hit target stationary while giving the content a small press response.
class PressSurface extends StatefulWidget {
  const PressSurface({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius,
  });
  final VoidCallback onTap;
  final Widget child;
  final BorderRadius? borderRadius;
  @override
  State<PressSurface> createState() => _PressState();
}

class _PressState extends State<PressSurface> {
  bool pressed = false, hover = false;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return InkWell(
      onTap: widget.onTap,
      borderRadius: widget.borderRadius,
      onHighlightChanged: (value) {
        if (mounted) setState(() => pressed = value);
      },
      onHover: (value) {
        if (mounted) setState(() => hover = value);
      },
      child: AnimatedScale(
        scale: reduced
            ? 1
            : pressed
            ? 0.975
            : hover
            ? 1.008
            : 1,
        duration: reduced
            ? Duration.zero
            : Duration(milliseconds: pressed ? 85 : 155),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
