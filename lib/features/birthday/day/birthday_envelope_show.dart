import 'package:flutter/widgets.dart';

import '../../../core/after_home/after_home_show.dart';
import 'birthday_envelopes.dart';

/// The birthday person's envelope, as a show of the after-Home gate
/// (bday-1, Builds 13): first in line, ahead of the tour's offer (10) and
/// What's new (20), so on a plain start on their birthday the card comes
/// first and the others wait for a later open.
///
/// Due while a card sent today hasn't come up on this phone. Shown, it
/// brings up every such envelope in turn (`BirthdayEnvelopes.showDue`),
/// the first already up on a cold start and rising after setup.
/// A return to the app is `BirthdayEnvelopeWatch`'s.
class BirthdayEnvelopeShow implements AfterHomeShow {
  const BirthdayEnvelopeShow(this._envelopes);

  /// Its place in the gate's line: ahead of everything (bday-1, plan).
  static const place = 0;

  final BirthdayEnvelopes _envelopes;

  @override
  int get order => place;

  @override
  Future<bool> isDue() async => (await _envelopes.due()).isNotEmpty;

  @override
  Future<void> show(BuildContext context, AfterHomeDoor door) =>
      _envelopes.showDue(context, rise: door != AfterHomeDoor.coldStart);
}
