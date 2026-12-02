import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/features/trading/data/datasources/order_local_data_source.dart';
import 'package:trade_x/features/trading/data/datasources/portfolio_local_data_source.dart';
import 'package:trade_x/features/trading/data/models/order_model.dart';
import 'package:trade_x/features/trading/data/models/portfolio_model.dart';
import 'package:trade_x/features/trading/data/repositories/portfolio_repository_impl.dart';
import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';

void main() {
  late Directory temporaryDirectory;
  late Box<dynamic> portfolioBox;
  late Box<dynamic> ordersBox;
  late Box<dynamic> settingsBox;
  late PortfolioRepositoryImpl repository;

  const journalKey = 'pending_order_transaction';

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'trade_x_live_recovery_test_',
    );

    Hive.init(temporaryDirectory.path);

    portfolioBox = await Hive.openBox<dynamic>(AppConstants.portfolioBox);
    ordersBox = await Hive.openBox<dynamic>(AppConstants.ordersBox);
    settingsBox = await Hive.openBox<dynamic>(AppConstants.settingsBox);

    repository = PortfolioRepositoryImpl(
      portfolioDataSource: PortfolioLocalDataSource(portfolioBox),
      orderDataSource: OrderLocalDataSource(ordersBox),
      settingsBox: settingsBox,
    );
  });

  tearDown(() async {
    await repository.dispose();
    await Hive.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test(
    'order-history recovery notifies an active portfolio listener',
    () async {
      // Initialize the repository before subscribing.
      final initialPortfolio = await repository.getPortfolio();

      final initialEvent = Completer<PortfolioEntity>();
      final recoveredEvent = Completer<PortfolioEntity>();
      var eventCount = 0;

      final subscription = repository.watchPortfolio().listen((portfolio) {
        eventCount++;

        if (eventCount == 1 && !initialEvent.isCompleted) {
          initialEvent.complete(portfolio);
        } else if (eventCount == 2 && !recoveredEvent.isCompleted) {
          recoveredEvent.complete(portfolio);
        }
      });

      try {
        // Wait until the listener receives its initial snapshot.
        final initial = await initialEvent.future.timeout(
          const Duration(seconds: 2),
        );

        expect(
          initial.wallet.balancePaise,
          initialPortfolio.wallet.balancePaise,
        );

        final expectedPortfolio = PortfolioEntity(
          wallet: const WalletEntity(balancePaise: 49800000),
          holdings: const [
            HoldingEntity(
              symbol: 'RELIANCE',
              quantity: 2,
              totalInvestedPaise: 200000,
            ),
          ],
        );

        final expectedOrder = OrderEntity(
          id: 'live-recovery-order',
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          quantity: 2,
          executionPricePaise: 100000,
          totalValuePaise: 200000,
          executedAt: DateTime.utc(2026, 1, 1, 10),
        );

        // Simulate an interrupted transaction discovered while
        // the application is already running.
        await settingsBox.put(journalKey, {
          'portfolio': PortfolioModel.fromEntity(expectedPortfolio).toMap(),
          'order': OrderModel.fromEntity(expectedOrder).toMap(),
        });

        // Reading order history must trigger recovery.
        final orders = await repository.getOrderHistory();

        expect(orders, hasLength(1));
        expect(orders.single.id, 'live-recovery-order');

        // The existing portfolio listener must receive the recovered data.
        final recovered = await recoveredEvent.future.timeout(
          const Duration(seconds: 2),
        );

        expect(recovered.wallet.balancePaise, 49800000);
        expect(recovered.holdings, hasLength(1));
        expect(recovered.holdings.single.symbol, 'RELIANCE');
        expect(recovered.holdings.single.quantity, 2);

        expect(settingsBox.containsKey(journalKey), isFalse);
      } finally {
        await subscription.cancel();
      }
    },
  );
}
