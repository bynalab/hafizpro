/// Finds the verses on screen in the Mushaf layout, where they are parts of a
/// long text instead of rows in a list.
class MushafVersesOnScreen {
  final _blocks = <Iterable<int> Function()>{};

  /// Adds a block of text, which gives the indexes of its verses on screen.
  void add(Iterable<int> Function() block) => _blocks.add(block);

  void remove(Iterable<int> Function() block) => _blocks.remove(block);

  Set<int> get() => {for (final block in _blocks) ...block()};
}
