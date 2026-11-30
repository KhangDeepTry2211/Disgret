// 6.2 Cột mốc và ảnh xác nhận trong Hive (spec 033). Photos are kept as bytes so that the web
// build works the same way; nothing leaves the phone.
import 'dart:typed_data';

import 'package:hive/hive.dart';

import '../hive_boxes.dart';
import '../models/milestone.dart';

class MilestoneRepository {
  Box<dynamic> get _box => Hive.box<dynamic>(HiveBoxes.milestones);
  Box<dynamic> get _photos => Hive.box<dynamic>(HiveBoxes.milestonePhotos);

  /// By due date, the nearest first.
  List<Milestone> getAll() =>
      [for (final value in _box.values) Milestone.fromMap(Map<String, dynamic>.from(value as Map))]
        ..sort((a, b) => a.due.compareTo(b.due));

  Future<void> save(Milestone milestone) => _box.put(milestone.id, milestone.toMap());

  Future<void> delete(String id) async {
    await _photos.delete(id);
    await _box.delete(id);
  }

  Uint8List? photo(String id) {
    final value = _photos.get(id);
    return value is List ? Uint8List.fromList(value.cast<int>()) : null;
  }

  Future<void> savePhoto(String id, Uint8List bytes) => _photos.put(id, bytes);

  Future<void> deletePhoto(String id) => _photos.delete(id);
}
