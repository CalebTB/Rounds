// Sprint 12 · Bring list: Friendsgiving's list as a guest, as its host,
// once you've claimed something, and before anything is on it.
import '../features/event/event_test_kit.dart' show morgan, sam;
import 'board_shot.dart';
import 'event_board.dart';

final sprint12BringShots = [
  BoardShot(
    board: 'MvpBring',
    dark: 'DarkBring',
    open: (tester) => FriendsgivingBoard().openBring(tester),
  ),
  BoardShot(
    board: 'MvpBringEmpty',
    dark: 'DarkBringEmpty',
    open: (tester) => FriendsgivingBoard(emptyBring: true).openBring(tester),
  ),
  BoardShot(
    board: 'MvpBringHost',
    dark: 'DarkBringHost',
    open: (tester) =>
        FriendsgivingBoard(me: morgan, host: morgan).openBring(tester),
  ),
  BoardShot(
    board: 'MvpBringMine',
    dark: 'DarkBringMine',
    open: (tester) => FriendsgivingBoard(cranberryBy: sam).openBring(tester),
  ),
];
