import 'format.dart';

/// Warning text when spending moves past 80% or 100% of [budget] with this
/// change; null when no threshold was crossed.
String? budgetAlert({
  required String label,
  required double before,
  required double after,
  required double budget,
}) {
  if (before < budget && after >= budget) {
    return '$label aşıldı: ${formatMoney(after)} / ${formatMoney(budget)}';
  }
  if (before < budget * 0.8 && after >= budget * 0.8) {
    return '$label %80\'e ulaştı: ${formatMoney(after)} / ${formatMoney(budget)}';
  }
  return null;
}
