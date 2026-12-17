class WatchlistEntry {
  final int? id;
  final String title;
  final int? year;
  final bool watched;
  final String notes;

  const WatchlistEntry({
    this.id,
    required this.title,
    this.year,
    this.watched = false,
    this.notes = '',
  });

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'search_title': title.toLowerCase(),
    'year': year,
    'watched': watched ? 1 : 0,
    'notes': notes,
  };

  factory WatchlistEntry.fromMap(Map<String, Object?> row) => WatchlistEntry(
    id: row['id'] as int,
    title: row['title'] as String,
    year: row['year'] as int?,
    watched: row['watched'] == 1,
    notes: row['notes'] as String,
  );
}
