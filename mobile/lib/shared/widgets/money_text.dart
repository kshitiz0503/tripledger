import 'package:material_ui/material_ui.dart';

import '../../core/money/money_format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

class MoneyText extends StatelessWidget {
  const MoneyText(this.paise, {this.style = AppText.monoMd, super.key})
    : isNet = false;

  /// A balance: shows + or -, with a matching colour.
  const MoneyText.net(this.paise, {this.style = AppText.monoMd, super.key})
    : isNet = true;

  final int paise;
  final TextStyle style;
  final bool isNet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = !isNet || paise == 0
        ? c.primary
        : paise > 0
        ? c.positive
        : c.negative;
    return Text(
      formatPaise(paise, signed: isNet),
      style: style.copyWith(color: style.color ?? color),
    );
  }
}
