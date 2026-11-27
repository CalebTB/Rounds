/// Where the router sends someone, given whether they're signed in.
///
/// Signed out, every place leads to [signInPath]. Signed in, [signInPath]
/// leads to [homePath]. Returns null to stay put.
String? authRedirect({
  required bool signedIn,
  required String location,
  required String signInPath,
  required String homePath,
}) {
  final onSignIn = location == signInPath;
  if (!signedIn) return onSignIn ? null : signInPath;
  return onSignIn ? homePath : null;
}
