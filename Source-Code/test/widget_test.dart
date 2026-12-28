import 'package:flutter_test/flutter_test.dart';
import 'package:mealmatrix/app/meal_matrix_app.dart';

void main() {
  testWidgets('MealMatrixApp renders splash screen branding',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MealMatrixApp());

    expect(find.text('MealMatrix'), findsOneWidget);
    expect(find.text('Plan Together. Eat Better. Waste Less.'), findsOneWidget);

    // Advance past minimum splash duration and let transition settle.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });
}
