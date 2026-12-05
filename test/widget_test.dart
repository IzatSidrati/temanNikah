import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nikah_plan/main.dart';
import 'package:nikah_plan/models/wedding_info.dart';
import 'package:nikah_plan/providers/wedding_provider.dart';
import 'package:nikah_plan/services/ad_service.dart';
import 'package:nikah_plan/services/backup_service.dart';
import 'package:nikah_plan/theme/app_theme.dart';
import 'package:nikah_plan/utils/formatters.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('First install shows master data form and saves into dashboard',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const NikahPlanApp());
    await tester.pumpAndSettle();

    // First-install onboarding form appears
    expect(find.text('Selamat Datang di TemanNikah'), findsOneWidget);
    expect(find.text('1. Data Calon Mempelai'), findsOneWidget);

    // Fill required master data fields
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Mempelai Pria *'),
      'Dimas Pratama',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Mempelai Wanita *'),
      'Nadia Safitri',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Lokasi / Kota / Venue *'),
      'Gedung Sate, Bandung',
    );

    // Scroll to submit button and tap
    final submitBtn = find.text('Simpan & Mulai Rencanakan Pernikahan');
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Navigates straight into Dashboard showing saved couple names
    expect(find.text('Teman Nikah'), findsOneWidget);
    expect(find.textContaining('Dimas Pratama'), findsOneWidget);
    expect(find.textContaining('Nadia Safitri'), findsOneWidget);

    // Checklist tab is pre-populated with personalized couple PICs
    await tester.tap(find.text('Checklist'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dimas & Nadia'), findsWidgets);
    expect(find.textContaining('Rian & Sarah'), findsNothing);
  });

  test(
      'Initial setup always pre-fills checklist & rundown even when sample data is off',
      () async {
    SharedPreferences.setMockInitialValues({});
    final provider = WeddingProvider();
    await provider.loadData();

    await provider.completeInitialSetup(
      info: WeddingInfo(
        groomName: 'Budi Santoso',
        brideName: 'Siti Rahma',
        weddingDate: DateTime(2027, 6, 15),
        weddingLocation: 'Pendopo Agung, Yogyakarta',
        totalBudget: 120000000,
      ),
      theme: WeddingThemePalette.roseGold,
      useTemplateData: false,
    );

    expect(provider.checklist, isNotEmpty);
    expect(provider.rundowns, isNotEmpty);
    expect(provider.completedChecklistCount, 0);
    expect(provider.checklist.first.pic, 'Budi & Siti');
    expect(
      provider.rundowns.any((r) => r.location == 'Pendopo Agung, Yogyakarta'),
      isTrue,
    );
    expect(provider.expenses, isEmpty);
    expect(provider.guests, isEmpty);
    expect(provider.vendors, isEmpty);
  });

  test('ThousandsSeparatorInputFormatter formats 1000000 to 1.000.000', () {
    final formatter = ThousandsSeparatorInputFormatter();
    final res = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '1000000',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    expect(res.text, '1.000.000');
    expect(Formatters.parseCurrency(res.text), 1000000.0);
  });

  test('AdService uses Google test Ad Unit IDs in non-release mode', () {
    expect(AdService.bannerAdUnitId, startsWith('ca-app-pub-3940256099942544/'));
    expect(AdService.interstitialAdUnitId, startsWith('ca-app-pub-3940256099942544/'));
    expect(AdService.rewardedAdUnitId, startsWith('ca-app-pub-3940256099942544/'));
    expect(AdService.nativeAdUnitId, startsWith('ca-app-pub-3940256099942544/'));
  });

  test('BackupService restores nikah_setup_completed from legacy backup', () async {
    SharedPreferences.setMockInitialValues({
      'nikah_setup_completed': false,
      'nikah_is_onboarded': false,
    });

    final legacyBackup = jsonEncode({
      'app': 'Teman Nikah',
      'version': '1.0.0',
      'exported_at': '2026-01-01T10:00:00.000',
      'data': {
        'nikah_is_onboarded': true,
      },
    });

    final result = await BackupService().importBackup(legacyBackup);
    expect(result.success, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('nikah_setup_completed'), isTrue);
    expect(prefs.getBool('nikah_is_onboarded'), isTrue);
  });
}
