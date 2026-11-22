import 'package:flutter/foundation.dart';

/// Typ medium powiązanego z pytaniem egzaminacyjnym.
enum MediaType {
  video,
  image,
  none,
}

/// Element pytania egzaminacyjnego, którego dotyczy nagranie wideo PJM.
enum PjmClipTarget {
  question,
  answerA,
  answerB,
  answerC,
}

/// Pojedynczy klip wideo tłumaczenia na Polski Język Migowy (PJM).
@immutable
class PjmClipSpec {
  final PjmClipTarget target;
  final String labelKey;
  final String fileName;

  const PjmClipSpec({
    required this.target,
    required this.labelKey,
    required this.fileName,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PjmClipSpec &&
          other.target == target &&
          other.labelKey == labelKey &&
          other.fileName == fileName;

  @override
  int get hashCode => Object.hash(target, labelKey, fileName);
}

/// Niezmienny model pytania egzaminacyjnego wczytywanego z plików CSV.
@immutable
class QuestionModel {
  /// Liczba porządkowa z kolumny 0.
  final int lp;

  /// Unikalny numer (ID) pytania z kolumny 1.
  final int id;

  /// Treść pytania dla obsługiwanych języków (`'pl'`, `'en'`, `'de'`, `'uk'`).
  final Map<String, String> questionText;

  /// Odpowiedzi A, B, C dla poszczególnych języków (puste listy dla pytań Tak/Nie).
  final Map<String, List<String>> answers;

  /// Poprawna odpowiedź (`'Tak'`, `'Nie'`, `'A'`, `'B'`, `'C'`) z kolumny 6.
  final String correctAnswer;

  /// Nazwa pliku multimedialnego z kolumny 7 (oczyszczona z rozszerzenia `.wmv`).
  final String mediaFileName;

  /// Typ medium określony na podstawie rozszerzenia pliku w kolumnie 7.
  final MediaType mediaType;

  /// Lista kategorii prawa jazdy z kolumny 8 (np. `['A', 'B', ...]`).
  final List<String> licenseCategories;

  /// Opcjonalna nazwa pliku wideo z tłumaczeniem migowym (PJM) treści pytania z kolumny 9.
  final String? pjmQuestionVideo;

  /// Opcjonalna nazwa pliku wideo z tłumaczeniem migowym (PJM) odpowiedzi A z kolumny 10.
  final String? pjmAnswerAVideo;

  /// Opcjonalna nazwa pliku wideo z tłumaczeniem migowym (PJM) odpowiedzi B z kolumny 11.
  final String? pjmAnswerBVideo;

  /// Opcjonalna nazwa pliku wideo z tłumaczeniem migowym (PJM) odpowiedzi C z kolumny 12.
  final String? pjmAnswerCVideo;

  /// Wartość punktowa pytania (1, 2 lub 3 pkt; domyślnie 2 w przypadku braku).
  final int points;

  /// Nazwa kategorii tematycznej z kolumny 26.
  final String thematicCategory;

  /// Polskie wyjaśnienie / podpowiedź z kolumny 27.
  final String explanationPl;

  const QuestionModel({
    required this.lp,
    required this.id,
    required this.questionText,
    required this.answers,
    required this.correctAnswer,
    required this.mediaFileName,
    required this.mediaType,
    required this.licenseCategories,
    this.pjmQuestionVideo,
    this.pjmAnswerAVideo,
    this.pjmAnswerBVideo,
    this.pjmAnswerCVideo,
    this.points = 2,
    required this.thematicCategory,
    required this.explanationPl,
  });

  /// Tworzy niezmienny model [QuestionModel] z pojedynczego wiersza CSV.
  factory QuestionModel.fromCsvRow(List<dynamic> row) {
    String cell(int index) {
      if (index >= row.length || row[index] == null) return '';
      return row[index].toString().trim();
    }

    String? optionalCell(int index) {
      final value = cell(index);
      return value.isEmpty ? null : value;
    }

    final int lp = int.tryParse(cell(0)) ?? 0;
    final int id = int.tryParse(cell(1)) ?? 0;
    final String correctAnswer = cell(6);
    final bool isYesNoQuestion =
        correctAnswer == 'Tak' || correctAnswer == 'Nie';

    final String rawMedia = cell(7);
    final ({MediaType type, String fileName}) parsedMedia =
        _parseMedia(rawMedia);

    final List<String> licenseCategories = List<String>.unmodifiable(
      cell(8)
          .split(',')
          .map((category) => category.trim())
          .where((category) => category.isNotEmpty),
    );

    final String? pjmQuestionVideo = optionalCell(9);
    final String? pjmAnswerAVideo = optionalCell(10);
    final String? pjmAnswerBVideo = optionalCell(11);
    final String? pjmAnswerCVideo = optionalCell(12);

    final Map<String, String> questionText = Map<String, String>.unmodifiable({
      'pl': cell(2),
      'en': cell(13),
      'de': cell(17),
      'uk': cell(21),
    });

    List<String> parseAnswersForColumns(int startCol) {
      if (isYesNoQuestion) return const <String>[];
      final options = <String>[
        cell(startCol),
        cell(startCol + 1),
        cell(startCol + 2),
      ];
      if (options.every((option) => option.isEmpty)) {
        return const <String>[];
      }
      return List<String>.unmodifiable(options);
    }

    final Map<String, List<String>> answers =
        Map<String, List<String>>.unmodifiable({
      'pl': parseAnswersForColumns(3),
      'en': parseAnswersForColumns(14),
      'de': parseAnswersForColumns(18),
      'uk': parseAnswersForColumns(22),
    });

    final int? parsedPoints = int.tryParse(cell(25));
    final int points =
        (parsedPoints != null && parsedPoints >= 1 && parsedPoints <= 3)
            ? parsedPoints
            : 2;

    return QuestionModel(
      lp: lp,
      id: id,
      questionText: questionText,
      answers: answers,
      correctAnswer: correctAnswer,
      mediaFileName: parsedMedia.fileName,
      mediaType: parsedMedia.type,
      licenseCategories: licenseCategories,
      pjmQuestionVideo: pjmQuestionVideo,
      pjmAnswerAVideo: pjmAnswerAVideo,
      pjmAnswerBVideo: pjmAnswerBVideo,
      pjmAnswerCVideo: pjmAnswerCVideo,
      points: points,
      thematicCategory: cell(26),
      explanationPl: cell(27),
    );
  }

  static ({MediaType type, String fileName}) _parseMedia(String rawMedia) {
    if (rawMedia.isEmpty) {
      return (type: MediaType.none, fileName: '');
    }

    final lower = rawMedia.toLowerCase();
    if (lower.endsWith('.wmv')) {
      return (
        type: MediaType.video,
        fileName: rawMedia.substring(0, rawMedia.length - 4),
      );
    }
    if (lower.endsWith('.mp4') || lower.endsWith('.mov')) {
      return (
        type: MediaType.video,
        fileName: rawMedia.substring(0, rawMedia.length - 4),
      );
    }
    return (type: MediaType.image, fileName: rawMedia);
  }

  /// Normalizuje kod języka (obsługuje również aliasy takie jak `'eng'`, `'ger'`, `'ukr'`, `'ua'`).
  static String normalizeLangCode(String langCode) {
    final normalized = langCode.trim().toLowerCase();
    return switch (normalized) {
      'eng' => 'en',
      'ger' => 'de',
      'ukr' || 'ua' => 'uk',
      _ => normalized,
    };
  }

  /// Zwraca `true`, jeśli pytanie jest pytaniem zamkniętym typu Tak/Nie.
  bool get isYesNo => correctAnswer == 'Tak' || correctAnswer == 'Nie';

  /// Lista dostępnych klipów wideo PJM dla tego pytania (kolumny 9–12 pliku CSV).
  List<PjmClipSpec> get availablePjmClips {
    final clips = <PjmClipSpec>[];
    void addIfPresent(PjmClipTarget target, String labelKey, String? raw) {
      final trimmed = raw?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        clips.add(
          PjmClipSpec(target: target, labelKey: labelKey, fileName: trimmed),
        );
      }
    }

    addIfPresent(PjmClipTarget.question, 'Pytanie', pjmQuestionVideo);
    addIfPresent(PjmClipTarget.answerA, 'A', pjmAnswerAVideo);
    addIfPresent(PjmClipTarget.answerB, 'B', pjmAnswerBVideo);
    addIfPresent(PjmClipTarget.answerC, 'C', pjmAnswerCVideo);
    return List<PjmClipSpec>.unmodifiable(clips);
  }

  /// Czy pytanie posiada co najmniej jedno przypisane nagranie wideo PJM w CSV.
  bool get hasPjmVideo => availablePjmClips.isNotEmpty;

  /// Nazwa medium tłumaczenia migowego (PJM) treści pytania z kolumny 9 CSV.
  String? get pjmQuestionMedia => pjmQuestionVideo;

  /// Nazwa medium tłumaczenia migowego (PJM) odpowiedzi A z kolumny 10 CSV.
  String? get pjmAnswerAMedia => pjmAnswerAVideo;

  /// Nazwa medium tłumaczenia migowego (PJM) odpowiedzi B z kolumny 11 CSV.
  String? get pjmAnswerBMedia => pjmAnswerBVideo;

  /// Nazwa medium tłumaczenia migowego (PJM) odpowiedzi C z kolumny 12 CSV.
  String? get pjmAnswerCMedia => pjmAnswerCVideo;

  /// Czy pytanie posiada tłumaczenie na Polski Język Migowy (kolumna 9 CSV).
  bool get hasPjmTranslation =>
      pjmQuestionMedia != null && pjmQuestionMedia!.isNotEmpty;

  /// Zwraca treść pytania dla [langCode] z bezpiecznym fallbackiem do `'pl'`.
  String getQuestion(String langCode) {
    final code = normalizeLangCode(langCode);
    final localized = questionText[code];
    if (localized != null && localized.trim().isNotEmpty) {
      return localized;
    }
    return questionText['pl'] ?? '';
  }

  /// Zwraca listę odpowiedzi A, B, C dla [langCode] z bezpiecznym fallbackiem do `'pl'`.
  /// Dla pytań Tak/Nie zawsze zwraca pustą listę.
  List<String> getAnswers(String langCode) {
    if (isYesNo) return const <String>[];

    final code = normalizeLangCode(langCode);
    final localized = answers[code];
    final polish = answers['pl'] ?? const <String>[];

    if (localized == null ||
        localized.isEmpty ||
        localized.every((item) => item.trim().isEmpty)) {
      return polish;
    }

    if (polish.length == localized.length &&
        localized.any((item) => item.trim().isEmpty)) {
      return List<String>.unmodifiable([
        for (int i = 0; i < localized.length; i++)
          localized[i].trim().isNotEmpty ? localized[i] : polish[i],
      ]);
    }

    return localized;
  }

  /// Tworzy kopię modelu z opcjonalnie nadpisanymi polami.
  QuestionModel copyWith({
    int? lp,
    int? id,
    Map<String, String>? questionText,
    Map<String, List<String>>? answers,
    String? correctAnswer,
    String? mediaFileName,
    MediaType? mediaType,
    List<String>? licenseCategories,
    String? pjmQuestionVideo,
    bool clearPjmQuestionVideo = false,
    String? pjmAnswerAVideo,
    String? pjmAnswerBVideo,
    String? pjmAnswerCVideo,
    bool clearPjmAnswerVideos = false,
    int? points,
    String? thematicCategory,
    String? explanationPl,
  }) {
    return QuestionModel(
      lp: lp ?? this.lp,
      id: id ?? this.id,
      questionText: questionText ?? this.questionText,
      answers: answers ?? this.answers,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      mediaFileName: mediaFileName ?? this.mediaFileName,
      mediaType: mediaType ?? this.mediaType,
      licenseCategories: licenseCategories ?? this.licenseCategories,
      pjmQuestionVideo: clearPjmQuestionVideo
          ? null
          : (pjmQuestionVideo ?? this.pjmQuestionVideo),
      pjmAnswerAVideo: clearPjmAnswerVideos
          ? null
          : (pjmAnswerAVideo ?? this.pjmAnswerAVideo),
      pjmAnswerBVideo: clearPjmAnswerVideos
          ? null
          : (pjmAnswerBVideo ?? this.pjmAnswerBVideo),
      pjmAnswerCVideo: clearPjmAnswerVideos
          ? null
          : (pjmAnswerCVideo ?? this.pjmAnswerCVideo),
      points: points ?? this.points,
      thematicCategory: thematicCategory ?? this.thematicCategory,
      explanationPl: explanationPl ?? this.explanationPl,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuestionModel &&
        other.lp == lp &&
        other.id == id &&
        mapEquals(other.questionText, questionText) &&
        _answersMapEquals(other.answers, answers) &&
        other.correctAnswer == correctAnswer &&
        other.mediaFileName == mediaFileName &&
        other.mediaType == mediaType &&
        listEquals(other.licenseCategories, licenseCategories) &&
        other.pjmQuestionVideo == pjmQuestionVideo &&
        other.pjmAnswerAVideo == pjmAnswerAVideo &&
        other.pjmAnswerBVideo == pjmAnswerBVideo &&
        other.pjmAnswerCVideo == pjmAnswerCVideo &&
        other.points == points &&
        other.thematicCategory == thematicCategory &&
        other.explanationPl == explanationPl;
  }

  @override
  int get hashCode => Object.hash(
        lp,
        id,
        Object.hashAllUnordered(
          questionText.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        _answersMapHash(answers),
        correctAnswer,
        mediaFileName,
        mediaType,
        Object.hashAll(licenseCategories),
        pjmQuestionVideo,
        pjmAnswerAVideo,
        pjmAnswerBVideo,
        pjmAnswerCVideo,
        points,
        thematicCategory,
        explanationPl,
      );

  @override
  String toString() =>
      'QuestionModel(id: $id, lp: $lp, mediaType: $mediaType, points: $points, thematicCategory: $thematicCategory)';
}

bool _answersMapEquals(
  Map<String, List<String>> a,
  Map<String, List<String>> b,
) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    final otherList = b[key];
    if (otherList == null || !listEquals(a[key], otherList)) {
      return false;
    }
  }
  return true;
}

int _answersMapHash(Map<String, List<String>> map) {
  return Object.hashAllUnordered(
    map.entries.map((e) => Object.hash(e.key, Object.hashAll(e.value))),
  );
}

