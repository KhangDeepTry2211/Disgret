// 4.4 Cột mốc đời thật (spec 033, data-model.md): a goal outside the app with a date, confirmed by
// the student, with or without a photo. Kept on the phone.
import 'term.dart';

enum MilestoneCategory { study, health, work, personal }

class Milestone {
  const Milestone({
    required this.id,
    required this.title,
    required this.due,
    required this.createdAt,
    this.category = MilestoneCategory.personal,
    this.wantsPhoto = false,
    this.achievedAt,
    this.provedByPhoto = false,
    this.friendConfirmedAt,
  });

  factory Milestone.fromMap(Map<String, dynamic> map) {
    final created = readDate(map['createdAt'])!;
    return Milestone(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      due: readDate(map['due']) ?? created,
      createdAt: created,
      category: MilestoneCategory.values.asNameMap()[map['category']] ?? MilestoneCategory.personal,
      wantsPhoto: map['wantsPhoto'] == true,
      achievedAt: readDate(map['achievedAt']),
      provedByPhoto: map['provedByPhoto'] == true,
      friendConfirmedAt: readDate(map['friendConfirmedAt']),
    );
  }

  final String id;
  final String title;
  final DateTime due;
  final DateTime createdAt;
  final MilestoneCategory category;

  /// Chosen when creating: the student means to attach a photo.
  final bool wantsPhoto;
  final DateTime? achievedAt;

  /// A photo was attached when it was achieved; stays true if the photo is deleted (ADR-0018).
  final bool provedByPhoto;

  /// The day a friend's confirmation was first read (spec 034, ADR-0018 amendment 1).
  final DateTime? friendConfirmedAt;

  bool get isAchieved => achievedAt != null;

  /// The only change allowed to an achieved milestone: it happens once and is never removed.
  Milestone confirmedByFriend(DateTime day) => !isAchieved || friendConfirmedAt != null
      ? this
      : Milestone(
          id: id,
          title: title,
          due: due,
          createdAt: createdAt,
          category: category,
          wantsPhoto: wantsPhoto,
          achievedAt: achievedAt,
          provedByPhoto: provedByPhoto,
          friendConfirmedAt: day,
        );

  Milestone achieved(DateTime day, {required bool withPhoto}) => Milestone(
    id: id,
    title: title,
    due: due,
    createdAt: createdAt,
    category: category,
    wantsPhoto: wantsPhoto,
    achievedAt: day,
    provedByPhoto: withPhoto,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'due': writeDate(due),
    'createdAt': writeDate(createdAt),
    'category': category.name,
    'wantsPhoto': wantsPhoto,
    'achievedAt': writeDate(achievedAt),
    'provedByPhoto': provedByPhoto,
    'friendConfirmedAt': writeDate(friendConfirmedAt),
  };
}
