// The local stack's test inbox, Mailpit, read through its API: where
// Supabase Auth's sign-in emails land with `local_smtp` on, so a test can
// read the code a friend would read in their email app.
//
// Only this computer's Mailpit, at the address `supabase status` gives
// (`LocalStack.mailpitUrl`).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// One email as Mailpit holds it.
class MailpitEmail {
  const MailpitEmail({
    required this.id,
    required this.to,
    required this.subject,
    required this.text,
    required this.html,
  });

  final String id;
  final List<String> to;
  final String subject;

  /// The plain-text part, or Mailpit's text made from the HTML when the
  /// email has only HTML.
  final String text;
  final String html;

  /// Every run of exactly six digits in the email, its text and HTML both.
  /// Six digits standing alone: not part of a longer number, a colour or an
  /// id.
  Set<String> get sixDigitRuns => {
    for (final part in [text, html])
      for (final match in RegExp(
        r'(?<![0-9A-Za-z#])[0-9]{6}(?![0-9A-Za-z])',
      ).allMatches(part))
        match.group(0)!,
  };

  /// Anything in the email that could be tapped as a link: an anchor, an
  /// href, or an address with a scheme or a `www.`. An image's address
  /// can't be tapped, so images are left out.
  List<String> get links => [
    for (final part in [text, html.replaceAll(_image, '')])
      for (final match in RegExp(
        r'<a\b[^>]*>|href\s*=|[a-z][a-z0-9+.-]*://\S+|www\.\S+',
        caseSensitive: false,
      ).allMatches(part))
        match.group(0)!,
  ];
}

final _image = RegExp(r'<img\b[^>]*>', caseSensitive: false);

class Mailpit {
  Mailpit(this.url) {
    final host = Uri.tryParse(url)?.host;
    if (host != '127.0.0.1' && host != 'localhost') {
      throw StateError(
        'Not the local test inbox: "$url". Turn on local_smtp in '
        'supabase/config.toml and run supabase start.',
      );
    }
  }

  final String url;
  final _http = HttpClient();

  /// The emails sent to [address], newest first.
  Future<List<MailpitEmail>> emailsTo(String address) async {
    final found = await _get(
      '/api/v1/search',
      query: {'query': 'to:"$address"'},
    );
    final summaries = (found['messages'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    return [for (final summary in summaries) await _email(summary['ID'])];
  }

  /// Waits for the [count]th email to [address] to land, for up to
  /// [within], and returns them all, newest first. Supabase Auth hands the
  /// email to Mailpit after it answers, so it can land a moment later.
  Future<List<MailpitEmail>> waitForEmails(
    String address, {
    int count = 1,
    Duration within = const Duration(seconds: 15),
  }) async {
    final deadline = DateTime.now().add(within);
    while (true) {
      final emails = await emailsTo(address);
      if (emails.length >= count) return emails;
      if (DateTime.now().isAfter(deadline)) {
        throw TimeoutException(
          'Only ${emails.length} of $count email(s) to $address reached '
          'Mailpit at $url.',
          within,
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  /// The one 6-digit code in the newest email to [address], once it lands.
  Future<String> codeFor(String address, {int count = 1}) async {
    final newest = (await waitForEmails(address, count: count)).first;
    final codes = newest.sixDigitRuns;
    if (codes.length != 1) {
      throw StateError(
        'The email to $address has ${codes.length} six-digit codes, not '
        'one: $codes',
      );
    }
    return codes.single;
  }

  void close() => _http.close(force: true);

  Future<MailpitEmail> _email(Object? id) async {
    final body = await _get('/api/v1/message/$id');
    return MailpitEmail(
      id: body['ID'] as String,
      to: [
        for (final to in (body['To'] as List? ?? const []))
          ((to as Map<String, dynamic>)['Address'] as String).toLowerCase(),
      ],
      subject: body['Subject'] as String? ?? '',
      text: body['Text'] as String? ?? '',
      html: body['HTML'] as String? ?? '',
    );
  }

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse(url).replace(path: path, queryParameters: query);
    final request = await _http.getUrl(uri);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode != HttpStatus.ok) {
      throw StateError('Mailpit answered ${response.statusCode}: $body');
    }
    return jsonDecode(body) as Map<String, dynamic>;
  }
}
