import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/routes.dart';
import '../../../../core/data/clock.dart';
import '../../../../core/dates/date_format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/submit_state.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_sheet.dart';
import '../../../../shared/widgets/async_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/info_banner.dart';
import '../../../../shared/widgets/screen_header.dart';
import '../../../map/map_strings.dart';
import '../../../trips/logic/trip_providers.dart';
import '../../../trips/ui/widgets/current_trip_gate.dart';
import '../../data/models/expense.dart';
import '../../data/models/expense_query.dart';
import '../../logic/expense_providers.dart';
import '../../timeline_strings.dart';
import '../widgets/expense_tile.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/search_field.dart';
import '../widgets/status_filter.dart';

class TimelineScreen extends StatelessWidget {
  const TimelineScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      CurrentTripGate(title: TimelineStrings.tab, builder: _Timeline.new);
}

class _Timeline extends ConsumerStatefulWidget {
  const _Timeline(this.tripId);

  final String tripId;

  @override
  ConsumerState<_Timeline> createState() => _TimelineState();
}

class _TimelineState extends ConsumerState<_Timeline> with SubmitState {
  ExpenseQuery _query = const ExpenseQuery();

  TimelineKey get _key => (tripId: widget.tripId, query: _query);

  void _retry() => ref
    ..invalidate(timelineProvider(_key))
    ..invalidate(statusCountsProvider(widget.tripId));

  Future<void> _filter() async {
    final members =
        ref.read(tripDetailProvider(widget.tripId)).value?.members ?? const [];
    final query = await showAppSheet<ExpenseQuery>(
      context,
      (_) => FilterSheet(query: _query, members: members),
    );
    if (query != null) setState(() => _query = query);
  }

  @override
  Widget build(BuildContext context) {
    final trip = ref.watch(tripDetailProvider(widget.tripId)).value;
    final counts = ref.watch(statusCountsProvider(widget.tripId)).value;
    final filterCount = _query.sheetFilterCount;
    return AppScreen(
      onRefresh: () async {
        _retry();
        await ref.read(timelineProvider(_key).future);
      },
      header: ScreenHeader(
        eyebrow: trip?.name,
        title: TimelineStrings.title,
        actions: [
          AppIconButton(
            icon: Icons.map_outlined,
            label: MapStrings.title,
            onPressed: () => context.push(AppRoutes.tripMap(widget.tripId)),
          ),
          Badge(
            isLabelVisible: filterCount > 0,
            label: ExcludeSemantics(child: Text('$filterCount')),
            child: AppIconButton(
              icon: Icons.tune,
              label: filterCount == 0
                  ? TimelineStrings.filters
                  : TimelineStrings.filtersOn(filterCount),
              onPressed: _filter,
            ),
          ),
        ],
      ),
      children: [
        SearchField(
          onChanged: (text) => setState(() => _query = _query.withSearch(text)),
        ),
        if (counts != null)
          StatusFilter(
            counts: counts,
            selected: _query.status,
            onChanged: (status) =>
                setState(() => _query = _query.withStatus(status)),
          ),
        AsyncView(
          value: ref.watch(timelineProvider(_key)),
          loadingLabel: TimelineStrings.loading,
          errorTitle: TimelineStrings.error,
          onRetry: _retry,
          builder: (data) => data.expenses.isEmpty
              ? [_empty(trip?.isArchived ?? false)]
              : _days(data),
        ),
      ],
    );
  }

  Widget _empty(bool archived) => _query.isFiltered
      ? EmptyState(
          icon: Icons.search_off,
          title: TimelineStrings.noMatchTitle,
          message: TimelineStrings.noMatchMessage,
          actionLabel: _query.sheetFilterCount > 0
              ? TimelineStrings.clearFilters
              : null,
          onAction: () => setState(
            () => _query = ExpenseQuery(
              search: _query.search,
              status: _query.status,
            ),
          ),
        )
      : EmptyState(
          icon: Icons.receipt_long_outlined,
          title: TimelineStrings.emptyTitle,
          message: TimelineStrings.emptyMessage,
          actionLabel: archived ? null : TimelineStrings.addFirst,
          onAction: () => context.push(AppRoutes.addExpense),
        );

  List<Widget> _days(TimelineData data) {
    final now = ref.watch(clockProvider)();
    final days = <List<Expense>>[];
    for (final expense in data.expenses) {
      if (days.isEmpty ||
          !AppDates.sameDay(days.last.last.recordedAt, expense.recordedAt)) {
        days.add([]);
      }
      days.last.add(expense);
    }
    return [
      for (final day in days)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.sm,
          children: [
            Semantics(
              header: true,
              child: Text(
                AppDates.heading(day.first.recordedAt, now),
                style: AppText.labelMd.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
            for (final expense in day) ExpenseTile(expense),
          ],
        ),
      if (formError() case final error?) InfoBanner.error(error),
      if (data.hasMore)
        AppButton(
          label: TimelineStrings.showMore,
          style: AppButtonStyle.secondary,
          loading: submitting,
          onPressed: () => submit(
            () => ref.read(timelineProvider(_key).notifier).loadMore(),
          ),
        ),
      const SizedBox(height: AppSpace.sm),
    ];
  }
}
