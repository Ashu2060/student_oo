import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_verification_system/main.dart';

void main() {
  testWidgets('Verify Login Screen loads essential elements', (WidgetTester tester) async {

    await tester.pumpWidget(const StudentVerificationApp());
    await tester.pumpAndSettle();

    /// 1. Main Title
    expect(find.text('Welcome to Student Verification Portal'), findsOneWidget);

    /// 2. Role Selector
    expect(find.text('Student'), findsOneWidget);

    /// 3. Student form fields
    expect(find.widgetWithText(TextFormField, 'Name'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Roll Number'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Student ID'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Password'), findsOneWidget);

    /// 4. Main CTA button
    expect(find.widgetWithText(ElevatedButton, 'Proceed to Verification'), findsOneWidget);

    /// 5. Checkbox label
    expect(find.text('I verify the above details'), findsOneWidget);

    /// 6. Switch to Admin
    await tester.tap(find.text('Admin'));
    await tester.pump();

    /// 7. Admin Button text
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);

    /// 8. Student Roll Number should disappear
    expect(find.widgetWithText(TextFormField, 'Roll Number'), findsNothing);
  });
}
