import 'package:material_ui/material_ui.dart';

/// Single-line text that shrinks to fit instead of overflowing or wrapping.
/// Used for figures, where truncating digits would be misleading.
class FittedText extends StatelessWidget {
  const FittedText(this.text, {super.key, this.style, this.alignment = Alignment.centerRight});

  final String text;
  final TextStyle? style;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(text, style: style, maxLines: 1, softWrap: false),
    );
  }
}
