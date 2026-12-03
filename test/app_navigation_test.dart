import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/app.dart';

void main() {
  testWidgets('dashboard navigates to market and returns correctly', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: TradingApp()));

    await tester.pumpAndSettle();

    expect(find.text('Welcome to TradeX'), findsOneWidget);

    await tester.tap(find.text('Live Market'));
    await tester.pumpAndSettle();

    expect(find.text('Market'), findsOneWidget);
    expect(find.text('10 supported stocks · Mock live feed'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Welcome to TradeX'), findsOneWidget);
    expect(find.text('Live Market'), findsOneWidget);
  });
}
