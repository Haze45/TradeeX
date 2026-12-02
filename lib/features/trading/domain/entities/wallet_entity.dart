class WalletEntity {
  final int balancePaise;

  const WalletEntity({required this.balancePaise});

  WalletEntity copyWith({int? balancePaise}) {
    return WalletEntity(balancePaise: balancePaise ?? this.balancePaise);
  }

  bool hasSufficientBalance(int amountPaise) {
    return balancePaise >= amountPaise;
  }
}
