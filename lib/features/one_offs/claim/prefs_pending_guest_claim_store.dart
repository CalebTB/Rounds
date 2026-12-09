import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/links/event_links.dart';
import 'pending_guest_claim_store.dart';

/// The pending guest claim, kept through `shared_preferences`, as the
/// pending invite is (`PrefsPendingInviteStore`). One a phone: whoever
/// signs in next on it is the one who opened the link.
class PrefsPendingGuestClaimStore implements PendingGuestClaimStore {
  const PrefsPendingGuestClaimStore();

  static const codeKey = 'pending_guest_claim_code';
  static const tokenKey = 'pending_guest_claim_token';

  @override
  Future<EventLinkTap?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(codeKey);
    final token = prefs.getString(tokenKey);
    if (code == null || token == null) return null;
    return (code: code, token: token);
  }

  @override
  Future<void> write(String code, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(codeKey, code);
    await prefs.setString(tokenKey, token);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(codeKey);
    await prefs.remove(tokenKey);
  }
}
