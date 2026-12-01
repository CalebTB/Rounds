import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/theme.dart';
import 'blocks_repository.dart';
import 'member_providers.dart';

/// The signed-in person ([blockerId]) and whose profile it is
/// ([personId]): the key `isBlockedProvider` reads a block by.
typedef MemberPair = ({String blockerId, String personId});

/// Where a block stands on this profile.
@immutable
class MemberBlockState {
  const MemberBlockState({this.sending = false, this.saved});

  /// True while a block or an unblock is on its way.
  final bool sending;

  /// What the last block or unblock sent from here saved: true blocked,
  /// false unblocked. Null until one lands, and again once the block is
  /// read afresh, so the read is what shows.
  final bool? saved;

  @override
  bool operator ==(Object other) =>
      other is MemberBlockState &&
      other.sending == sending &&
      other.saved == saved;

  @override
  int get hashCode => Object.hash(sending, saved);
}

/// How a block or an unblock ended.
enum BlockOutcome {
  /// It saved.
  saved,

  /// It didn't: no connection, the server refused, or it ran past
  /// `LoadingTiming.giveUpAfter`.
  failed,

  /// Nothing was sent: one was already on its way.
  skipped,
}

/// Blocking one person, by the signed-in person and theirs.
final memberBlockProvider = NotifierProvider.autoDispose
    .family<MemberBlockController, MemberBlockState, MemberPair>(
      MemberBlockController.new,
    );

/// Blocks and unblocks [pair]'s person for the signed-in person
/// (`BlocksRepository`). Nobody else is told.
///
/// What it saves shows at once, without waiting for the block to be read
/// again, and the read is then asked again behind it. A second block or
/// unblock while one is sending sends nothing.
class MemberBlockController extends Notifier<MemberBlockState> {
  MemberBlockController(this.pair);

  final MemberPair pair;

  @override
  MemberBlockState build() {
    // A fresh read of the block is the truth again.
    ref.listen(isBlockedProvider(pair), (_, next) {
      if (next.hasValue && !next.isLoading && state.saved != null) {
        state = MemberBlockState(sending: state.sending);
      }
    });
    return const MemberBlockState();
  }

  Future<BlockOutcome> block() => _save(blocked: true);

  Future<BlockOutcome> unblock() => _save(blocked: false);

  Future<BlockOutcome> _save({required bool blocked}) async {
    if (state.sending) return BlockOutcome.skipped;
    final blocks = ref.read(blocksRepositoryProvider);
    // The send and what follows it finish, even if the profile goes.
    final stay = ref.keepAlive();
    state = MemberBlockState(sending: true, saved: state.saved);
    try {
      final send = blocked
          ? blocks.block(blockerId: pair.blockerId, personId: pair.personId)
          : blocks.unblock(blockerId: pair.blockerId, personId: pair.personId);
      await send.timeout(LoadingTiming.giveUpAfter);
      state = MemberBlockState(saved: blocked);
      ref.invalidate(isBlockedProvider(pair));
      return BlockOutcome.saved;
    } on MemberActionFailure {
      state = MemberBlockState(saved: state.saved);
      return BlockOutcome.failed;
    } on TimeoutException {
      state = MemberBlockState(saved: state.saved);
      return BlockOutcome.failed;
    } finally {
      stay.close();
    }
  }
}
