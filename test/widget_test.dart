import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:garigo/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('GariGo opens the passenger home screen', (tester) async {
    await tester.pumpWidget(const GariGoApp());
    await tester.pumpAndSettle();

    expect(find.text('GariGo • গাড়ি খুঁজুন'), findsOneWidget);
    expect(find.text('কোথায় যেতে চান?'), findsOneWidget);
    expect(find.text('খুঁজুন'), findsOneWidget);
  });

  testWidgets('GariGo navigation opens the trip posting screen', (tester) async {
    await tester.view.setPhysicalSize(const Size(1080, 2400));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const GariGoApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('পোস্ট').last);
    await tester.pumpAndSettle();

    expect(find.text('গাড়ির ট্রিপ পোস্ট করুন'), findsOneWidget);
    expect(find.text('পোস্ট প্রকাশ করুন'), findsOneWidget);
  });

  testWidgets('Location and driver verification controls are visible', (tester) async {
    await tester.view.setPhysicalSize(const Size(1080, 2400));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const GariGoApp());
    await tester.pumpAndSettle();

    expect(find.text('আমার বর্তমান লোকেশন নিন'), findsOneWidget);

    await tester.tap(find.text('ড্রাইভার').last);
    await tester.pumpAndSettle();
    expect(find.text('চালক যাচাই'), findsOneWidget);
  });
}
