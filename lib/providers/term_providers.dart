// 4.3, 4.4 Term goals and milestones (spec 033): the records, the actions the rules allow and the
// pearls they earn. Screens read these providers only.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../data/date_utils.dart';
import '../data/goal_rewards.dart';
import '../data/models/milestone.dart';
import '../data/models/session.dart';
import '../data/models/term.dart';
import '../data/repositories/milestone_repository.dart';
import '../data/repositories/term_repository.dart';
import '../services/term_rules.dart';
import 'app_providers.dart';

final termRepositoryProvider = Provider((ref) => TermRepository());
final milestoneRepositoryProvider = Provider((ref) => MilestoneRepository());

class TermsNotifier extends Notifier<List<Term>> {
  TermRepository get _repository => ref.read(termRepositoryProvider);

  @override
  List<Term> build() {
    try {
      return ref.watch(termRepositoryProvider).getAll();
    } on Object catch (error) {
      debugPrint('Mục tiêu học kỳ: terms unreadable ($error)');
      return const [];
    }
  }

  DateTime get _today => dateOnly(ref.read(clockProvider)());

  Future<void> _save(Term term) async {
    await _repository.save(term);
    state = _repository.getAll();
  }

  Term? _find(String subjectId) =>
      state.where((term) => term.subject(subjectId) != null).firstOrNull;

  /// Starts [draft] when the rules allow it; returns what stands in the way otherwise.
  Future<Set<TermProblem>> start(Term draft) async {
    final problems = TermRules.problems(draft, _today, state);
    if (problems.isEmpty) await _save(draft);
    return problems;
  }

  /// The midterm score, with the lowered target when the student chose one.
  Future<bool> enterMidterm(String subjectId, int score, {int? newTarget}) async {
    final term = _find(subjectId);
    final subject = term?.subject(subjectId);
    if (term == null || subject == null) return false;
    if (!TermRules.canEnterMidterm(term, subject, _today)) return false;
    final lowers = newTarget != null && newTarget < subject.target;
    await _save(
      term.replacing(
        subject.copyWith(
          midScore: score,
          midAt: _today,
          target: lowers ? newTarget : null,
          loweredAt: lowers ? _today : null,
        ),
      ),
    );
    return true;
  }

  /// Locks the final score.
  Future<bool> enterFinal(String subjectId, int score) async {
    final term = _find(subjectId);
    final subject = term?.subject(subjectId);
    if (term == null || subject == null) return false;
    if (!TermRules.canEnterFinal(term, subject, _today)) return false;
    await _save(term.replacing(subject.copyWith(finalScore: score, finalAt: _today)));
    return true;
  }

  Future<bool> markProjectDone(String subjectId) async {
    final term = _find(subjectId);
    final subject = term?.subject(subjectId);
    if (term == null || subject == null) return false;
    if (!TermRules.canMarkProject(term, subject, _today)) return false;
    await _save(term.replacing(subject.copyWith(projectDoneAt: _today)));
    return true;
  }

  /// Removes a subject that earned nothing yet; an emptied term goes with it.
  Future<bool> removeSubject(String subjectId) async {
    final term = _find(subjectId);
    final subject = term?.subject(subjectId);
    if (term == null || subject == null) return false;
    if (!GoalRewards.canRemove(term, subject, ref.read(allSessionsProvider), _today)) {
      return false;
    }
    final left = [
      for (final other in term.subjects)
        if (other.id != subjectId) other,
    ];
    if (left.isEmpty) {
      await _repository.delete(term.id);
      state = _repository.getAll();
    } else {
      await _save(term.withSubjects(left));
    }
    return true;
  }
}

final termsProvider = NotifierProvider<TermsNotifier, List<Term>>(TermsNotifier.new);

class MilestonesNotifier extends Notifier<List<Milestone>> {
  MilestoneRepository get _repository => ref.read(milestoneRepositoryProvider);

  @override
  List<Milestone> build() {
    try {
      return ref.watch(milestoneRepositoryProvider).getAll();
    } on Object catch (error) {
      debugPrint('Cột mốc: milestones unreadable ($error)');
      return const [];
    }
  }

  Future<void> add(Milestone milestone) async {
    await _repository.save(milestone);
    state = _repository.getAll();
  }

  /// Marks [id] achieved when three days have passed, with the photo when there is one.
  Future<bool> achieve(String id, {Uint8List? photo}) async {
    final today = dateOnly(ref.read(clockProvider)());
    final milestone = state.where((item) => item.id == id).firstOrNull;
    if (milestone == null || !GoalRewards.canAchieve(milestone, today)) return false;
    if (photo != null) await _repository.savePhoto(id, photo);
    await _repository.save(milestone.achieved(today, withPhoto: photo != null));
    state = _repository.getAll();
    return true;
  }

  /// Removes the photo only; the achievement and its pearls stay.
  Future<void> deletePhoto(String id) async {
    await _repository.deletePhoto(id);
    state = _repository.getAll();
  }

  /// Only a milestone not yet achieved can be removed.
  Future<bool> remove(String id) async {
    final milestone = state.where((item) => item.id == id).firstOrNull;
    if (milestone == null || milestone.isAchieved) return false;
    await _repository.delete(id);
    state = _repository.getAll();
    return true;
  }

  /// 6.4 Saves a friend's confirmation, once (ADR-0018 amendment 1). Returns the saved record, or
  /// null when nothing changed.
  Future<Milestone?> confirmByFriend(String id, DateTime day) async {
    final milestone = state.where((item) => item.id == id).firstOrNull;
    final confirmed = milestone?.confirmedByFriend(day);
    if (confirmed == null || identical(confirmed, milestone)) return null;
    await _repository.save(confirmed);
    state = _repository.getAll();
    return confirmed;
  }
}

final milestonesProvider = NotifierProvider<MilestonesNotifier, List<Milestone>>(
  MilestonesNotifier.new,
);

/// Every saved session, read again when habit logs change (saving a session records one).
final allSessionsProvider = Provider<List<Session>>((ref) {
  ref.watch(habitLogsProvider);
  try {
    return ref.read(sessionRepositoryProvider).getAll();
  } on Object catch (error) {
    debugPrint('Mục tiêu học kỳ: sessions unreadable ($error)');
    return const [];
  }
});

/// The second source of pearls (ADR-0018), computed from the records.
final goalPearlsProvider = Provider<int>(
  (ref) => GoalRewards.total(
    terms: ref.watch(termsProvider),
    milestones: ref.watch(milestonesProvider),
    sessions: ref.watch(allSessionsProvider),
    today: ref.watch(todayProvider),
  ),
);

enum PhotoFrom { library, camera }

/// Picks a photo and returns its bytes, scaled down; null when the student backs out. A provider
/// so that tests need no plugin.
final photoPickerProvider = Provider<Future<Uint8List?> Function(PhotoFrom from)>(
  (ref) => (from) async {
    final file = await ImagePicker().pickImage(
      source: from == PhotoFrom.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 80,
    );
    return file?.readAsBytes();
  },
);
