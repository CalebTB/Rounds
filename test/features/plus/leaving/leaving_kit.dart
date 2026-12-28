import 'package:rounds/features/plus/pass/group_pass.dart';

/// The end of what is paid for on the boards: Jan 9, in Central.
final paidUntil = DateTime.utc(2027, 1, 9, 18);

/// A pass the signed-in person pays for, renewing on Jan 9 unless said.
GroupPass paidPass({
  PassState state = PassState.active,
  bool isBuyer = true,
  bool renews = true,
  bool test = false,
  DateTime? until,
}) => GroupPass(
  state: state,
  plan: PassPlan.yearly,
  buyerId: 'buyer',
  buyerName: 'Sam',
  isBuyer: isBuyer,
  buyerInGroup: true,
  until: until ?? paidUntil,
  renews: renews,
  test: test,
);
