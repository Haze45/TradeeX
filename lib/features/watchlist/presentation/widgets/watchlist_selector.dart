import 'package:flutter/material.dart';

import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/features/watchlist/domain/entities/watchlist_entity.dart';

class WatchlistSelector extends StatelessWidget {
  final List<WatchlistEntity> watchlists;
  final WatchlistEntity selected;
  final ValueChanged<WatchlistEntity> onSelected;
  final VoidCallback onCreate;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const WatchlistSelector({
    super.key,
    required this.watchlists,
    required this.selected,
    required this.onSelected,
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selected.id,
                isExpanded: true,
                dropdownColor: AppColors.surface,
                items: watchlists.map((watchlist) {
                  return DropdownMenuItem<String>(
                    value: watchlist.id,
                    child: Text(
                      watchlist.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id == null) return;

                  for (final watchlist in watchlists) {
                    if (watchlist.id == id) {
                      onSelected(watchlist);
                      break;
                    }
                  }
                },
              ),
            ),
          ),
          IconButton(
            tooltip: 'Create watchlist',
            onPressed: onCreate,
            icon: const Icon(Icons.add_circle_outline),
          ),
          PopupMenuButton<String>(
            tooltip: 'Watchlist options',
            onSelected: (value) {
              if (value == 'rename') onRename();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Rename'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline),
                  title: Text('Delete'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MarketSectionHeader extends StatelessWidget {
  const MarketSectionHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 360;

        if (compact) {
          return const Row(
            children: [
              Expanded(
                child: Text(
                  'Stock',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                'LTP / Change',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          );
        }

        return const Row(
          children: [
            Expanded(
              flex: 5,
              child: Text(
                'Stocks',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                'LTP',
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Text(
                'Change',
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
            SizedBox(width: 32),
          ],
        );
      },
    );
  }
}
