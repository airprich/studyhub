import 'package:flutter/widgets.dart';
import '../i18n/app_translations.dart';

class AssessmentMeta {
  final String id;
  final String shortLabel;
  final String fullLabel;
  final String description;
  final Color color;

  const AssessmentMeta({
    required this.id,
    required this.shortLabel,
    required this.fullLabel,
    required this.description,
    required this.color,
  });
}

const List<AssessmentMeta> assessmentList = [
  AssessmentMeta(
    id: 'sor',
    shortLabel: 'СОР',
    fullLabel: 'СОР',
    description: 'Суммативное оценивание за раздел',
    color: Color(0xFFD97706),
  ),
  AssessmentMeta(
    id: 'soch',
    shortLabel: 'СОЧ',
    fullLabel: 'СОЧ',
    description: 'Суммативное оценивание за четверть',
    color: Color(0xFFDC2626),
  ),
  AssessmentMeta(
    id: 'formative',
    shortLabel: 'Формативка',
    fullLabel: 'Формативка',
    description: 'Формативное оценивание на уроке',
    color: Color(0xFF059669),
  ),
  AssessmentMeta(
    id: 'control',
    shortLabel: 'Контрольная',
    fullLabel: 'Контрольная работа',
    description: 'Отдельная контрольная работа (не СОР и не СОЧ)',
    color: Color(0xFF7C3AED),
  ),
  AssessmentMeta(
    id: 'baseline',
    shortLabel: 'Нулевой срез',
    fullLabel: 'Нулевой срез знаний',
    description: 'Входная проверка базовых знаний',
    color: Color(0xFF0284C7),
  ),
];

AssessmentMeta getAssessmentMeta(String id, String lang) {
  final base = assessmentList.firstWhere(
    (a) => a.id == id,
    orElse: () => assessmentList.first,
  );
  final keys = switch (id) {
    'sor' => ('assessmentSorShort', 'assessmentSorFull', 'assessmentSorDesc'),
    'soch' => ('assessmentSochShort', 'assessmentSochFull', 'assessmentSochDesc'),
    'formative' => ('assessmentFormativeShort', 'assessmentFormativeFull', 'assessmentFormativeDesc'),
    'control' => ('assessmentControlShort', 'assessmentControlFull', 'assessmentControlDesc'),
    'baseline' => ('assessmentBaselineShort', 'assessmentBaselineFull', 'assessmentBaselineDesc'),
    _ => ('assessmentSorShort', 'assessmentSorFull', 'assessmentSorDesc'),
  };
  return AssessmentMeta(
    id: base.id,
    shortLabel: tr(lang, keys.$1),
    fullLabel: tr(lang, keys.$2),
    description: tr(lang, keys.$3),
    color: base.color,
  );
}

class TutorCategoryMeta {
  final String id;
  final String label;
  final String personLabel;
  final Color color;

  const TutorCategoryMeta({
    required this.id,
    required this.label,
    required this.personLabel,
    required this.color,
  });
}

const List<TutorCategoryMeta> tutorCategories = [
  TutorCategoryMeta(id: 'tutor', label: 'Репетитор', personLabel: 'Преподаватель', color: Color(0xFF0284C7)),
  TutorCategoryMeta(id: 'student', label: 'Ученик', personLabel: 'Имя ученика', color: Color(0xFF9333EA)),
  TutorCategoryMeta(id: 'club', label: 'Секция', personLabel: 'Тренер / руководитель', color: Color(0xFF059669)),
  TutorCategoryMeta(id: 'hobby', label: 'Хобби', personLabel: 'Наставник (необяз.)', color: Color(0xFFD97706)),
];

TutorCategoryMeta getTutorCategoryMeta(String id, String lang) {
  final base = tutorCategories.firstWhere(
    (c) => c.id == id,
    orElse: () => tutorCategories.first,
  );
  final keys = switch (id) {
    'student' => ('tutorCatStudent', 'tutorCatStudentPerson'),
    'club' => ('tutorCatClub', 'tutorCatClubPerson'),
    'hobby' => ('tutorCatHobby', 'tutorCatHobbyPerson'),
    _ => ('tutorCatTutor', 'tutorCatTutorPerson'),
  };
  return TutorCategoryMeta(
    id: base.id,
    label: tr(lang, keys.$1),
    personLabel: tr(lang, keys.$2),
    color: base.color,
  );
}

String getWeekdayName(String day, String lang, {bool full = false}) {
  final key = switch (day) {
    'mon' => full ? 'monFull' : 'monShort',
    'tue' => full ? 'tueFull' : 'tueShort',
    'wed' => full ? 'wedFull' : 'wedShort',
    'thu' => full ? 'thuFull' : 'thuShort',
    'fri' => full ? 'friFull' : 'friShort',
    'sat' => full ? 'satFull' : 'satShort',
    _ => full ? 'monFull' : 'monShort',
  };
  return tr(lang, key);
}
