/// The backend's English levels, easiest first, under the one name the app
/// shows for each — the course name — so a level never appears as both
/// "Fluency" and "Advanced".
enum CourseLevel {
  foundation('intermediate', 'Foundation', 'Start here · A2–B1'),
  growth('upper-intermediate', 'Growth', 'Next step · B2'),
  fluency('advanced', 'Fluency', 'Most challenging · C1');

  /// The `english_level` code the backend sends.
  final String code;

  /// What the learner sees.
  final String label;

  /// One line saying who the level is for.
  final String hint;

  const CourseLevel(this.code, this.label, this.hint);

  /// Null for a missing or unknown code. Tolerates `upper_intermediate` and
  /// stray capitals, since not every endpoint spells it the same way.
  static CourseLevel? parse(String? code) {
    if (code == null) return null;
    final normalized = code.trim().toLowerCase().replaceAll('_', '-');
    for (final level in values) {
      if (level.code == normalized) return level;
    }
    return null;
  }

  /// Orders by level, easiest first; anything without a known level goes last
  /// and keeps its original order.
  static List<T> sortByLevel<T>(List<T> items, String? Function(T) codeOf) {
    int rank(T item) => parse(codeOf(item))?.index ?? values.length;
    final indexed = items.indexed.toList()
      ..sort((a, b) {
        final byLevel = rank(a.$2).compareTo(rank(b.$2));
        return byLevel != 0 ? byLevel : a.$1.compareTo(b.$1);
      });
    return [for (final (_, item) in indexed) item];
  }
}
