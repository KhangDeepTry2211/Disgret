// 6.2 Học kỳ trong Hive (spec 033). Not synced: grades stay on this phone (ADR-0018).
import 'package:hive/hive.dart';

import '../hive_boxes.dart';
import '../models/term.dart';

class TermRepository {
  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.terms);

  /// Newest first.
  List<Term> getAll() =>
      [for (final value in _box.values) Term.fromMap(Map<String, dynamic>.from(value as Map))]
        ..sort((a, b) => b.start.compareTo(a.start));

  Future<void> save(Term term) => _box.put(term.id, term.toMap());

  Future<void> delete(String id) => _box.delete(id);
}
