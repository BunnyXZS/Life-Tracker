/// Evaluation-period cadence for a Contract's frequency/target terms (§8).
enum ContractPeriod { day, week, month }

ContractPeriod periodFromString(String value) =>
    ContractPeriod.values.firstWhere((p) => p.name == value);

DateTime periodEndFor(DateTime periodStart, ContractPeriod period) {
  switch (period) {
    case ContractPeriod.day:
      return periodStart.add(const Duration(days: 1));
    case ContractPeriod.week:
      return periodStart.add(const Duration(days: 7));
    case ContractPeriod.month:
      return DateTime(periodStart.year, periodStart.month + 1, periodStart.day);
  }
}
