enum TransactionType {
  expense,
  income;

  String get dbValue => name;

  String get label => switch (this) {
        TransactionType.expense => 'Pengeluaran',
        TransactionType.income => 'Pemasukan',
      };

  static TransactionType fromDb(String value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}
