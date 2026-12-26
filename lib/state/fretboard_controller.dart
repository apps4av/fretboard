import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../music/music.dart';
import 'sketch.dart';

/// Labels for chord inversions, indexed from root position.
String inversionLabel(int inversion) => switch (inversion) {
  0 => 'Root',
  1 => '1st',
  2 => '2nd',
  3 => '3rd',
  _ => '$inversion',
};

/// Whether the fretboard is showing a scale, a chord, or every note.
enum SelectionMode {
  notes('Note'),
  chord('Chord'),
  scale('Scale');

  const SelectionMode(this.label);

  final String label;
}

/// Everything the user can change: what is highlighted, how it is labelled,
/// and how the neck is drawn.
class FretboardController extends ChangeNotifier {
  Note _root = const Note(Letter.a);
  SelectionMode _mode = SelectionMode.notes;
  ScaleType _scale = minorPentatonicScale;
  ChordType _chord = majorTriad;
  int _inversion = 0;
  CagedShape? _caged;
  Tuning _tuning = standardTuning;
  bool _leftHanded = false;
  int _fretCount = 15;
  FretboardNote? _focusedNote;
  final List<FretboardNote> _selectedNotes = <FretboardNote>[];
  bool _pencilEnabled = false;
  final List<SketchStroke> _strokes = <SketchStroke>[];
  int _sketchRevision = 0;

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
    if (_inversion > _chord.maxInversion) _inversion = _chord.maxInversion;
    _invalidateSelection();
  }

  /// Chord inversion, 0 for root position.
  int get inversion => _inversion;
  set inversion(int value) {
    final int next = value.clamp(0, _chord.maxInversion);
    if (next == _inversion && _mode == SelectionMode.chord) return;
    _inversion = next;
    _mode = SelectionMode.chord;
    _invalidateSelection();
  }

  /// Selected CAGED shape, or null to show the whole neck.
  CagedShape? get caged => _caged;

  /// Shape used for the `x` and `0` string markers.
  ///
  /// A chosen CAGED shape wins. In chord mode with every shape showing, the
  /// home shape for the root is used, so A major still marks the low E as `x`.
  CagedShape? get markerShape {
    if (_caged != null) return _caged;
    if (_mode != SelectionMode.chord) return null;
    return homeCagedShape(root: _root, tuning: _tuning, fretCount: _fretCount);
  }

  /// Voicing that decides which strings are muted or open in chord mode.
  ChordVoicing? get activeVoicing {
    if (_mode != SelectionMode.chord) return null;
    final CagedShape? shape = markerShape;
    if (shape == null) return null;
    return chordVoicingFor(
      root: _root,
      chord: _chord,
      shape: shape,
      tuning: _tuning,
      fretCount: _fretCount,
      inversion: _inversion,
    );
  }

  /// Marker drawn beside each string, or null when that string has none.
  ///
  /// A muted string always gets `x`, including a CAGED shape mute that the
  /// voicing would otherwise fret.
  List<String?> get stringMarkers {
    final ChordVoicing? voicing = activeVoicing;
    return <String?>[
      for (int string = 0; string < fretboard.stringCount; string++)
        if (mutesOpenString(string))
          'x'
        else if (voicing != null)
          voicing.markerFor(string)
        else
          _scaleStringMarker(string),
    ];
  }

  /// Whether [string] is muted and should show `x` instead of a note.
  bool mutesOpenString(int string) {
    if (_caged?.mutesString(string) ?? false) return true;
    final ChordVoicing? voicing = activeVoicing;
    if (voicing != null) return voicing.mutesString(string);
    return markerShape?.mutesString(string) ?? false;
  }

  /// Strings the current chord or CAGED shape does not play.
  ///
  /// Chord mode follows the fingering, so an inversion that uses a normally
  /// muted string is not marked. A CAGED shape in scale mode keeps that
  /// shape's own mutes.
  List<bool> get mutedStrings => <bool>[
    for (int string = 0; string < fretboard.stringCount; string++)
      stringIsMuted(string),
  ];

  bool stringIsMuted(int string) {
    if (_mode == SelectionMode.notes) return false;
    final ChordVoicing? voicing = activeVoicing;
    if (voicing != null) return voicing.mutesString(string);
    return _caged?.mutesString(string) ?? false;
  }

  String? _scaleStringMarker(int string) {
    if (markerShape?.mutesString(string) ?? false) return 'x';
    final FretboardNote open = fretboard.noteAt(string, 0, noteSet);
    if (!open.isInSet) return null;
    if (!fretInWindows(0, cagedWindows)) return null;
    return '0';
  }

  set caged(CagedShape? value) {
    if (value == _caged) return;
    _caged = value;
    _clearNoteSelection();
    notifyListeners();
  }

  /// Fret windows for the selected CAGED shape, or null when every fret is
  /// shown.
  List<FretWindow>? get cagedWindows =>
      _caged?.windowsFor(root: _root, tuning: _tuning, fretCount: _fretCount);

  bool fretInCaged(int fret) => fretInWindows(fret, cagedWindows);

  /// Frets where the selected CAGED shape is barred, empty for an open shape.
  List<int> get cagedBarreFrets =>
      _caged?.barreFretsFor(
        root: _root,
        tuning: _tuning,
        fretCount: _fretCount,
      ) ??
      const <int>[];

  Tuning get tuning => _tuning;
  set tuning(Tuning value) {
    if (identical(value, _tuning)) return;
    _tuning = value;
    _cachedFretboard = null;
    _clearNoteSelection();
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
    _clearNoteSelection();
    notifyListeners();
  }

  /// The position the user last tapped, shown in the readout.
  FretboardNote? get focusedNote => _focusedNote;

  /// Notes the user has clicked, in the order they were selected.
  List<FretboardNote> get selectedNotes =>
      List<FretboardNote>.unmodifiable(_selectedNotes);

  bool isNoteSelected(int stringIndex, int fret) {
    for (final FretboardNote note in _selectedNotes) {
      if (note.stringIndex == stringIndex && note.fret == fret) return true;
    }
    return false;
  }

  /// Selects [note], or unselects it when that position is already selected.
  void toggleSelectedNote(FretboardNote note) {
    final int index = _selectedNotes.indexWhere(
      (FretboardNote selected) =>
          selected.stringIndex == note.stringIndex &&
          selected.fret == note.fret,
    );
    if (index >= 0) {
      _selectedNotes.removeAt(index);
      if (_focusedNote?.stringIndex == note.stringIndex &&
          _focusedNote?.fret == note.fret) {
        _focusedNote = _selectedNotes.isEmpty ? null : _selectedNotes.last;
      }
    } else {
      _selectedNotes.add(note);
      _focusedNote = note;
    }
    notifyListeners();
  }

  void _clearNoteSelection() {
    _selectedNotes.clear();
    _focusedNote = null;
  }

  /// The notes currently highlighted, rebuilt only when the selection changes.
  NoteSet get noteSet => _cachedNoteSet ??= switch (_mode) {
    SelectionMode.scale => NoteSet.scale(_root, _scale),
    SelectionMode.chord => NoteSet.chord(_root, _chord, inversion: _inversion),
    SelectionMode.notes => NoteSet.notes(_root),
  };

  Fretboard get fretboard =>
      _cachedFretboard ??= Fretboard(tuning: _tuning, fretCount: _fretCount);

  /// Name of what is selected, such as `A Minor Pentatonic` or `Am7`.
  String get selectionName => noteSet.name;

  /// Longer name of the chord quality or scale, for the picker button.
  String get selectionTypeName => switch (_mode) {
    SelectionMode.scale => _scale.name,
    SelectionMode.chord => _chord.name,
    SelectionMode.notes => 'All notes',
  };

  /// Short label for the CAGED picker, such as `All shapes` or `E shape`.
  String get cagedName => _caged?.name ?? 'All shapes';

  /// Inversion labels offered for the current chord.
  List<String> get inversionLabels => <String>[
    for (int index = 0; index <= _chord.maxInversion; index++)
      inversionLabel(index),
  ];

  /// Whether drags on the neck draw instead of selecting a note.
  bool get pencilEnabled => _pencilEnabled;

  /// Marks currently drawn on the neck, including a stroke still in progress.
  List<SketchStroke> get strokes => _strokes;

  /// Bumped whenever the marks change, so the painter knows to redraw.
  int get sketchRevision => _sketchRevision;

  void togglePencil() {
    _pencilEnabled = !_pencilEnabled;
    notifyListeners();
  }

  /// Starts a new mark at [point], in neck space.
  void startStroke(Offset point) {
    _strokes.add(SketchStroke(points: <Offset>[point]));
    _bumpSketch();
  }

  /// Extends the mark in progress, skipping points that barely moved.
  void appendStroke(Offset point) {
    if (_strokes.isEmpty) {
      startStroke(point);
      return;
    }
    final List<Offset> points = _strokes.last.points;
    if (points.isNotEmpty && (points.last - point).distance < 0.004) return;
    points.add(point);
    _bumpSketch();
  }

  /// Finishes the mark in progress. A tap becomes a small dot.
  void endStroke() {
    if (_strokes.isEmpty) return;
    final SketchStroke stroke = _strokes.last;
    if (stroke.points.length == 1) {
      stroke.points.add(stroke.points.first);
    }
    _bumpSketch();
  }

  void clearStrokes() {
    if (_strokes.isEmpty) return;
    _strokes.clear();
    _bumpSketch();
  }

  void replaceStrokes(List<SketchStroke> strokes) {
    if (sameStrokes(_strokes, strokes)) return;
    _strokes
      ..clear()
      ..addAll(copyStrokes(strokes));
    _bumpSketch();
  }

  void _bumpSketch() {
    _sketchRevision += 1;
    notifyListeners();
  }

  /// Replaces every user-facing choice in one step, used when a peer sends
  /// the screen they are looking at.
  void applySharedState({
    required Note root,
    required SelectionMode mode,
    required ScaleType scale,
    required ChordType chord,
    required int inversion,
    required CagedShape? caged,
    required Tuning tuning,
    required bool leftHanded,
    required int fretCount,
    required int? focusedString,
    required int? focusedFret,
    List<(int, int)> selectedPositions = const <(int, int)>[],
    List<SketchStroke> strokes = const <SketchStroke>[],
  }) {
    _root = root;
    _mode = mode;
    _scale = scale;
    _chord = chord;
    _inversion = inversion.clamp(0, _chord.maxInversion);
    _caged = caged;
    _tuning = tuning;
    _leftHanded = leftHanded;
    _fretCount = fretCount;
    _cachedNoteSet = null;
    _cachedFretboard = null;
    _selectedNotes
      ..clear()
      ..addAll(<FretboardNote>[
        for (final (int stringIndex, int fret) in selectedPositions)
          fretboard.noteAt(stringIndex, fret, noteSet),
      ]);
    if (focusedString != null && focusedFret != null) {
      _focusedNote = fretboard.noteAt(focusedString, focusedFret, noteSet);
    } else {
      _focusedNote = _selectedNotes.isEmpty ? null : _selectedNotes.last;
    }
    _strokes
      ..clear()
      ..addAll(copyStrokes(strokes));
    _sketchRevision += 1;
    notifyListeners();
  }

  void _invalidateSelection() {
    _cachedNoteSet = null;
    _clearNoteSelection();
    notifyListeners();
  }
}
