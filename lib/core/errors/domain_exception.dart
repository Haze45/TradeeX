enum DomainErrorCode {
  invalidSymbol,
  invalidQuantity,
  invalidOrder,
  invalidPortfolio,
  insufficientBalance,
  insufficientHoldings,
  watchlistNotFound,
  duplicateStock,
  watchlistNameRequired,
  watchlistAlreadyExists,
  invalidReorderIndex,
  priceUnavailable,
  orderValueOverflow,
  portfolioPersistenceFailed,
}

class DomainException implements Exception {
  final DomainErrorCode code;
  final String message;

  const DomainException({required this.code, required this.message});

  @override
  String toString() => message;
}
