import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/models/person_ref.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_row.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/member_avatar.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/switch_row.dart';
import '../../../../shared/widgets/pinned_footer.dart';
import '../../../expenses/data/models/attachment.dart';
import '../../../members/logic/member_providers.dart';
import '../../logic/trip_actions.dart';
import '../../trip_strings.dart';
import '../widgets/cover_image.dart';
import '../widgets/cover_picker.dart';
import '../widgets/trip_form.dart';

class CreateTripScreen extends ConsumerStatefulWidget {
  const CreateTripScreen({super.key});

  @override
  ConsumerState<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends ConsumerState<CreateTripScreen>
    with SubmitState {
  final _form = TripFormData();
  final _people = <String>{};
  LocalPhoto? _cover;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final valid = _form.validate();
    setState(() {});
    if (!valid) return;
    ({String tripId, String? problem})? created;
    await submit(
      () async => created = await ref
          .read(tripActionsProvider)
          .create(
            _form.toInput(currency: 'INR'),
            cover: _cover,
            people: _people,
          ),
    );
    final trip = created;
    if (trip == null || !mounted) return;
    if (trip.problem case final problem?) {
      showMessage(context, TripStrings.createdWithProblem(problem));
    }
    context.go(AppRoutes.trip(trip.tripId));
    await context.push(AppRoutes.tripInvite(trip.tripId));
  }

  @override
  Widget build(BuildContext context) {
    final contacts = ref.watch(contactsProvider(null)).value ?? const [];
    return AppScreen(
      header: const ScreenHeader(
        title: TripStrings.createTrip,
        subtitle: TripStrings.createSubtitle,
        leading: HeaderBackButton(),
      ),
      children: [
        AppCard(
          child: TripFormFields(data: _form, onChanged: () => setState(() {})),
        ),
        // The built-in photo follows what is typed.
        ListenableBuilder(
          listenable: Listenable.merge([_form.name, _form.destination]),
          builder: (_, _) => CoverPicker(
            image: CoverImage(
              destination: _form.destination.text,
              name: _form.name.text,
              local: _cover,
            ),
            onChosen: (photo) => setState(() => _cover = photo),
            onRemove: _cover == null
                ? null
                : () => setState(() => _cover = null),
          ),
        ),
        const InfoBanner(
          TripStrings.proofMessage,
          title: TripStrings.proofTitle,
          icon: Icons.photo_camera_outlined,
        ),
        RowGroup(
          children: [
            SwitchRow(
              title: TripStrings.confirmRule,
              subtitle: TripStrings.confirmRuleMessage,
              value: _form.requireConfirmation,
              onChanged: (value) =>
                  setState(() => _form.requireConfirmation = value),
            ),
          ],
        ),
        if (contacts.isNotEmpty) ...[
          const SectionHeader(TripStrings.addPeople),
          _contactList(contacts),
        ],
        const InfoBanner(TripStrings.addPeopleLater, icon: Icons.link),
        PinnedFooter(
          children: [
            if (formError() case final error?) InfoBanner.error(error),
            AppButton(
              label: TripStrings.createAndInvite,
              loading: submitting,
              onPressed: _create,
            ),
          ],
        ),
      ],
    );
  }

  Widget _contactList(List<PersonRef> contacts) => RowGroup(
    children: [
      for (final person in contacts)
        CheckboxListTile(
          value: _people.contains(person.id),
          onChanged: (on) => setState(
            () => on! ? _people.add(person.id) : _people.remove(person.id),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          secondary: ExcludeSemantics(child: MemberAvatar(name: person.name)),
          title: Text(person.name),
        ),
    ],
  );
}
