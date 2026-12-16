import 'after_home_show.dart';

/// The one place that decides what, if anything, shows once Home has
/// arrived (whats-new-1, Builds 3).
///
/// It opens on a plain cold start once the tabs are open, the launch cover
/// is gone, Home's arrival motion has ended and no push or link opened the
/// app, then shows at most one of its [shows]: the first due, by
/// `AfterHomeShow.order`. Part A fills it; until then it shows nothing.
class AfterHomeGate {
  AfterHomeGate(List<AfterHomeShow> shows)
    : shows = List.unmodifiable(
        [...shows]..sort((a, b) => a.order.compareTo(b.order)),
      );

  /// The shows in line, lowest `order` first.
  final List<AfterHomeShow> shows;

  /// Home's arrival has ended: told once per open by Home.
  void arrived() {}
}
