import 'package:material_ui/material_ui.dart';

import 'circle.dart';

/// What New circle and Edit circle hold while they are open: the name, who
/// is picked besides you, and whether a save or delete is on its way.
///
/// [circleId] is null for a new circle. Edit starts from the circle as it
/// is: its name, and everyone in it but you who is still in the group
/// ([stillIn]).
class CircleForm extends ChangeNotifier {
  CircleForm.empty() : circleId = null, _name = '', _picked = {};

  CircleForm.of(
    Circle circle, {
    required String? personId,
    required Set<String> stillIn,
  }) : circleId = circle.id,
       _name = circle.name,
       _picked = {
         for (final id in circle.memberIds)
           if (id != personId && stillIn.contains(id)) id,
       };

  final String? circleId;
  final Set<String> _picked;

  String _name;
  bool _working = false;

  bool get isNew => circleId == null;

  String get name => _name;

  /// Everyone picked besides you, as ids.
  Set<String> get picked => Set.unmodifiable(_picked);

  /// A save or delete is on its way: the form takes no changes.
  bool get working => _working;

  /// A name and someone else: the main button can be pressed.
  bool get complete => _name.trim().isNotEmpty && _picked.isNotEmpty;

  bool get ready => complete && !_working;

  bool isPicked(String personId) => _picked.contains(personId);

  set name(String value) {
    if (value == _name) return;
    _name = value;
    notifyListeners();
  }

  void toggle(String personId) {
    if (_working) return;
    if (!_picked.remove(personId)) _picked.add(personId);
    notifyListeners();
  }

  set working(bool value) {
    if (value == _working) return;
    _working = value;
    notifyListeners();
  }
}
