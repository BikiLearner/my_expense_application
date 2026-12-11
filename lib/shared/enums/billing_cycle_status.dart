
enum BillingCycleStatus {
  active,
  closed,
  upcoming;

  String get value => name;

  static BillingCycleStatus fromValue(String? value) {
    return BillingCycleStatus.values.firstWhere(
          (status) => status.name == value,
      orElse: () => BillingCycleStatus.active,
    );
  }
}
