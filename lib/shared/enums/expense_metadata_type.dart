enum ExpenseMetadataType {
  creditCardPayment,
  receiptImage,
  location,
  recurringPayment,
}

extension ExpenseMetadataTypeExtension on ExpenseMetadataType {
  String get value {
    switch (this) {
      case ExpenseMetadataType.creditCardPayment:
        return 'credit_card_payment';
      case ExpenseMetadataType.receiptImage:
        return 'receipt_image';
      case ExpenseMetadataType.location:
        return 'location';
      case ExpenseMetadataType.recurringPayment:
        return 'recurring_payment';
    }
  }
}