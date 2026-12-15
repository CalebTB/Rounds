import 'generated/app_spacing.dart';

/// The amounts Chat piece 6's chips are drawn with, where no token names
/// them (V2ChatSuggest).
///
/// Hand-written, each named once with the board it comes from. Imported
/// by `lib/features/chat_suggest/` itself, so this piece adds nothing to
/// `theme.dart`, which pieces 4 and 5 add to at the same time.
abstract final class ChatSuggestAmounts {
  /// Between your message's time and its chips, in points: the gap the
  /// message's own column keeps (`gap: calc(var(--space-1) * 0.5)`).
  static const double rowGap = AppSpacing.space1 / 2;

  /// A chip's icon, in points (`<svg width="16">` beside its words).
  static const double chipIcon = 16;

  /// Not now's ×, in points (`<svg width="14">`).
  static const double notNowIcon = 14;
}
