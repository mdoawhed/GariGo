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

  testWidgets('GariGo opens the passenger home screen', (tester) async {
    useLargeTestViewport(tester);
    await tester.pumpWidget(const MaterialApp(home: GariGoHome()));
    await tester.pumpAndSettle();

    expect(find.text('GariGo • গাড়ি খুঁজুন'), findsOneWidget);
    expect(find.text('কোথায় যেতে চান?'), findsOneWidget);
    expect(find.text('কোথা থেকে'), findsOneWidget);
    expect(find.text('কোথায় যাবেন'), findsOneWidget);
  });

  testWidgets('GariGo navigation opens the trip posting screen', (tester) async {
    useLargeTestViewport(tester);
    await tester.pumpWidget(const MaterialApp(home: GariGoHome()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('পোস্ট').last);
    await tester.pumpAndSettle();

    expect(find.text('গাড়ির ট্রিপ পোস্ট করুন'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('পোস্ট প্রকাশ করুন'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('পোস্ট প্রকাশ করুন'), findsOneWidget);
  });

  testWidgets('Location and driver verification controls are visible', (tester) async {
    useLargeTestViewport(tester);
    await tester.pumpWidget(const MaterialApp(home: GariGoHome()));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('আমার বর্তমান লোকেশন নিন'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('আমার বর্তমান লোকেশন নিন'), findsOneWidget);

    await tester.tap(find.text('ড্রাইভার').last);
    await tester.pumpAndSettle();
    expect(find.text('চালক যাচাই'), findsOneWidget);
  });
}
