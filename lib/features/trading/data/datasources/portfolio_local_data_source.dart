import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/core/constants/app_constants.dart';
import 'package:trade_x/features/trading/data/models/portfolio_model.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/domain/entities/wallet_entity.dart';

class PortfolioLocalDataSource {
  static const String snapshotKey = 'portfolio_snapshot';

  final Box<dynamic> box;

  const PortfolioLocalDataSource(this.box);

  Future<PortfolioEntity?> readPortfolio() async {
    final raw = box.get(snapshotKey);

    if (raw == null) return null;

    if (raw is! Map) {
      throw const FormatException('Stored portfolio is invalid.');
    }

    return PortfolioModel.fromMap(raw).toEntity();
  }

  Future<void> writePortfolio(PortfolioEntity portfolio) async {
    final model = PortfolioModel.fromEntity(portfolio);
    await box.put(snapshotKey, model.toMap());
  }

  Future<void> initializeIfMissing() async {
    if (box.containsKey(snapshotKey)) return;

    final initialPortfolio = PortfolioEntity(
      wallet: const WalletEntity(
        balancePaise: AppConstants.initialWalletBalancePaise,
      ),
      holdings: const [],
    );

    await writePortfolio(initialPortfolio);
  }
}
