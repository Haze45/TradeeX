import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/errors/domain_exception.dart';
import 'package:trade_x/features/trading/data/datasources/order_local_data_source.dart';
import 'package:trade_x/features/trading/data/datasources/portfolio_local_data_source.dart';
import 'package:trade_x/features/trading/data/models/order_model.dart';
import 'package:trade_x/features/trading/data/models/portfolio_model.dart';
import 'package:trade_x/features/trading/data/repositories/portfolio_repository_impl.dart';
import 'package:trade_x/features/trading/domain/entities/holding_entity.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';

const String journalKey = 'pending_order_transaction';

void main() {
  late Directory temporaryDirectory;
  late Box<dynamic> portfolioBox;
  late Box<dynamic> ordersBox;
  late Box<dynamic> settingsBox;
  late PortfolioRepositoryImpl repository;

  Future<void> openDatabase() async {
    portfolioBox = await Hive.openBox<dynamic>(AppConstants.portfolioBox);
    ordersBox = await Hive.openBox<dynamic>(AppConstants.ordersBox);
    settingsBox = await Hive.openBox<dynamic>(AppConstants.settingsBox);

    repository = PortfolioRepositoryImpl(
      portfolioDataSource: PortfolioLocalDataSource(portfolioBox),
      orderDataSource: OrderLocalDataSource(ordersBox),
      settingsBox: settingsBox,
    );
  }

  Future<void> closeDatabase() async {
    await repository.dispose();
    await Hive.close();
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'trade_x_recovery_test_',
    );

    Hive.init(temporaryDirectory.path);
    await openDatabase();
  });

  tearDown(() async {
    await closeDatabase();
    await temporaryDirectory.delete(recursive: true);
  });

  test('recovers portfolio and order from a pending journal', () async {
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
      id: 'recovery-order-1',
      symbol: 'RELIANCE',
      side: OrderSide.buy,
      quantity: 2,
      executionPricePaise: 100000,
      totalValuePaise: 200000,
      executedAt: DateTime.utc(2026, 1, 1, 10),
    );

    await settingsBox.put(journalKey, {
      'portfolio': PortfolioModel.fromEntity(expectedPortfolio).toMap(),
      'order': OrderModel.fromEntity(expectedOrder).toMap(),
    });

    // Simulate application startup: the repository recovers when
    // getPortfolio triggers initialization.
    final recovered = await repository.getPortfolio();

    expect(recovered.wallet.balancePaise, 49800000);
    expect(recovered.holdings, hasLength(1));
    expect(recovered.holdings.single.symbol, 'RELIANCE');
    expect(recovered.holdings.single.quantity, 2);
    expect(recovered.holdings.single.totalInvestedPaise, 200000);

    final orders = await repository.getOrderHistory();

    expect(orders, hasLength(1));
    expect(orders.single.id, 'recovery-order-1');
    expect(orders.single.side, OrderSide.buy);
    expect(orders.single.quantity, 2);

    // Journal is removed only after both writes have completed.
    expect(settingsBox.containsKey(journalKey), isFalse);
  });

  test('recovery is idempotent when portfolio is read repeatedly', () async {
    final expectedPortfolio = PortfolioEntity(
      wallet: const WalletEntity(balancePaise: 49700000),
      holdings: const [
        HoldingEntity(symbol: 'TCS', quantity: 1, totalInvestedPaise: 300000),
      ],
    );

    final expectedOrder = OrderEntity(
      id: 'recovery-order-2',
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 1,
      executionPricePaise: 300000,
      totalValuePaise: 300000,
      executedAt: DateTime.utc(2026, 1, 1, 11),
    );

    await settingsBox.put(journalKey, {
      'portfolio': PortfolioModel.fromEntity(expectedPortfolio).toMap(),
      'order': OrderModel.fromEntity(expectedOrder).toMap(),
    });

    await repository.getPortfolio();
    await repository.getPortfolio();
    await repository.getPortfolio();

    final orders = await repository.getOrderHistory();

    expect(orders, hasLength(1));
    expect(orders.single.id, 'recovery-order-2');
    expect(settingsBox.containsKey(journalKey), isFalse);
  });

  test('throws a persistence exception for a corrupted journal', () async {
    await settingsBox.put(journalKey, {
      'portfolio': {'balancePaise': 40000000, 'holdings': []},
      // The order map is intentionally missing.
    });

    await expectLater(
      repository.getPortfolio(),
      throwsA(
        isA<DomainException>().having(
          (error) => error.code,
          'error code',
          DomainErrorCode.portfolioPersistenceFailed,
        ),
      ),
    );

    // Keep the corrupted journal instead of silently deleting it.
    expect(settingsBox.containsKey(journalKey), isTrue);
  });

  test(
    'initializes a new portfolio when no snapshot or journal exists',
    () async {
      final portfolio = await repository.getPortfolio();

      expect(
        portfolio.wallet.balancePaise,
        AppConstants.initialWalletBalancePaise,
      );
      expect(portfolio.holdings, isEmpty);
      expect(settingsBox.containsKey(journalKey), isFalse);
    },
  );

  test('recovers a transaction after reopening the Hive database', () async {
    final expectedPortfolio = PortfolioEntity(
      wallet: const WalletEntity(balancePaise: 49600000),
      holdings: const [
        HoldingEntity(symbol: 'INFY', quantity: 2, totalInvestedPaise: 400000),
      ],
    );

    final expectedOrder = OrderEntity(
      id: 'recovery-after-restart',
      symbol: 'INFY',
      side: OrderSide.buy,
      quantity: 2,
      executionPricePaise: 200000,
      totalValuePaise: 400000,
      executedAt: DateTime.utc(2026, 1, 1, 12),
    );

    await settingsBox.put(journalKey, {
      'portfolio': PortfolioModel.fromEntity(expectedPortfolio).toMap(),
      'order': OrderModel.fromEntity(expectedOrder).toMap(),
    });

    // Close the first repository and database to simulate an app exit.
    await closeDatabase();

    // Reopen the same on-disk database with a fresh repository.
    Hive.init(temporaryDirectory.path);
    await openDatabase();

    final recovered = await repository.getPortfolio();
    final orders = await repository.getOrderHistory();

    expect(recovered.wallet.balancePaise, 49600000);
    expect(recovered.holdings, hasLength(1));
    expect(recovered.holdings.single.symbol, 'INFY');
    expect(recovered.holdings.single.quantity, 2);

    expect(orders, hasLength(1));
    expect(orders.single.id, 'recovery-after-restart');

    expect(settingsBox.containsKey(journalKey), isFalse);
  });
}
