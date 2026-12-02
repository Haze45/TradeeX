import 'dart:async';

import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/core/errors/domain_exception.dart';
import 'package:trade_x/features/trading/data/datasources/order_local_data_source.dart';
import 'package:trade_x/features/trading/data/datasources/portfolio_local_data_source.dart';
import 'package:trade_x/features/trading/data/models/order_model.dart';
import 'package:trade_x/features/trading/data/models/portfolio_model.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/repositories/portfolio_repository.dart';

class PortfolioRepositoryImpl implements PortfolioRepository {
  static const String _journalKey = 'pending_order_transaction';

  final PortfolioLocalDataSource portfolioDataSource;
  final OrderLocalDataSource orderDataSource;
  final Box<dynamic> settingsBox;

  final StreamController<PortfolioEntity> _updates =
      StreamController<PortfolioEntity>.broadcast();

  PortfolioEntity? _currentPortfolio;
  Future<void>? _initialization;

  PortfolioRepositoryImpl({
    required this.portfolioDataSource,
    required this.orderDataSource,
    required this.settingsBox,
  });

  Future<void> _ensureInitialized() {
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    await _recoverPendingTransaction();
    await portfolioDataSource.initializeIfMissing();
    _currentPortfolio = await portfolioDataSource.readPortfolio();
  }

  Future<void> _recoverPendingTransaction() async {
    final rawJournal = settingsBox.get(_journalKey);

    if (rawJournal == null) return;

    if (rawJournal is! Map) {
      throw const DomainException(
        code: DomainErrorCode.portfolioPersistenceFailed,
        message: 'The pending order transaction is corrupted.',
      );
    }

    try {
      final portfolioMap = rawJournal['portfolio'];
      final orderMap = rawJournal['order'];

      if (portfolioMap is! Map || orderMap is! Map) {
        throw const FormatException('Invalid transaction journal.');
      }

      final portfolio = PortfolioModel.fromMap(portfolioMap).toEntity();
      final order = OrderModel.fromMap(orderMap).toEntity();

      // Replaying the snapshot and order is safe because the portfolio
      // is a complete snapshot and the order is keyed by its unique ID.
      await portfolioDataSource.writePortfolio(portfolio);
      await orderDataSource.save(order);
      await settingsBox.delete(_journalKey);

      _currentPortfolio = await portfolioDataSource.readPortfolio();
    } catch (error) {
      throw DomainException(
        code: DomainErrorCode.portfolioPersistenceFailed,
        message: 'Could not recover the previous order: $error',
      );
    }
  }

  @override
  Future<PortfolioEntity> getPortfolio() async {
    await _ensureInitialized();
    await _recoverPendingTransaction();

    // Refresh the snapshot from storage so the returned value is not
    // an outdated in-memory copy.
    _currentPortfolio = await portfolioDataSource.readPortfolio();

    final portfolio = _currentPortfolio;

    if (portfolio == null) {
      throw const DomainException(
        code: DomainErrorCode.portfolioPersistenceFailed,
        message: 'Portfolio could not be loaded.',
      );
    }

    return portfolio;
  }

  @override
  Stream<PortfolioEntity> watchPortfolio() {
    return Stream<PortfolioEntity>.multi((controller) async {
      await _ensureInitialized();

      // Subscribe before emitting the initial value to avoid missing
      // a commit between the initial snapshot and stream subscription.
      final subscription = _updates.stream.listen(
        controller.add,
        onError: controller.addError,
      );

      final current = _currentPortfolio;

      if (current != null) {
        controller.add(current);
      }

      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<List<OrderEntity>> getOrderHistory() async {
    await _ensureInitialized();
    return orderDataSource.getAll();
  }

  @override
  Future<void> commitOrder({
    required PortfolioEntity portfolio,
    required OrderEntity order,
  }) async {
    await _ensureInitialized();

    await _recoverPendingTransaction();

    try {
      if (await orderDataSource.contains(order.id)) {
        throw const DomainException(
          code: DomainErrorCode.invalidOrder,
          message: 'This order has already been recorded.',
        );
      }

      final portfolioMap = PortfolioModel.fromEntity(portfolio).toMap();

      final orderMap = OrderModel.fromEntity(order).toMap();

      // First persist a journal containing everything needed to replay
      // the transaction after an interrupted write.
      await settingsBox.put(_journalKey, {
        'portfolio': portfolioMap,
        'order': orderMap,
      });

      // Apply both writes. If the app closes between them, the journal
      // is replayed on the next repository initialization.
      await portfolioDataSource.writePortfolio(portfolio);
      await orderDataSource.save(order);

      // Remove the journal only after both writes succeed.
      await settingsBox.delete(_journalKey);

      _currentPortfolio = portfolio;
      _updates.add(portfolio);
    } on DomainException {
      rethrow;
    } catch (error) {
      throw DomainException(
        code: DomainErrorCode.portfolioPersistenceFailed,
        message: 'Could not save the order. Please try again. $error',
      );
    }
  }

  Future<void> dispose() async {
    await _updates.close();
  }
}
