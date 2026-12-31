import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tawkeel_office/main.dart';

void main() {
  testWidgets('App loads Arabic RTL shell and parses client National ID',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const TawkeelOfficeApp());
    await tester.pumpAndSettle();

    // Verify 4 bottom navigation tabs
    expect(find.text('توكيل جديد'), findsOneWidget);
    expect(find.text('الموظفون'), findsOneWidget);
    expect(find.text('صيغ الوكالة'), findsOneWidget);
    expect(find.text('السجل'), findsOneWidget);

    // Enter a valid 14-digit Egyptian National ID
    final nidField = find.widgetWithText(TextField, 'الرقم القومي (14 رقماً) *');
    expect(nidField, findsOneWidget);
    await tester.enterText(nidField, '28808150101234');
    await tester.pump();

    // Verify auto-extracted birth date, gender, and governorate
    expect(find.textContaining('15/08/1988'), findsOneWidget);
    expect(find.text('ذكر'), findsOneWidget);
    expect(find.textContaining('القاهرة'), findsOneWidget);

    // Switch to Staff tab and verify fixed lawyers are displayed
    await tester.tap(find.text('الموظفون'));
    await tester.pumpAndSettle();
    expect(find.textContaining('أ. أحمد محمد عبد الرحمن'), findsOneWidget);

    // Switch to Templates tab and verify fixed POA templates are displayed
    await tester.tap(find.text('صيغ الوكالة'));
    await tester.pumpAndSettle();
    expect(find.text('توكيل رسمي عام في القضايا'), findsOneWidget);
  });
}
