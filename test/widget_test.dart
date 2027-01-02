import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:garigo/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  void useLargeTestViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('GariGo opens the redesigned home with three main actions', (tester) async {
    useLargeTestViewport(tester);
    await tester.pumpWidget(const MaterialApp(home: GariGoHome()));
    await tester.pumpAndSettle();

    expect(find.text('GariGo'), findsOneWidget);
    expect(find.text('আপনি কী করতে চান?'), findsOneWidget);
    expect(find.text('গাড়ি যোগ করুন'), findsOneWidget);
    expect(find.text('খালি গাড়ি খুঁজুন'), findsOneWidget);
    expect(find.text('খালি গাড়ির তালিকা'), findsOneWidget);
  });

  testWidgets('All active cars option opens the list screen', (tester) async {
    useLargeTestViewport(tester);
    await tester.pumpWidget(const MaterialApp(home: GariGoHome()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('খালি গাড়ির তালিকা'));
    await tester.pumpAndSettle();

    expect(find.text('খালি গাড়ির তালিকা'), findsOneWidget);
    expect(find.text('অনলাইন সংযোগ পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।'), findsOneWidget);
  });

  testWidgets('Driver posting option opens the new vehicle information form', (tester) async {
    useLargeTestViewport(tester);
    await tester.pumpWidget(const MaterialApp(home: GariGoHome()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('গাড়ি যোগ করুন').first);
    await tester.pumpAndSettle();

    expect(find.text('চালকের নাম'), findsOneWidget);
    expect(find.text('কোথা থেকে খালি আসবে'), findsOneWidget);
    expect(find.text('কোথায় আসবে'), findsOneWidget);
    expect(find.text('কত তারিখে গাড়ি খালি আসবে'), findsOneWidget);
    expect(find.text('গাড়ির নাম ও মডেল'), findsOneWidget);
    expect(find.text('গাড়ির ছবি (ঐচ্ছিক)'), findsOneWidget);
  });
}
