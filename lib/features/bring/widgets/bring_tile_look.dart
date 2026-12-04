import '../models/bring_list.dart';
import '../models/slot.dart';

/// How one thing's tile looks to the signed-in person (MvpBring,
/// MvpBringMine, MvpBringHost; Motion 20).
enum BringTileLook {
  /// Open, and you can claim it: a 2px `lavender` outline and Claim.
  claimable,

  /// Open, but you already claim another: the outline and "Still open".
  stillOpen,

  /// A friend is bringing it: `surface` (`bg` on the card) with a 1px
  /// `outline`, their face and first name.
  friends,

  /// You're bringing it: `mintTint`, your face, "You" and Undo.
  yours;

  /// [slot]'s look in [list].
  static BringTileLook of(BringList list, Slot slot) {
    if (slot.claimedBy == list.personId) return yours;
    if (!slot.isOpen) return friends;
    return list.canClaim ? claimable : stillOpen;
  }
}
