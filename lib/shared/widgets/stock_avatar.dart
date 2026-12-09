import 'package:material_ui/material_ui.dart';

class StockAvatar extends StatelessWidget {
  const StockAvatar({super.key, required this.symbol, this.size = 40});

  final String symbol;
  final double size;

  static const Map<String, ({Color color, String mark})> _styles = {
    'RELIANCE': (color: Color(0xFF0B63CE), mark: 'R'),
    'TCS': (color: Color(0xFF2563EB), mark: 'TC'),
    'INFY': (color: Color(0xFF0284C7), mark: 'IN'),
    'HDFCBANK': (color: Color(0xFF1D4ED8), mark: 'HD'),
    'ICICIBANK': (color: Color(0xFFEA580C), mark: 'IC'),
    'SBIN': (color: Color(0xFF0EA5E9), mark: 'SB'),
    'ITC': (color: Color(0xFF0F766E), mark: 'IT'),
    'LT': (color: Color(0xFF4F46E5), mark: 'LT'),
    'BHARTIARTL': (color: Color(0xFFE11D48), mark: 'BA'),
    'AXISBANK': (color: Color(0xFF9F1239), mark: 'AX'),
  };

  @override
  Widget build(BuildContext context) {
    final spec = _styles[symbol] ?? (color: const Color(0xFF334155), mark: symbol.substring(0, 2));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: spec.color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(color: spec.color.withValues(alpha: 0.30)),
      ),
      alignment: Alignment.center,
      child: Text(
        spec.mark,
        style: TextStyle(
          color: spec.color,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
    );
  }
}
