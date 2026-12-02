import 'package:hive_ce/hive_ce.dart';
import 'package:trade_x/features/watchlist/data/models/watchlist_model.dart';

class WatchlistLocalDataSource {
  final Box<dynamic> box;

  const WatchlistLocalDataSource(this.box);

  Future<List<WatchlistModel>> getAll() async {
    final result = <WatchlistModel>[];

    for (final key in box.keys) {
      final raw = box.get(key);

      if (raw is! Map) {
        continue;
      }

      try {
        final model = WatchlistModel.fromMap(raw);
        result.add(model);
      } catch (_) {
        // Ignore malformed records instead of crashing the entire app.
        // A future diagnostics screen can report corrupted records.
      }
    }

    result.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return result;
  }

  Future<WatchlistModel?> getById(String id) async {
    final raw = box.get(id);

    if (raw is! Map) return null;

    try {
      return WatchlistModel.fromMap(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(WatchlistModel model) async {
    await box.put(model.id, model.toMap());
  }

  Future<void> delete(String id) async {
    await box.delete(id);
  }

  Future<void> clear() async {
    await box.clear();
  }
}
