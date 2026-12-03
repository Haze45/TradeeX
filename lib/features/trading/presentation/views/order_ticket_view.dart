import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trade_x/core/errors/domain_exception.dart';
import 'package:trade_x/core/theme/app_theme.dart';
import 'package:trade_x/core/utils/money_formatter.dart';
import 'package:trade_x/features/market/domain/entities/market_price_entity.dart';
import 'package:trade_x/features/market/presentation/providers/market_providers.dart';
import 'package:trade_x/features/trading/domain/entities/order_entity.dart';
import 'package:trade_x/features/trading/domain/entities/portfolio_entity.dart';
import 'package:trade_x/features/trading/presentation/providers/portfolio_providers.dart';
import 'package:trade_x/features/trading/presentation/providers/trading_providers.dart';
import 'package:uuid/uuid.dart';

class OrderTicketView extends ConsumerStatefulWidget {
  final String symbol;

  const OrderTicketView({super.key, required this.symbol});

  @override
  ConsumerState<OrderTicketView> createState() => _OrderTicketViewState();
}

class _OrderTicketViewState extends ConsumerState<OrderTicketView> {
  static const _uuid = Uuid();

  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );

  OrderSide _side = OrderSide.buy;
  bool _isSubmitting = false;
  String? _errorMessage;

  int get _quantity => int.tryParse(_quantityController.text) ?? 0;

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _changeSide(OrderSide side) {
    setState(() {
      _side = side;
      _errorMessage = null;
    });
  }

  void _changeQuantity(String value) {
    setState(() {
      _errorMessage = null;
    });
  }

  BigInt _calculateOrderValue(int pricePaise, int quantity) {
    return BigInt.from(pricePaise) * BigInt.from(quantity);
  }

  String _formatValue(BigInt value) {
    if (value > BigInt.from(0x7FFFFFFFFFFFFFFF)) {
      return 'Value exceeds supported limit';
    }

    return MoneyFormatter.formatPaise(value.toInt());
  }

  Future<void> _submitOrder(MarketPriceEntity price) async {
    if (_isSubmitting) return;

    final quantity = _quantity;

    if (quantity <= 0) {
      setState(() {
        _errorMessage =
            'Enter a valid whole-number quantity greater than zero.';
      });
      return;
    }

    final portfolio = ref.read(portfolioProvider).asData?.value;

    if (portfolio == null) {
      setState(() {
        _errorMessage = 'Your portfolio is still loading. Please try again.';
      });
      return;
    }

    final orderValue = _calculateOrderValue(price.lastPricePaise, quantity);

    if (orderValue > BigInt.from(0x7FFFFFFFFFFFFFFF)) {
      setState(() {
        _errorMessage = 'Order value exceeds the supported limit.';
      });
      return;
    }

    if (_side == OrderSide.buy &&
        portfolio.wallet.balancePaise < orderValue.toInt()) {
      setState(() {
        _errorMessage = 'Insufficient wallet balance for this order.';
      });
      return;
    }

    if (_side == OrderSide.sell) {
      final holding = portfolio.getHolding(widget.symbol);

      if (holding == null || holding.quantity < quantity) {
        setState(() {
          _errorMessage = 'You do not have enough shares to sell.';
        });
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final order = await ref
          .read(placeOrderProvider)
          .call(
            orderId: _uuid.v4(),
            symbol: widget.symbol,
            side: _side,
            quantity: quantity,
            executedAt: DateTime.now(),
          );

      ref.invalidate(orderHistoryProvider);

      if (!mounted) return;

      context.push('/order-confirmation', extra: order);
    } on DomainException catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Something went wrong while placing your order. '
            'Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final priceAsync = ref.watch(marketPriceProvider(widget.symbol));
    final portfolioAsync = ref.watch(portfolioProvider);

    return Scaffold(
      appBar: AppBar(title: Text('${widget.symbol} Order')),
      body: priceAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(
          child: Text('Unable to load the current market price.'),
        ),
        data: (price) {
          return _buildTicket(price: price, portfolioAsync: portfolioAsync);
        },
      ),
    );
  }

  Widget _buildTicket({
    required MarketPriceEntity price,
    required AsyncValue<PortfolioEntity> portfolioAsync,
  }) {
    final quantity = _quantity;
    final orderValue = _calculateOrderValue(price.lastPricePaise, quantity);

    final portfolio = portfolioAsync.asData?.value;
    final holding = portfolio?.getHolding(widget.symbol);

    final availableBalance = portfolio?.wallet.balancePaise ?? 0;
    final availableQuantity = holding?.quantity ?? 0;

    final canCalculate =
        quantity > 0 && orderValue <= BigInt.from(0x7FFFFFFFFFFFFFFF);

    final hasEnoughBalance =
        canCalculate && availableBalance >= orderValue.toInt();

    final hasEnoughShares = quantity > 0 && availableQuantity >= quantity;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _PriceCard(symbol: widget.symbol, price: price),
          const SizedBox(height: 20),

          const Text(
            'Order type',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _SideButton(
                  label: 'BUY',
                  selected: _side == OrderSide.buy,
                  color: AppColors.positive,
                  onPressed: () => _changeSide(OrderSide.buy),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SideButton(
                  label: 'SELL',
                  selected: _side == OrderSide.sell,
                  color: AppColors.negative,
                  onPressed: () => _changeSide(OrderSide.sell),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          const Text(
            'Quantity',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),

          TextField(
            controller: _quantityController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              TextInputFormatter.withFunction((oldValue, newValue) {
                return RegExp(r'^\d*$').hasMatch(newValue.text)
                    ? newValue
                    : oldValue;
              }),
            ],
            decoration: const InputDecoration(
              hintText: 'Enter quantity',
              suffixText: 'Shares',
            ),
            onChanged: _changeQuantity,
          ),
          const SizedBox(height: 8),

          if (portfolioAsync.hasError)
            const Text(
              'Unable to load your portfolio. Please try again later.',
              style: TextStyle(color: AppColors.negative, fontSize: 12),
            )
          else if (portfolio == null)
            const Text(
              'Loading portfolio information…',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            )
          else if (_side == OrderSide.buy)
            _InfoLine(
              label: 'Available balance',
              value: MoneyFormatter.formatPaise(availableBalance),
              valueColor: hasEnoughBalance
                  ? AppColors.positive
                  : AppColors.negative,
            )
          else
            _InfoLine(
              label: 'Available shares',
              value: '$availableQuantity shares',
              valueColor: hasEnoughShares
                  ? AppColors.positive
                  : AppColors.negative,
            ),

          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 12),

          _InfoLine(
            label: 'Live market price',
            value: MoneyFormatter.formatPaise(price.lastPricePaise),
          ),
          const SizedBox(height: 14),

          _InfoLine(label: 'Order quantity', value: '$quantity shares'),
          const SizedBox(height: 14),

          _InfoLine(
            label: 'Estimated order value',
            value: canCalculate ? _formatValue(orderValue) : '—',
            emphasized: true,
          ),

          const SizedBox(height: 8),
          const Text(
            'The final execution price is taken from the latest market feed '
            'when you submit the order.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),

          if (_errorMessage != null) ...[
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.negative.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.negative.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: AppColors.negative, fontSize: 13),
              ),
            ),
          ],

          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _side == OrderSide.buy
                    ? AppColors.positive
                    : AppColors.negative,
                foregroundColor: Colors.white,
              ),
              onPressed: _isSubmitting || portfolio == null || quantity <= 0
                  ? null
                  : () => _submitOrder(price),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      '${_side == OrderSide.buy ? 'BUY' : 'SELL'} '
                      '${widget.symbol}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  final String symbol;
  final MarketPriceEntity price;

  const _PriceCard({required this.symbol, required this.price});

  @override
  Widget build(BuildContext context) {
    final color = price.isPositive
        ? AppColors.positive
        : price.isNegative
        ? AppColors.negative
        : AppColors.textPrimary;

    final sign = price.isPositive
        ? '+'
        : price.isNegative
        ? '-'
        : '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final priceFontSize = constraints.maxWidth < 300 ? 23.0 : 27.0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  symbol,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    MoneyFormatter.formatPaise(price.lastPricePaise),
                    style: TextStyle(
                      color: color,
                      fontSize: priceFontSize,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$sign${price.changePercentage.abs().toStringAsFixed(2)}% today',
                  style: TextStyle(color: color, fontSize: 13),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onPressed;

  const _SideButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: selected
            ? color.withValues(alpha: 0.16)
            : Colors.transparent,
        foregroundColor: selected ? color : AppColors.textSecondary,
        side: BorderSide(
          color: selected ? color : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasized;

  const _InfoLine({
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 340;

        final labelWidget = Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        );

        final valueWidget = Text(
          value,
          textAlign: compact ? TextAlign.start : TextAlign.end,
          softWrap: true,
          style: TextStyle(
            color: valueColor ?? AppColors.textPrimary,
            fontSize: emphasized ? 16 : 13,
            fontWeight: emphasized ? FontWeight.bold : FontWeight.w600,
          ),
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              labelWidget,
              const SizedBox(height: 5),
              SizedBox(width: double.infinity, child: valueWidget),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: labelWidget),
            const SizedBox(width: 12),
            Flexible(child: valueWidget),
          ],
        );
      },
    );
  }
}
