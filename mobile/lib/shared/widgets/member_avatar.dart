import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/theme/app_tokens.dart';

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    required this.name,
    this.isMe = false,
    this.size = AppSize.avatarMd,
    super.key,
  });

  final String name;

  /// The logged-in user gets the dark avatar.
  final bool isMe;
  final double size;

  /// "Aman Verma" gives AV, and "Aman" gives A.
  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return '?';
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: name,
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isMe ? c.action : c.secondaryContainer,
        ),
        child: Text(
          initials(name),
          // Fixed-size circle: larger text would not fit, and the name is
          // always available as normal text or to a screen reader.
          textScaler: TextScaler.noScaling,
          style: AppText.labelSm.copyWith(
            color: isMe ? c.onAction : c.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}
