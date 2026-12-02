import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/app.dart';

void main() {
  testWidgets('TradePro dashboard loads', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TradingApp()));

    await tester.pumpAndSettle();

    expect(find.text('Welcome to TradePro'), findsOneWidget);
    expect(find.text('Live Market'), findsOneWidget);
    expect(find.text('My Watchlists'), findsOneWidget);
    expect(find.text('My Holdings'), findsOneWidget);
    expect(find.text('Order History'), findsOneWidget);
  });
}
