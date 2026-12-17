import '../data/models/visit.dart';

/// Filters visits using the device's local calendar day boundaries.
class VisitDateFilter {
  /// Returns visits created on the local date containing [day].
  static List<Visit> forLocalDay(Iterable<Visit> visits, DateTime day) {
    final start = DateTime(day.year, day.month, day.day).toUtc();
    final end = DateTime(day.year, day.month, day.day + 1).toUtc();
    return visits
        .where(
          (visit) =>
              !visit.createdAt.isBefore(start) && visit.createdAt.isBefore(end),
        )
        .toList();
  }
}
