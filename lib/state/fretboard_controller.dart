import 'package:flutter/foundation.dart';

import '../music/music.dart';

/// Whether the fretboard is showing a scale or a chord.
enum SelectionMode {
  scale('Scale'),
  chord('Chord');

  const SelectionMode(this.label);

  final String label;
}

/// Everything the user can change: what is highlighted, how it is labelled,
/// and how the neck is drawn.
class FretboardController extends ChangeNotifier {
  Note _root = const Note(Letter.a);
  SelectionMode _mode = SelectionMode.scale;
  ScaleType _scale = minorPentatonicScale;
  ChordType _chord = minorTriad;
  Tuning _tuning = standardTuning;
  NoteLabel _labelStyle = NoteLabel.noteName;
  bool _leftHanded = false;
  int _fretCount = 22;
  FretboardNote? _focusedNote;

  NoteSet? _cachedNoteSet;
  Fretboard? _cachedFretboard;

  Note get root => _root;
  set root(Note value) {
    if (value == _root) return;
    _root = value;
    _invalidateSelection();
  }

  SelectionMode get mode => _mode;
  set mode(SelectionMode value) {
    if (value == _mode) return;
    _mode = value;
    _invalidateSelection();
  }

  ScaleType get scale => _scale;
  set scale(ScaleType value) {
    if (identical(value, _scale) && _mode == SelectionMode.scale) return;
    _scale = value;
    _mode = SelectionMode.scale;
    _invalidateSelection();
  }

  ChordType get chord => _chord;
  set chord(ChordType value) {
    if (identical(value, _chord) && _mode == SelectionMode.chord) return;
    _chord = value;
    _mode = SelectionMode.chord;
    _invalidateSelection();
  }

  Tuning get tuning => _tuning;
  set tuning(Tuning value) {
    if (identical(value, _tuning)) return;
    _tuning = value;
    _cachedFretboard = null;
    _focusedNote = null;
    notifyListeners();
  }

  NoteLabel get labelStyle => _labelStyle;
  set labelStyle(NoteLabel value) {
    if (value == _labelStyle) return;
    _labelStyle = value;
    notifyListeners();
  }

  bool get leftHanded => _leftHanded;
  set leftHanded(bool value) {
    if (value == _leftHanded) return;
    _leftHanded = value;
    notifyListeners();
  }

  int get fretCount => _fretCount;
  set fretCount(int value) {
    if (value == _fretCount) return;
    _fretCount = value;
    _cachedFretboard = null;
    _focusedNote = null;
    notifyListeners();
  }

  /// The position the user last tapped, shown in the readout.
  FretboardNote? get focusedNote => _focusedNote;
  set focusedNote(FretboardNote? value) {
    if (value?.stringIndex == _focusedNote?.stringIndex &&
        value?.fret == _focusedNote?.fret) {
      // Tapping the same position again clears it.
      _focusedNote = null;
    } else {
      _focusedNote = value;
    }
    notifyListeners();
  }

  /// The notes currently highlighted, rebuilt only when the selection changes.
  NoteSet get noteSet => _cachedNoteSet ??= switch (_mode) {
        SelectionMode.scale => NoteSet.scale(_root, _scale),
        SelectionMode.chord => NoteSet.chord(_root, _chord),
      };

  Fretboard get fretboard =>
      _cachedFretboard ??= Fretboard(tuning: _tuning, fretCount: _fretCount);

  /// Name of what is selected, such as `A Minor Pentatonic` or `Am7`.
  String get selectionName => noteSet.name;

  /// Longer name of the chord quality or scale, for the picker button.
  String get selectionTypeName => switch (_mode) {
        SelectionMode.scale => _scale.name,
        SelectionMode.chord => _chord.name,
      };

  void _invalidateSelection() {
    _cachedNoteSet = null;
    _focusedNote = null;
    notifyListeners();
  }
}
