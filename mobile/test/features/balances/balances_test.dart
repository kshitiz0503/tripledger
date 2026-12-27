import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:archive/archive.dart' show ZipDecoder;
import 'package:material_ui/material_ui.dart';
import 'package:tripledger/app/routes.dart';
import 'package:tripledger/dev/fake_store.dart';
import 'package:tripledger/dev/gallery/gallery_scenarios.dart';
import 'package:tripledger/dev/seed.dart';
import 'package:tripledger/features/reports/data/fake_report_repository.dart';
import 'package:tripledger/features/reports/data/models/report.dart';
import 'package:tripledger/features/reports/logic/report_providers.dart';

import '../../helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeStore store;

  Future<void> open(
    WidgetTester tester,
    String route, {
    String as = Seed.kshitiz,
  }) async {
    setPhone(tester, const Size(390, 844));
    await openScenario(
      tester,
      Scenario(
        '',
        route,
        openTrip: Seed.manali,
        signedInAs: as,
        setUp: (s) => seedSampleData(store = s),
      ),
    );
  }

  testWidgets('paying every suggestion leaves everyone at 0', (tester) async {
    await open(tester, AppRoutes.balances);
    for (final amount in ['₹1,960', '₹860', '₹220', '₹540']) {
      await tapOn(tester, find.text('Settle $amount'));
      await tapOn(tester, find.text('Record $amount repayment'));
      await tapOn(tester, find.text('Record repayment').last);
    }
    expect(find.text('Everyone is settled'), findsOneWidget);
    expect(store.balancesOf(Seed.manali).map((b) => b.net), everyElement(0));
  });

  testWidgets('part of a debt, then cancelling it', (tester) async {
    await open(tester, AppRoutes.balances);
    await tapOn(tester, find.text('Settle ₹1,960'));
    await tapOn(tester, find.text('Part of it'));
    await tester.enterText(field('Amount paid (₹)'), '5000');
    await settle(tester);
    await tapOn(tester, find.text('Record ₹5,000 repayment'));
    expect(find.text('Enter ₹1,960 or less.'), findsOneWidget);
    await tester.enterText(field('Amount paid (₹)'), '960');
    await settle(tester);
    await tapOn(tester, find.text('Record ₹960 repayment'));
    await tapOn(tester, find.text('Record repayment').last);
    expect(find.text('Settle ₹1,000'), findsOneWidget);

    await tapOn(tester, find.byTooltip('Repayment history'));
    await tapOn(tester, find.text('Cancel repayment'));
    await tester.enterText(field('Why are you cancelling it?'), 'Mistake');
    await tapOn(tester, find.text('Cancel repayment').last);
    expect(find.text('Cancelled'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Back'));
    expect(find.text('Settle ₹1,960'), findsOneWidget);
  });

  testWidgets('members settle only their own debts', (tester) async {
    await open(tester, AppRoutes.balances, as: Seed.mohit);
    expect(find.text('Settle ₹1,960'), findsOneWidget);
    expect(find.text('Settle ₹860', skipOffstage: false), findsNothing);
    expect(find.text('Send reminder', skipOffstage: false), findsNothing);
  });

  testWidgets('report shows categories and people', (tester) async {
    await open(tester, AppRoutes.tripReports(Seed.manali));
    expect(find.text('₹9,800'), findsOneWidget);
    expect(find.text('₹2,450'), findsOneWidget);
    expect(find.text('(51%)'), findsOneWidget);
    expect(find.text('Paid ₹5,000'), findsOneWidget);
  });

  test('exported files are real PDF and Excel files', () async {
    final reports = FakeReportRepository(testStore());
    final pdf = await reports.export(Seed.manali, ReportFormat.pdf);
    final text = latin1.decode(pdf);
    expect(text, startsWith('%PDF-1.4'));
    expect(text, contains('Hotel booking'));
    expect(text, endsWith('%%EOF'));

    final excel = await reports.export(Seed.manali, ReportFormat.xlsx);
    expect(excel, isA<Uint8List>());
    final files = ZipDecoder().decodeBytes(excel);
    final sheet = files.firstWhere(
      (file) => file.name == 'xl/worksheets/sheet1.xml',
    );
    expect(utf8.decode(sheet.content), contains('Rs. 9,800'));
  });

  test('file names are safe', () {
    expect(ReportExporter.fileName('Goa / Trip: 2026!'), 'Goa-Trip-2026');
    expect(ReportExporter.fileName('../..'), 'trip-report');
    expect(ReportExporter.fileName('मनाली'), isNot('trip-report'));
  });
}
