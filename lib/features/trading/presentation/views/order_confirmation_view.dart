import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';

class OrderConfirmationView extends StatelessWidget {
  final OrderEntity order;

  const OrderConfirmationView({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? AppColors.positive : AppColors.negative;
    final shareLabel = order.quantity == 1 ? 'share' : 'shares';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Order confirmation'),
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 24,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 12),
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.positive,
                            size: 68,
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Order executed successfully',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${isBuy ? 'Bought' : 'Sold'} ${order.quantity} '
                            '$shareLabel of ${order.symbol}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  const _DetailRow(
                                    label: 'Order status',
                                    value: 'Executed',
                                    valueColor: AppColors.positive,
                                  ),
                                  const Divider(height: 24),
                                  _DetailRow(
                                    label: 'Order type',
                                    value: isBuy ? 'BUY' : 'SELL',
                                    valueColor: sideColor,
                                  ),
                                  const SizedBox(height: 16),
                                  _DetailRow(
                                    label: 'Stock',
                                    value: order.symbol,
                                  ),
                                  const SizedBox(height: 16),
                                  _DetailRow(
                                    label: 'Quantity',
                                    value: '${order.quantity}',
                                  ),
                                  const SizedBox(height: 16),
                                  _DetailRow(
                                    label: 'Execution price',
                                    value: MoneyFormatter.formatPaise(
                                      order.executionPricePaise,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  _DetailRow(
                                    label: 'Total value',
                                    value: MoneyFormatter.formatPaise(
                                      order.totalValuePaise,
                                    ),
                                    emphasized: true,
                                  ),
                                  const SizedBox(height: 16),
                                  _OrderIdRow(orderId: order.id),
                                  const SizedBox(height: 16),
                                  _DetailRow(
                                    label: 'Executed at',
                                    value: _formatDateTime(order.executedAt),
                                    compact: true,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: FilledButton(
                              onPressed: () => context.go('/'),
                              child: const Text('Back to dashboard'),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _formatDateTime(DateTime value) {
    final date = value.toLocal();

    String twoDigits(int number) => number.toString().padLeft(2, '0');

    return '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year} '
        '${twoDigits(date.hour)}:${twoDigits(date.minute)}:${twoDigits(date.second)}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasized;
  final bool compact;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasized = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: compact
                  ? 10
                  : emphasized
                  ? 16
                  : 13,
              fontWeight: emphasized ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderIdRow extends StatelessWidget {
  final String orderId;

  const _OrderIdRow({required this.orderId});

  Future<void> _copyOrderId(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: orderId));

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Order ID copied successfully'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          flex: 2,
          child: Text(
            'Order ID',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SelectableText(
                orderId,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 5),
              InkWell(
                onTap: () => _copyOrderId(context),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.copy_rounded,
                      size: 13,
                      color: AppColors.positive,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Copy ID',
                      style: TextStyle(
                        color: AppColors.positive,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
