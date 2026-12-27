import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/money_text.dart';
import '../../../members/data/models/member.dart';

/// Two members per line with their balances, or one with large text.
class MemberGrid extends StatelessWidget {
  const MemberGrid({
    required this.members,
    required this.nets,
    required this.myId,
    super.key,
  });

  final List<Member> members;
  final Map<String, int> nets;
  final String myId;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = context.isLargeText
          ? box.maxWidth
          : (box.maxWidth - AppSpace.md) / 2;
      return Wrap(
        spacing: AppSpace.md,
        runSpacing: AppSpace.md,
        children: [
          for (final member in members)
            SizedBox(
              width: width,
              child: MergeSemantics(
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Row(
                    spacing: AppSpace.sm,
                    children: [
                      ExcludeSemantics(
                        child: MemberAvatar(
                          name: member.name,
                          isMe: member.userId == myId,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(member.name, style: AppText.labelLg),
                            if (nets[member.userId] case final net?)
                              MoneyText.net(net, style: AppText.monoSm),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
