import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:twelve_stars/logic/thematic_models.dart';

/// Available Catholic Examination of Conscience frameworks.
enum ExaminationGuideId {
  tenCommandments(
    id: 'ten_commandments',
    title: 'The Ten Commandments',
    subtitle: 'Classic, thorough examination for adults & young adults',
    estimatedMinutes: 7,
    icon: Icons.menu_book_outlined,
  ),
  sevenDeadlySins(
    id: 'seven_deadly_sins',
    title: 'The Seven Deadly Sins',
    subtitle: 'Root vices paired with their contrary virtues',
    estimatedMinutes: 5,
    icon: Icons.balance_outlined,
  ),
  dailyExamen(
    id: 'daily_examen',
    title: 'Brief & Frequent Examen',
    subtitle: 'Focused preparation for regular or short-on-time confession',
    estimatedMinutes: 3,
    icon: Icons.wb_twilight_outlined,
  );

  final String id;
  final String title;
  final String subtitle;
  final int estimatedMinutes;
  final IconData icon;

  const ExaminationGuideId({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.estimatedMinutes,
    required this.icon,
  });

  static ExaminationGuideId fromId(String? raw) {
    for (final value in ExaminationGuideId.values) {
      if (value.id == raw) return value;
    }
    return ExaminationGuideId.tenCommandments;
  }
}

/// User's recorded response to an examination question.
enum ExaminationResponseStatus {
  unanswered('unanswered'),
  clear('clear'),
  confess('confess');

  final String code;

  const ExaminationResponseStatus(this.code);

  static ExaminationResponseStatus fromCode(String? raw) {
    for (final value in ExaminationResponseStatus.values) {
      if (value.code == raw) return value;
    }
    return ExaminationResponseStatus.unanswered;
  }
}

/// A single question inside an [ExaminationSection].
class ExaminationQuestion {
  final String id;

  /// Reflective question posed during the examination.
  final String prompt;

  /// Concise, first-person phrasing shown in the Guided Confession checklist
  /// so the penitent can state sins simply and clearly in the confessional.
  final String confessionPhrase;

  /// Optional reminder that grave matter may be involved when deliberate.
  final bool graveMatterHint;

  const ExaminationQuestion({
    required this.id,
    required this.prompt,
    required this.confessionPhrase,
    this.graveMatterHint = false,
  });
}

/// A thematic grouping of questions (e.g., a Commandment or Capital Vice).
class ExaminationSection {
  final String id;
  final ExaminationGuideId guideId;
  final int order;
  final String title;
  final String subtitle;
  final String? scriptureQuote;
  final BiblePassageLink? bibleLink;
  final List<ExaminationQuestion> questions;

  const ExaminationSection({
    required this.id,
    required this.guideId,
    required this.order,
    required this.title,
    required this.subtitle,
    this.scriptureQuote,
    this.bibleLink,
    required this.questions,
  });
}

/// A complete Examination of Conscience guide.
class ExaminationGuide {
  final ExaminationGuideId id;
  final String description;
  final List<ExaminationSection> sections;

  const ExaminationGuide({
    required this.id,
    required this.description,
    required this.sections,
  });

  String get title => id.title;
  String get subtitle => id.subtitle;
  int get estimatedMinutes => id.estimatedMinutes;
  IconData get icon => id.icon;

  int get totalQuestions =>
      sections.fold(0, (sum, section) => sum + section.questions.length);
}

/// Recorded response for a single [ExaminationQuestion].
class ExaminationResponse {
  final ExaminationResponseStatus status;
  final int count;
  final String note;
  final bool confessed;

  const ExaminationResponse({
    required this.status,
    this.count = 1,
    this.note = '',
    this.confessed = false,
  });

  bool get isMarkedToConfess => status == ExaminationResponseStatus.confess;

  ExaminationResponse copyWith({
    ExaminationResponseStatus? status,
    int? count,
    String? note,
    bool? confessed,
  }) {
    final nextCount = count ?? this.count;
    return ExaminationResponse(
      status: status ?? this.status,
      count: nextCount < 1 ? 1 : (nextCount > 99 ? 99 : nextCount),
      note: note ?? this.note,
      confessed: confessed ?? this.confessed,
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status.code,
    'count': count,
    if (note.isNotEmpty) 'note': note,
    if (confessed) 'confessed': true,
  };

  factory ExaminationResponse.fromJson(Map<String, dynamic> json) {
    final rawCount = (json['count'] as num?)?.toInt() ?? 1;
    final clampedCount = rawCount < 1 ? 1 : (rawCount > 99 ? 99 : rawCount);
    return ExaminationResponse(
      status: ExaminationResponseStatus.fromCode(json['status'] as String?),
      count: clampedCount,
      note: (json['note'] as String?) ?? '',
      confessed: json['confessed'] == true,
    );
  }
}

/// A free-form sin or reflection added manually by the penitent.
class CustomConfessionItem {
  final String id;
  final String text;
  final int count;
  final bool confessed;

  const CustomConfessionItem({
    required this.id,
    required this.text,
    this.count = 1,
    this.confessed = false,
  });

  CustomConfessionItem copyWith({String? text, int? count, bool? confessed}) {
    final nextCount = count ?? this.count;
    return CustomConfessionItem(
      id: id,
      text: text ?? this.text,
      count: nextCount < 1 ? 1 : (nextCount > 99 ? 99 : nextCount),
      confessed: confessed ?? this.confessed,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'count': count,
    if (confessed) 'confessed': true,
  };

  factory CustomConfessionItem.fromJson(Map<String, dynamic> json) {
    final rawCount = (json['count'] as num?)?.toInt() ?? 1;
    final clampedCount = rawCount < 1 ? 1 : (rawCount > 99 ? 99 : rawCount);
    return CustomConfessionItem(
      id: (json['id'] as String?) ?? '',
      text: ((json['text'] as String?) ?? '').trim(),
      count: clampedCount,
      confessed: json['confessed'] == true,
    );
  }
}

/// A resolved item ready to display on the Guided Confession checklist.
class ResolvedConfessionItem {
  final String id;
  final String sectionTitle;
  final String statement;
  final int count;
  final String note;
  final bool confessed;
  final bool isCustom;

  const ResolvedConfessionItem({
    required this.id,
    required this.sectionTitle,
    required this.statement,
    required this.count,
    required this.note,
    required this.confessed,
    required this.isCustom,
  });
}

/// Private, on-device draft of a user's Examination of Conscience session.
class ExaminationDraft {
  final ExaminationGuideId guideId;
  final String timeSinceConfession;
  final Map<String, ExaminationResponse> responses;
  final List<CustomConfessionItem> customItems;
  final String penanceNote;
  final DateTime? updatedAt;

  const ExaminationDraft({
    this.guideId = ExaminationGuideId.tenCommandments,
    this.timeSinceConfession = '',
    this.responses = const {},
    this.customItems = const [],
    this.penanceNote = '',
    this.updatedAt,
  });

  static const ExaminationDraft empty = ExaminationDraft();

  int get markedQuestionCount =>
      responses.values.where((r) => r.isMarkedToConfess).length;

  int get totalMarkedCount => markedQuestionCount + customItems.length;

  int get answeredTotalCount => responses.values
      .where((r) => r.status != ExaminationResponseStatus.unanswered)
      .length;

  bool get hasAnyActivity =>
      timeSinceConfession.trim().isNotEmpty ||
      answeredTotalCount > 0 ||
      customItems.isNotEmpty ||
      penanceNote.trim().isNotEmpty;

  int answeredCountForGuide(ExaminationGuide guide) {
    int count = 0;
    for (final section in guide.sections) {
      for (final q in section.questions) {
        final r = responses[q.id];
        if (r != null && r.status != ExaminationResponseStatus.unanswered) {
          count++;
        }
      }
    }
    return count;
  }

  int markedCountForGuide(ExaminationGuide guide) {
    int count = 0;
    for (final section in guide.sections) {
      for (final q in section.questions) {
        final r = responses[q.id];
        if (r != null && r.isMarkedToConfess) {
          count++;
        }
      }
    }
    return count;
  }

  ExaminationDraft copyWith({
    ExaminationGuideId? guideId,
    String? timeSinceConfession,
    Map<String, ExaminationResponse>? responses,
    List<CustomConfessionItem>? customItems,
    String? penanceNote,
    DateTime? updatedAt,
  }) {
    return ExaminationDraft(
      guideId: guideId ?? this.guideId,
      timeSinceConfession: timeSinceConfession ?? this.timeSinceConfession,
      responses: responses ?? this.responses,
      customItems: customItems ?? this.customItems,
      penanceNote: penanceNote ?? this.penanceNote,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  String encodeResponsesJson() {
    final map = <String, dynamic>{};
    for (final entry in responses.entries) {
      if (entry.value.status != ExaminationResponseStatus.unanswered) {
        map[entry.key] = entry.value.toJson();
      }
    }
    return jsonEncode(map);
  }

  String encodeCustomItemsJson() {
    return jsonEncode(customItems.map((e) => e.toJson()).toList());
  }

  static Map<String, ExaminationResponse> decodeResponsesJson(String raw) {
    if (raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      final result = <String, ExaminationResponse>{};
      for (final entry in decoded.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (key.isEmpty || value is! Map) continue;
        final parsed = ExaminationResponse.fromJson(
          Map<String, dynamic>.from(value),
        );
        if (parsed.status != ExaminationResponseStatus.unanswered) {
          result[key] = parsed;
        }
      }
      return Map.unmodifiable(result);
    } catch (_) {
      return const {};
    }
  }

  static List<CustomConfessionItem> decodeCustomItemsJson(String raw) {
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final items = <CustomConfessionItem>[];
      for (final rawItem in decoded) {
        if (rawItem is! Map) continue;
        final parsed = CustomConfessionItem.fromJson(
          Map<String, dynamic>.from(rawItem),
        );
        if (parsed.id.isNotEmpty && parsed.text.isNotEmpty) {
          items.add(parsed);
        }
      }
      return List.unmodifiable(items);
    } catch (_) {
      return const [];
    }
  }
}
