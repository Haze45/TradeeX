import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/app.dart';

void main() {
  testWidgets('dashboard navigates to market and returns correctly', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TradingApp()));

    await tester.pumpAndSettle();

    // Confirm the dashboard is displayed.
    expect(find.text('Welcome to TradePro'), findsOneWidget);

    // Open the market screen.
    await tester.tap(find.text('Live Market'));
    await tester.pumpAndSettle();

    expect(find.text('Market'), findsOneWidget);
    expect(find.text('10 supported stocks · Mock live feed'), findsOneWidget);

    // Return to the dashboard.
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Welcome to TradePro'), findsOneWidget);
    expect(find.text('Live Market'), findsOneWidget);
  });
}
