import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../../../core/theme/timing.dart';
import 'apple_notices.dart';

/// A purchase as Apple handed it to the phone: Apple's id for it, and the
/// whole of it with Apple's signature.
typedef SignedPurchase = ({int id, String signed});

/// Takes Apple's purchases to the server, and tells Apple a purchase is
/// finished only once the server has it (plus-1 Part S). One that isn't
/// finished comes back from Apple the next time Rounds opens, so none is
/// lost to a phone that went offline or was put away.
class PurchaseHandOver {
  PurchaseHandOver(
    this._notices, {
    required Future<void> Function(Duration) wait,
  }) : _wait = wait;

  final AppleNotices _notices;
  final Future<void> Function(Duration) _wait;

  /// The purchases [untilAnswered] is seeing to, by what Apple signed: a
  /// refund has the id of the purchase it takes back.
  final _seeingTo = <String>{};

  bool _closed = false;

  /// The wait before the second try. Each wait after it is twice the last,
  /// up to [_longestWait].
  static final _firstWait = LoadingTiming.giveUpAfter ~/ 5;
  static const _longestWait = Duration(minutes: 5);

  /// Sends [purchase] one time.
  Future<NoticeAnswer> once(SignedPurchase purchase) async {
    final answer = await _notices.send(purchase.signed);
    if (answer.serverHasIt) await _finish(purchase);
    return answer;
  }

  /// Sends [purchase] until the server answers, for as long as Rounds is
  /// open, and calls [onAnswer] with what it said. Nothing happens for one
  /// already being seen to.
  Future<void> untilAnswered(
    SignedPurchase purchase,
    void Function(NoticeAnswer answer) onAnswer,
  ) async {
    if (!_seeingTo.add(purchase.signed)) return;
    try {
      var wait = _firstWait;
      while (!_closed) {
        final answer = await once(purchase);
        if (answer != NoticeAnswer.unreached) return onAnswer(answer);
        await _wait(wait);
        wait = wait * 2 > _longestWait ? _longestWait : wait * 2;
      }
    } finally {
      _seeingTo.remove(purchase.signed);
    }
  }

  /// The server has the purchase whether or not this works. If it doesn't,
  /// Apple brings the purchase back and it is sent, and finished, again.
  Future<void> _finish(SignedPurchase purchase) async {
    try {
      await SK2Transaction.finish(purchase.id);
    } on Exception {
      return;
    }
  }

  void close() => _closed = true;
}
