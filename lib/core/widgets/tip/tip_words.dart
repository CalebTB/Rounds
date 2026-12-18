import 'package:flutter/widgets.dart';

/// The words a tip's buttons read, from the strings file.
@immutable
class TipWords {
  const TipWords({required this.skip, required this.next, required this.done});

  final String skip;
  final String next;
  final String done;
}
