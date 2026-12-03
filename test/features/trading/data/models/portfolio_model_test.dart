import 'package:flutter_test/flutter_test.dart';
import 'package:trade_x/features/trading/data/models/portfolio_model.dart';

void main() {
  Map<String, dynamic> validPortfolio() {
    return {
      'balancePaise': 50000000,
      'holdings': [
        {'symbol': 'RELIANCE', 'quantity': 2, 'totalInvestedPaise': 200000},
        {'symbol': 'TCS', 'quantity': 1, 'totalInvestedPaise': 300000},
      ],
    };
  }

  test('parses a valid portfolio', () {
    final portfolio = PortfolioModel.fromMap(validPortfolio()).toEntity();

    expect(portfolio.wallet.balancePaise, 50000000);
    expect(portfolio.holdings, hasLength(2));
    expect(portfolio.holdings.first.symbol, 'RELIANCE');
  });

  test('rejects a negative wallet balance', () {
    final map = validPortfolio()..['balancePaise'] = -100;

    expect(() => PortfolioModel.fromMap(map), throwsFormatException);
  });

  test('rejects an unsupported stock symbol', () {
    final map = validPortfolio();
    map['holdings'][0]['symbol'] = 'UNKNOWN';

    expect(() => PortfolioModel.fromMap(map), throwsFormatException);
  });

  test('rejects duplicate stock holdings', () {
    final map = validPortfolio();

    map['holdings'].add({
      'symbol': 'RELIANCE',
      'quantity': 1,
      'totalInvestedPaise': 100000,
    });

    expect(() => PortfolioModel.fromMap(map), throwsFormatException);
  });

  test('rejects zero and negative quantities', () {
    for (final quantity in [0, -1]) {
      final map = validPortfolio();
      map['holdings'][0]['quantity'] = quantity;

      expect(() => PortfolioModel.fromMap(map), throwsFormatException);
    }
  });

  test('rejects non-positive invested amounts', () {
    for (final amount in [0, -100]) {
      final map = validPortfolio();
      map['holdings'][0]['totalInvestedPaise'] = amount;

      expect(() => PortfolioModel.fromMap(map), throwsFormatException);
    }
  });

  test('rejects a non-list holdings value', () {
    final map = validPortfolio()..['holdings'] = 'invalid';

    expect(() => PortfolioModel.fromMap(map), throwsFormatException);
  });
}
