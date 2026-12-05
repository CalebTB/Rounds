import 'dart:async';

import 'package:rounds/core/links/incoming_links.dart';

/// Links a test sends, as the phone would: [first] started the app, and
/// [open] sends one while it runs.
class FakeIncomingLinks implements IncomingLinks {
  FakeIncomingLinks({this.first});

  final Uri? first;
  final _later = StreamController<Uri>.broadcast();

  void open(Uri link) => _later.add(link);

  @override
  Future<Uri?> initial() async => first;

  @override
  Stream<Uri> get later => _later.stream;
}
