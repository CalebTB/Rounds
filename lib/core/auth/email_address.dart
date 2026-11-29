/// An email address as the sign-in reads it.
abstract final class EmailAddress {
  /// [typed] without the spaces around it and in lower case, as Supabase
  /// keeps it, so the same address always matches itself.
  static String tidy(String typed) => typed.trim().toLowerCase();

  /// Whether a tidied address could be one: something, an @, and a domain
  /// with a dot, with no spaces. Supabase checks it properly; this only
  /// saves sending what can't be one.
  static bool couldBe(String tidied) => _shape.hasMatch(tidied);

  static final _shape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
}
