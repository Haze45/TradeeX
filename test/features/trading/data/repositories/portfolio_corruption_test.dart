import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/core/errors/domain_exception.dart';
import 'package:trade_x/features/trading/data/datasources/order_local_data_source.dart';
import 'package:trade_x/features/trading/data/datasources/portfolio_local_data_source.dart';
import 'package:trade_x/features/trading/data/repositories/portfolio_repository_impl.dart';

void main() {
  late Directory temporaryDirectory;
  late Box<dynamic> portfolioBox;
  late Box<dynamic> ordersBox;
  late Box<dynamic> settingsBox;
  late PortfolioRepositoryImpl repository;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'trade_x_corruption_test_',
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
    'reports malformed portfolio data without replacing the saved snapshot',
    () async {
      const snapshotKey = PortfolioLocalDataSource.snapshotKey;

      final corruptedSnapshot = {
        'balancePaise': 'not-an-integer',
        'holdings': [],
      };

      await portfolioBox.put(snapshotKey, corruptedSnapshot);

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

      // The invalid data must remain available for diagnosis or recovery.
      expect(portfolioBox.get(snapshotKey), equals(corruptedSnapshot));
    },
  );

  test('reports a non-map portfolio snapshot as corrupted', () async {
    const snapshotKey = PortfolioLocalDataSource.snapshotKey;

    await portfolioBox.put(snapshotKey, 'invalid portfolio data');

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

    expect(portfolioBox.get(snapshotKey), 'invalid portfolio data');
  });
}
