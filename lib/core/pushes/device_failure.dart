/// Why registering or forgetting this phone's push token didn't work.
/// Nothing on screen says so: the next open tries again, and sign-out goes
/// on regardless. It is told apart for the tests and the logs.
enum DeviceProblem {
  /// Nobody is signed in (RD001).
  signedOut,

  /// The caller has no profile yet (RD002).
  noProfile,

  /// The server refused the token, the platform or the zone (23514).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A register or forget that didn't work.
class DeviceFailure implements Exception {
  const DeviceFailure(this.problem);

  final DeviceProblem problem;

  @override
  String toString() => 'DeviceFailure(${problem.name})';
}

/// The problem a server error [code] means: the SQLSTATE `register_device`
/// or `forget_device` raised, which PostgREST passes on as the error's
/// code. Only the code is read, never the message.
DeviceProblem deviceProblemForCode(String? code) => switch (code) {
  'RD001' => DeviceProblem.signedOut,
  'RD002' => DeviceProblem.noProfile,
  '23514' => DeviceProblem.refused,
  _ => DeviceProblem.unreachable,
};
