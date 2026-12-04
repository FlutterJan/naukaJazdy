import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pojedyncza notatka ekspercka wykładowcy/instruktora OSK przypisana do
/// konkretnego pytania z oficjalnej bazy Ministerstwa.
@immutable
class OskLecturerNoteOverride {
  final String id;
  final String schoolId;
  final String schoolName;
  final int questionId;
  final String noteText;
  final String authorName;
  final String? cityWordHint;
  final bool isPreset;
  final DateTime updatedAt;

  const OskLecturerNoteOverride({
    required this.id,
    required this.schoolId,
    required this.schoolName,
    required this.questionId,
    required this.noteText,
    required this.authorName,
    this.cityWordHint,
    this.isPreset = false,
    required this.updatedAt,
  });

  OskLecturerNoteOverride copyWith({
    String? id,
    String? schoolId,
    String? schoolName,
    int? questionId,
    String? noteText,
    String? authorName,
    String? cityWordHint,
    bool clearCityWordHint = false,
    bool? isPreset,
    DateTime? updatedAt,
  }) {
    return OskLecturerNoteOverride(
      id: id ?? this.id,
      schoolId: schoolId ?? this.schoolId,
      schoolName: schoolName ?? this.schoolName,
      questionId: questionId ?? this.questionId,
      noteText: noteText ?? this.noteText,
      authorName: authorName ?? this.authorName,
      cityWordHint:
          clearCityWordHint ? null : (cityWordHint ?? this.cityWordHint),
      isPreset: isPreset ?? this.isPreset,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'schoolId': schoolId,
      'schoolName': schoolName,
      'questionId': questionId,
      'noteText': noteText,
      'authorName': authorName,
      if (cityWordHint != null && cityWordHint!.trim().isNotEmpty)
        'cityWordHint': cityWordHint!.trim(),
      'isPreset': isPreset,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory OskLecturerNoteOverride.fromJson(Map<String, dynamic> json) {
    final String rawSchoolId = (json['schoolId'] as String? ?? 'OSK').trim();
    final int qId = (json['questionId'] as num?)?.toInt() ?? 0;
    return OskLecturerNoteOverride(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : '${rawSchoolId.toUpperCase()}::$qId',
      schoolId: rawSchoolId.toUpperCase(),
      schoolName: (json['schoolName'] as String? ?? 'Twój OSK').trim(),
      questionId: qId,
      noteText: (json['noteText'] as String? ?? '').trim(),
      authorName: (json['authorName'] as String? ?? 'Wykładowca OSK').trim(),
      cityWordHint: (json['cityWordHint'] as String?)?.trim(),
      isPreset: json['isPreset'] as bool? ?? false,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OskLecturerNoteOverride &&
          other.id == id &&
          other.schoolId == schoolId &&
          other.schoolName == schoolName &&
          other.questionId == questionId &&
          other.noteText == noteText &&
          other.authorName == authorName &&
          other.cityWordHint == cityWordHint &&
          other.isPreset == isPreset;

  @override
  int get hashCode => Object.hash(
        id,
        schoolId,
        schoolName,
        questionId,
        noteText,
        authorName,
        cityWordHint,
        isPreset,
      );
}

/// Aktywny kontekst szkoły jazdy (OSK) rozwiązany dla kursanta lub wykładowcy.
@immutable
class OskActiveSchoolContext {
  final String schoolId;
  final String schoolName;
  final String defaultAuthorName;
  final String city;
  final bool hasLinkedSchool;

  const OskActiveSchoolContext({
    required this.schoolId,
    required this.schoolName,
    required this.defaultAuthorName,
    required this.city,
    required this.hasLinkedSchool,
  });
}

/// Serwis zarządzający eksperckimi wskazówkami wykładowców OSK
/// (**„👨‍🏫 Wskazówka Wykładowcy Twojego OSK”**) przypinanymi do pytań
/// z oficjalnej bazy Ministerstwa.
class OskLecturerNoteOverrideService extends ChangeNotifier {
  static const String storageKey = 'osk_lecturer_note_overrides_v1';
  static const String presetSchoolId = 'PRESET_OSK';

  static final OskLecturerNoteOverrideService instance =
      OskLecturerNoteOverrideService._internal();

  OskLecturerNoteOverrideService._internal();

  /// Izolowana instancja na potrzeby testów jednostkowych i widżetowych.
  @visibleForTesting
  OskLecturerNoteOverrideService.detached({
    SharedPreferences? prefs,
    OskLecturerNotesRemoteGateway? remoteGateway,
  })  : _prefs = prefs,
        _remoteGateway = remoteGateway {
    if (prefs != null) {
      loadFromPrefs(prefs);
    }
  }

  SharedPreferences? _prefs;
  OskLecturerNotesRemoteGateway? _remoteGateway;
  final Map<String, OskLecturerNoteOverride> _customOverrides =
      <String, OskLecturerNoteOverride>{};
  bool _loaded = false;

  String? _boundSchoolKey;
  String? _boundFirestoreSchoolId;
  String? _boundAuthorUid;
  StreamSubscription<List<OskLecturerNoteOverride>>? _remoteSubscription;

  static final DateTime _presetFallbackDate =
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

  OskLecturerNotesRemoteGateway? get _effectiveGateway {
    if (_remoteGateway != null) return _remoteGateway;
    if (!FirebaseBootstrap.isAvailable) return null;
    return FirestoreOskLecturerNotesGateway();
  }

  /// Podpina strumień wskazówek wykładowcy `schools/{schoolId}/lecturer_notes`
  /// w czasie rzeczywistym.
  void bindSchool({
    required String schoolId,
    String? schoolName,
    String? authorUid,
    OskLecturerNotesRemoteGateway? gateway,
  }) {
    final String firestoreSchoolId = schoolId.trim().replaceAll('/', '_');
    if (firestoreSchoolId.isEmpty ||
        firestoreSchoolId.toUpperCase() == 'AUTOSTART' ||
        firestoreSchoolId.toUpperCase() == presetSchoolId) {
      unbindSchool();
      return;
    }

    if (gateway != null) {
      _remoteGateway = gateway;
    }
    final String normalizedKey = normalizeSchoolId(firestoreSchoolId);
    final String? cleanUid =
        (authorUid?.trim().isNotEmpty ?? false) ? authorUid!.trim() : null;

    if (_boundFirestoreSchoolId == firestoreSchoolId &&
        _remoteSubscription != null) {
      if (cleanUid != null) {
        _boundAuthorUid = cleanUid;
      }
      return;
    }

    unbindSchool();
    _boundFirestoreSchoolId = firestoreSchoolId;
    _boundSchoolKey = normalizedKey;
    _boundAuthorUid = cleanUid;

    final OskLecturerNotesRemoteGateway? activeGateway = _effectiveGateway;
    if (activeGateway == null) {
      return;
    }

    _remoteSubscription = activeGateway
        .watchNotes(
          schoolId: firestoreSchoolId,
          schoolKey: normalizedKey,
          schoolName: (schoolName?.trim().isNotEmpty ?? false)
              ? schoolName!.trim()
              : 'Twój OSK',
        )
        .listen(
      (List<OskLecturerNoteOverride> remoteNotes) {
        _customOverrides.removeWhere(
          (_, OskLecturerNoteOverride item) => item.schoolId == normalizedKey,
        );
        for (final OskLecturerNoteOverride item in remoteNotes) {
          if (item.questionId > 0 && item.noteText.isNotEmpty) {
            _customOverrides[_key(normalizedKey, item.questionId)] = item;
          }
        }
        unawaited(_persist());
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.instance.error(
          'OskLecturerNoteOverrideService',
          'Błąd strumienia wskazówek wykładowcy ($firestoreSchoolId): $error',
        );
      },
    );
  }

  /// Odłącza aktywny strumień wskazówek wykładowcy z Firestore.
  void unbindSchool() {
    final StreamSubscription<List<OskLecturerNoteOverride>>? sub =
        _remoteSubscription;
    _remoteSubscription = null;
    _boundSchoolKey = null;
    _boundFirestoreSchoolId = null;
    _boundAuthorUid = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
  }

  @override
  void dispose() {
    unbindSchool();
    super.dispose();
  }

  /// Zestaw 25 wzorcowych „Wskazówek Eksperta OSK” dla najtrudniejszych pytań
  /// egzaminacyjnych WORD (zgodnych z PoRD 2026 i Rozporządzeniem ZSD).
  static final List<OskLecturerNoteOverride> presetExpertNotes =
      <OskLecturerNoteOverride>[
    OskLecturerNoteOverride(
      id: '$presetSchoolId::99',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 99,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Trasa WORD – Sygnalizator S-2',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Uwaga na zieloną strzałkę S-2! Na egzaminie praktycznym w każdym WORD brak pełnego zatrzymania kół przed sygnalizatorem lub linią P-14 kończy egzamin wynikiem negatywnym.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::100',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 100,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Trasa WORD – STOP i S-2',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Pamiętajcie z wykładów: zatrzymanie przed warunkowym skrętem w prawo (S-2) jest obowiązkowe niezależnie od tego, czy widzicie jakiekolwiek pojazdy lub pieszych.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::109',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 109,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Skrzyżowania z sygnalizacją',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Częsta pułapka na wyjeździe ze strefy WORD: sygnał czerwony z żółtym zabrania wjazdu za sygnalizator tak samo jak samo czerwone światło — przygotuj bieg, ale nie ruszaj!',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::110',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 110,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Kierujący ruchem / Policjant',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Hierarchia ważności poleceń na drodze: 1) Policjant, 2) Sygnalizacja świetlna, 3) Znaki drogowe, 4) Zasada prawej ręki. Postawa policjanta bokiem zezwala na jazdę, przodem/tyłem — STÓJ.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::352',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 352,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Droga jednokierunkowa D-3',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Na drodze jednokierunkowej (znak D-3) zawracanie jest absolutnie zabronione — pojechałbyś pod prąd! Na egzaminie zawracaj dopiero za skrzyżowaniem lub na drodze dwukierunkowej.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::469',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 469,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Sekwencja świateł S-1',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'W Polsce po samym świetle żółtym zapala się CZERWONE, a dopiero przed zielonym świecą się jednocześnie czerwone i żółte. Nie myl kolejności!',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::475',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 475,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Warunkowy skręt S-2',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Złota zasada naszego OSK: „Zielona strzałka = znak STOP”. Zawsze zatrzymaj auto do 0 km/h przed linią zatrzymania i dopiero potem upewnij się co do pieszych i rowerzystów.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::477',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 477,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Sygnalizator kierunkowy S-3',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Uwaga na sygnalizator kierunkowy S-3 ze strzałką w lewo! Pozwala zawracać TYLKO wtedy, gdy na jego lewej krawędzi nie ma dodatkowego zakazu B-23 ani strzałki skierowanej wyłącznie w lewo na pasie bez zawracania.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::478',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 478,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Sygnalizator ogólny S-1 vs S-3',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Sygnalizator ogólny S-1 (pełne zielone koło) oznacza skręt KOLIZYJNY — skręcając w prawo lub w lewo musisz ustąpić pierwszeństwa pieszym na przejściu i rowerzystom na przejeździe!',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::480',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 480,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Sygnalizator i opuszczenie skrzyżowania',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Na wideo w WORD obserwuj dokładnie moment zapalenia się żółtego światła: możesz wjechać tylko wtedy, gdy w chwili zapalenia żółtego jesteś tak blisko, że bezpieczne zatrzymanie przed sygnalizatorem nie jest możliwe.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::486',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 486,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Skręt przy zgaszonej strzałce S-2',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Gdy zielona strzałka S-2 zgaśnie, skręt w prawo na czerwonym świetle jest surowo zabroniony — nawet jeśli droga jest pusta i nikomu nie utrudniasz ruchu.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::544',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 544,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Linia ciągła P-2 i pasy kierunkowe',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Przed skrzyżowaniem linia przerywana zamienia się w ciągłą P-2 — zmień pas zawczasu! Przejechanie lub najechanie na linię ciągłą na egzaminie w WORD to natychmiastowy błąd.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::589',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 589,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Kontrapas rowerowy T-22',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Tabliczka T-22 „Nie dotyczy rowerów” pod znakiem D-3 oznacza, że mimo ulicy jednokierunkowej rowerzyści mogą legalnie jechać z naprzeciwka. Trzymaj się prawej krawędzi!',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::591',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 591,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Linia P-3 jednostronnie przekraczalna',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Zasada „od której strony przerywana”: możesz wjechać na sąsiedni pas tylko wtedy, gdy linia przerywana znajduje się bezpośrednio po Twojej stronie osi jezdni.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::595',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 595,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Linia bezwzględnego zatrzymania P-12',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Linia P-12 współpracuje ze znakiem B-20 (STOP). Zatrzymujesz koła bezpośrednio przed linią P-12 — nawet przy pustej drodze i idealnej widoczności!',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::599',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 599,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'P-12 (STOP) vs P-13 (Ustąp)',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Nie daj się złapać na linię przerywaną P-14 lub trójkąty P-13! Dla znaku STOP miejsce zatrzymania wyznacza wyłącznie ciągła linia P-12, a gdy jej brak — krawędź jezdni poprzecznej.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::600',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 600,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Znak B-20 STOP + P-12',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Na placu i trasach WORD bardzo częsty błąd: kursant zatrzymuje się przed znakiem B-20 zamiast przed linią P-12, z której nie widać skrzyżowania. Zatrzymaj się przed linią P-12!',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::610',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 610,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Zawracanie z pasa do skrętu w lewo',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Zawsze sprawdzaj strzałki kierunkowe P-8 na jezdni i znaki F-10 nad pasami: zawracasz wyłącznie ze skrajnego lewego pasa, o ile nie ma znaku B-23 ani sygnalizatora S-3 bez zawracania.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::612',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 612,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Wybór pasa po skręcie w lewo',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Po skręcie w lewo na drogę wielopasmową możesz zająć dowolny pas ruchu (chyba że linie prowadzące P-1a/P-1b wyznaczają tor jazdy), a po zakończeniu manewru zjeżdżasz na prawy pas.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::617',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 617,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Linia podwójna ciągła P-4',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Podwójna ciągła P-4 jest jak betonowy mur: nie wolno jej przeciąć nawet wjeżdżając na stację paliw czy posesję po lewej stronie!',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::621',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 621,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Linia warunkowego zatrzymania P-13',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Linia złożona z białych trójkątów (P-13) wskazuje miejsce zatrzymania przy znaku A-7 „Ustąp pierwszeństwa”, gdy trzeba przepuścić pojazdy z drogi poprzecznej.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::623',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 623,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Wjazd na parking przez P-4 / P-3',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Zwróć uwagę na linię na osi jezdni na zdjęciu: jeśli od Twojej strony jest linia ciągła, skręt w lewo na parking jest zabroniony — musisz zawrócić w bezpiecznym miejscu.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::624',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 624,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Skręt w lewo na MOP / parking',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Patrz zarówno na znak poziomy na jezdni, jak i znak zakazu B-21 po prawej stronie. Znak B-21 zakazuje skrętu w lewo również na parking lub drogę wewnętrzną na najbliższym skrzyżowaniu.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::626',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 626,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Strzałki kierunkowe P-8a / P-8b',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Strzałka kierunkowa P-8 na Twoim pasie bezwzględnie nakazuje jazdę tylko we wskazanym kierunku. Skręt z pasa przeznaczonego do jazdy na wprost to częsty błąd egzaminacyjny.',
    ),
    OskLecturerNoteOverride(
      id: '$presetSchoolId::630',
      schoolId: presetSchoolId,
      schoolName: 'Twój OSK',
      questionId: 630,
      authorName: 'Zespół Metodyczny OSK',
      cityWordHint: 'Wyprzedzanie i zmiana pasa przed przejściem',
      isPreset: true,
      updatedAt: _presetFallbackDate,
      noteText:
          'Bezpośrednio przed przejściem dla pieszych nie wolno wyprzedzać (art. 26 ust. 3 pkt 1 PoRD). Jeśli na pasie obok stoi auto, nigdy nie mijaj go dynamicznie przed pasami!',
    ),
  ];

  static final Map<int, OskLecturerNoteOverride> _presetByQuestionId =
      <int, OskLecturerNoteOverride>{
    for (final OskLecturerNoteOverride note in presetExpertNotes)
      note.questionId: note,
  };

  /// Lista własnych (niestandardowych) notatek zapisanych przez wykładowców.
  List<OskLecturerNoteOverride> get customOverrides {
    final List<OskLecturerNoteOverride> list = _customOverrides.values.toList()
      ..sort((OskLecturerNoteOverride a, OskLecturerNoteOverride b) =>
          b.updatedAt.compareTo(a.updatedAt));
    return List<OskLecturerNoteOverride>.unmodifiable(list);
  }

  static String normalizeSchoolId(String raw) {
    final String cleaned =
        raw.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9_]'), '');
    return cleaned.isEmpty ? 'OSK' : cleaned;
  }

  static String _key(String schoolId, int questionId) =>
      '${normalizeSchoolId(schoolId)}::$questionId';

  /// Rozwiązuje aktywny kontekst szkoły jazdy kursanta na podstawie aktywnego
  /// vouchera, postępu kursu OSK lub profilu brandingu.
  static OskActiveSchoolContext resolveActiveSchoolContext({
    String? overrideSchoolId,
    String? overrideSchoolName,
  }) {
    if (overrideSchoolId != null && overrideSchoolId.trim().isNotEmpty) {
      final String id = normalizeSchoolId(overrideSchoolId);
      final OskSchoolBrandingModel? branding =
          OskSchoolBrandingRegistry.instance.resolveBranding(
        schoolId: id,
        schoolName: overrideSchoolName,
      );
      return OskActiveSchoolContext(
        schoolId: branding?.schoolId ?? id,
        schoolName: (overrideSchoolName?.trim().isNotEmpty ?? false)
            ? overrideSchoolName!.trim()
            : (branding?.schoolName ?? 'OSK $id'),
        defaultAuthorName:
            (branding?.leadInstructorName.trim().isNotEmpty ?? false)
                ? branding!.leadInstructorName.trim()
                : 'Wykładowca OSK',
        city: branding?.city ?? 'Polska',
        hasLinkedSchool: true,
      );
    }

    final progress = OskCourseRepository.instance.progress;
    final activeVoucher = OskVoucherService.instance.activeVoucher;
    final String? effectiveCode =
        (activeVoucher?.payload.normalizedCode.trim().isNotEmpty ?? false)
            ? activeVoucher!.payload.normalizedCode.trim()
            : (progress.oskAccessCode.trim().isNotEmpty
                ? progress.oskAccessCode.trim()
                : null);
    final String? effectiveSchoolName = progress.oskSchoolName.trim().isNotEmpty
        ? progress.oskSchoolName.trim()
        : activeVoucher?.payload.schoolName;

    final OskSchoolBrandingModel? branding =
        (effectiveCode != null ||
                (effectiveSchoolName != null &&
                    effectiveSchoolName.isNotEmpty))
            ? OskSchoolBrandingRegistry.instance.resolveBranding(
                schoolId: activeVoucher?.payload.schoolId,
                schoolName: effectiveSchoolName,
                accessCode: effectiveCode,
                voucherBranding: activeVoucher?.payload.schoolBranding,
              )
            : null;

    if (branding != null) {
      return OskActiveSchoolContext(
        schoolId: normalizeSchoolId(branding.schoolId),
        schoolName: branding.schoolName,
        defaultAuthorName: branding.leadInstructorName.trim().isNotEmpty
            ? branding.leadInstructorName.trim()
            : 'Wykładowca OSK',
        city: branding.city,
        hasLinkedSchool: true,
      );
    }

    return const OskActiveSchoolContext(
      schoolId: 'AUTOSTART',
      schoolName: 'Twój OSK',
      defaultAuthorName: 'Wykładowca OSK',
      city: 'Polska',
      hasLinkedSchool: false,
    );
  }

  /// Wczytuje zapisane notatki z `SharedPreferences` (idempotentnie).
  Future<void> ensureInitialized([SharedPreferences? prefs]) async {
    if (prefs != null) {
      _prefs = prefs;
    } else if (_prefs == null) {
      try {
        _prefs = await SharedPreferences.getInstance();
      } catch (_) {
        // W środowiskach testowych bez zainicjalizowanego kanału SharedPreferences.
      }
    }
    if (!_loaded && _prefs != null) {
      loadFromPrefs(_prefs!);
    }
  }

  void loadFromPrefs(SharedPreferences prefs) {
    _prefs = prefs;
    _loaded = true;
    final String? raw = prefs.getString(storageKey);
    if (raw == null || raw.trim().isEmpty) return;

    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return;
      _customOverrides.clear();
      for (final dynamic item in decoded) {
        if (item is Map<String, dynamic>) {
          final OskLecturerNoteOverride note =
              OskLecturerNoteOverride.fromJson(item);
          if (note.questionId > 0 && note.noteText.isNotEmpty) {
            _customOverrides[_key(note.schoolId, note.questionId)] = note;
          }
        }
      }
      notifyListeners();
    } catch (_) {
      // Ignoruj uszkodzony zapis i zachowaj stan domyślny.
    }
  }

  Future<void> _persist() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;
    final List<Map<String, dynamic>> serialized = _customOverrides.values
        .map((OskLecturerNoteOverride e) => e.toJson())
        .toList(growable: false);
    await prefs.setString(storageKey, jsonEncode(serialized));
  }

  /// Zwraca wskazówkę wykładowcy dla pytania [questionId] i szkoły [schoolId].
  /// Priorytet: własna notatka szkoły [schoolId] -> wzorcowa wskazówka eksperta OSK.
  OskLecturerNoteOverride? getNoteForQuestion({
    required int questionId,
    String? schoolId,
    String? schoolName,
    bool includePresets = true,
  }) {
    final String effectiveSchoolId =
        normalizeSchoolId(schoolId ?? resolveActiveSchoolContext().schoolId);
    final OskLecturerNoteOverride? custom =
        _customOverrides[_key(effectiveSchoolId, questionId)];
    if (custom != null) {
      return custom;
    }

    if (!includePresets) return null;

    final OskLecturerNoteOverride? preset = _presetByQuestionId[questionId];
    if (preset == null) return null;

    final String resolvedName = (schoolName?.trim().isNotEmpty ?? false)
        ? schoolName!.trim()
        : resolveActiveSchoolContext(overrideSchoolId: schoolId).schoolName;

    return preset.copyWith(
      schoolId: effectiveSchoolId,
      schoolName: resolvedName,
    );
  }

  /// Zwraca wszystkie notatki widoczne dla danej szkoły (własne nadpisują presety).
  List<OskLecturerNoteOverride> getNotesForSchool(
    String schoolId, {
    String? schoolName,
    bool includePresets = true,
  }) {
    final String normalized = normalizeSchoolId(schoolId);
    final Map<int, OskLecturerNoteOverride> merged =
        <int, OskLecturerNoteOverride>{};

    if (includePresets) {
      final String resolvedName = (schoolName?.trim().isNotEmpty ?? false)
          ? schoolName!.trim()
          : resolveActiveSchoolContext(overrideSchoolId: normalized).schoolName;
      for (final OskLecturerNoteOverride preset in presetExpertNotes) {
        merged[preset.questionId] = preset.copyWith(
          schoolId: normalized,
          schoolName: resolvedName,
        );
      }
    }

    for (final OskLecturerNoteOverride custom in _customOverrides.values) {
      if (custom.schoolId == normalized) {
        merged[custom.questionId] = custom;
      }
    }

    final List<OskLecturerNoteOverride> result = merged.values.toList()
      ..sort((OskLecturerNoteOverride a, OskLecturerNoteOverride b) {
        if (a.isPreset != b.isPreset) {
          return a.isPreset ? 1 : -1;
        }
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return List<OskLecturerNoteOverride>.unmodifiable(result);
  }

  /// Dodaje lub aktualizuje autorską wskazówkę wykładowcy OSK dla [questionId].
  Future<OskLecturerNoteOverride> upsertNote({
    required String schoolId,
    required String schoolName,
    required int questionId,
    required String noteText,
    required String authorName,
    String? cityWordHint,
  }) async {
    final String trimmedNote = noteText.trim();
    if (trimmedNote.isEmpty) {
      throw ArgumentError.value(
        noteText,
        'noteText',
        'Treść wskazówki wykładowcy OSK nie może być pusta.',
      );
    }
    if (questionId <= 0) {
      throw ArgumentError.value(
        questionId,
        'questionId',
        'Numer pytania musi być dodatni.',
      );
    }

    final String normalizedId = normalizeSchoolId(schoolId);
    final String key = _key(normalizedId, questionId);
    final OskLecturerNoteOverride record = OskLecturerNoteOverride(
      id: key,
      schoolId: normalizedId,
      schoolName: schoolName.trim().isEmpty ? 'Twój OSK' : schoolName.trim(),
      questionId: questionId,
      noteText: trimmedNote,
      authorName:
          authorName.trim().isEmpty ? 'Wykładowca OSK' : authorName.trim(),
      cityWordHint:
          cityWordHint?.trim().isNotEmpty == true ? cityWordHint!.trim() : null,
      isPreset: false,
      updatedAt: DateTime.now().toUtc(),
    );

    _customOverrides[key] = record;
    await _persist();
    notifyListeners();

    final OskLecturerNotesRemoteGateway? gateway = _effectiveGateway;
    final String? firestoreSchoolId =
        (_boundSchoolKey == normalizedId && _boundFirestoreSchoolId != null)
            ? _boundFirestoreSchoolId
            : (schoolId.trim().isNotEmpty &&
                    normalizedId != 'AUTOSTART' &&
                    normalizedId != presetSchoolId
                ? schoolId.trim().replaceAll('/', '_')
                : null);
    if (gateway != null && firestoreSchoolId != null) {
      await gateway.upsertNote(
        schoolId: firestoreSchoolId,
        questionId: questionId,
        noteText: record.noteText,
        authorName: record.authorName,
        authorUid: _boundAuthorUid,
      );
    }
    return record;
  }

  /// Usuwa autorską notatkę wykładowcy dla pytania [questionId] w szkole [schoolId].
  Future<bool> deleteNote({
    required String schoolId,
    required int questionId,
  }) async {
    final String normalizedId = normalizeSchoolId(schoolId);
    final String key = _key(schoolId, questionId);
    final OskLecturerNoteOverride? removed = _customOverrides.remove(key);
    if (removed == null) return false;
    await _persist();
    notifyListeners();

    final OskLecturerNotesRemoteGateway? gateway = _effectiveGateway;
    final String? firestoreSchoolId =
        (_boundSchoolKey == normalizedId && _boundFirestoreSchoolId != null)
            ? _boundFirestoreSchoolId
            : (schoolId.trim().isNotEmpty &&
                    normalizedId != 'AUTOSTART' &&
                    normalizedId != presetSchoolId
                ? schoolId.trim().replaceAll('/', '_')
                : null);
    if (gateway != null && firestoreSchoolId != null) {
      await gateway.deleteNote(
        schoolId: firestoreSchoolId,
        questionId: questionId,
      );
    }
    return true;
  }

  /// Czyści wszystkie autorskie notatki danej szkoły (presety pozostają dostępne).
  Future<void> clearCustomNotesForSchool(String schoolId) async {
    final String normalized = normalizeSchoolId(schoolId);
    final int before = _customOverrides.length;
    _customOverrides.removeWhere(
      (_, OskLecturerNoteOverride note) => note.schoolId == normalized,
    );
    if (_customOverrides.length != before) {
      await _persist();
      notifyListeners();
    }
  }

  /// Eksportuje wszystkie autorskie notatki szkoły do formatu JSON.
  String exportJson({String? schoolId}) {
    final Iterable<OskLecturerNoteOverride> items = schoolId == null
        ? _customOverrides.values
        : _customOverrides.values.where(
            (OskLecturerNoteOverride n) =>
                n.schoolId == normalizeSchoolId(schoolId),
          );
    return jsonEncode(
      items.map((OskLecturerNoteOverride e) => e.toJson()).toList(),
    );
  }

  /// Importuje notatki z JSON (np. przy przywracaniu kopii zapasowej OSK).
  Future<int> importJson(String jsonStr, {bool merge = true}) async {
    final dynamic decoded = jsonDecode(jsonStr);
    if (decoded is! List<dynamic>) {
      throw const FormatException('Nieprawidłowy format JSON notatek OSK.');
    }
    if (!merge) {
      _customOverrides.clear();
    }
    int count = 0;
    for (final dynamic item in decoded) {
      if (item is Map<String, dynamic>) {
        final OskLecturerNoteOverride note =
            OskLecturerNoteOverride.fromJson(item);
        if (note.questionId > 0 && note.noteText.isNotEmpty) {
          _customOverrides[_key(note.schoolId, note.questionId)] =
              note.copyWith(isPreset: false);
          count++;
        }
      }
    }
    await _persist();
    notifyListeners();
    return count;
  }
}

/// Provider Riverpod wystawiający singleton `OskLecturerNoteOverrideService`.
final oskLecturerNoteOverrideServiceProvider =
    Provider<OskLecturerNoteOverrideService>((Ref ref) {
  final SharedPreferences? prefs = ref.watch(sharedPreferencesProvider);
  final OskLecturerNoteOverrideService service =
      OskLecturerNoteOverrideService.instance;
  if (prefs != null) {
    service.loadFromPrefs(prefs);
  }
  return service;
});

/// Abstrakcyjna bramka chmurowa dla wskazówek wykładowcy OSK w Cloud Firestore.
abstract interface class OskLecturerNotesRemoteGateway {
  Stream<List<OskLecturerNoteOverride>> watchNotes({
    required String schoolId,
    required String schoolKey,
    required String schoolName,
  });

  Future<void> upsertNote({
    required String schoolId,
    required int questionId,
    required String noteText,
    required String authorName,
    String? authorUid,
  });

  Future<void> deleteNote({
    required String schoolId,
    required int questionId,
  });
}

/// Produkcyjna implementacja [OskLecturerNotesRemoteGateway] oparta o
/// `schools/{schoolId}/lecturer_notes/{questionId}` z `FieldValue.serverTimestamp()`.
class FirestoreOskLecturerNotesGateway implements OskLecturerNotesRemoteGateway {
  final FirebaseFirestore? _injectedFirestore;
  final FirebaseAuth? _injectedAuth;
  final Duration requestTimeout;

  FirestoreOskLecturerNotesGateway({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.requestTimeout = const Duration(seconds: 12),
  })  : _injectedFirestore = firestore,
        _injectedAuth = auth;

  FirebaseFirestore? _resolveFirestore() {
    if (_injectedFirestore != null) return _injectedFirestore;
    return FirebaseBootstrap.firestoreOrNull;
  }

  FirebaseAuth? _resolveAuth() {
    if (_injectedAuth != null) return _injectedAuth;
    return FirebaseBootstrap.authOrNull;
  }

  static String _clip(String input, int maxLen) {
    final String trimmed = input.trim();
    if (trimmed.length <= maxLen) return trimmed;
    return trimmed.substring(0, maxLen);
  }

  @override
  Stream<List<OskLecturerNoteOverride>> watchNotes({
    required String schoolId,
    required String schoolKey,
    required String schoolName,
  }) {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    if (firestore == null || cleanSchoolId.isEmpty) {
      return const Stream<List<OskLecturerNoteOverride>>.empty();
    }

    return firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('lecturer_notes')
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => snapshot.docs
              .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
                final Map<String, Object?> data =
                    Map<String, Object?>.from(doc.data());
                final Object rawQId = data['questionId'] ?? doc.id;
                final int qId = rawQId is num
                    ? rawQId.toInt()
                    : (int.tryParse(rawQId.toString().trim()) ?? 0);
                final Object? rawUpdatedAt = data['updatedAt'];
                final DateTime updatedAt = rawUpdatedAt is Timestamp
                    ? rawUpdatedAt.toDate().toUtc()
                    : (DateTime.tryParse(rawUpdatedAt?.toString() ?? '') ??
                        DateTime.now().toUtc());
                return OskLecturerNoteOverride(
                  id: '$schoolKey::$qId',
                  schoolId: schoolKey,
                  schoolName: schoolName,
                  questionId: qId,
                  noteText: ((data['noteText'] as String?) ?? '').trim(),
                  authorName:
                      ((data['authorName'] as String?) ?? 'Wykładowca OSK')
                          .trim(),
                  isPreset: false,
                  updatedAt: updatedAt,
                );
              })
              .where(
                (OskLecturerNoteOverride n) =>
                    n.questionId > 0 && n.noteText.isNotEmpty,
              )
              .toList(growable: false),
        );
  }

  @override
  Future<void> upsertNote({
    required String schoolId,
    required int questionId,
    required String noteText,
    required String authorName,
    String? authorUid,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    final String resolvedUid = (authorUid?.trim().isNotEmpty ?? false)
        ? authorUid!.trim()
        : (_resolveAuth()?.currentUser?.uid ?? '');
    if (firestore == null ||
        cleanSchoolId.isEmpty ||
        questionId <= 0 ||
        resolvedUid.isEmpty) {
      return;
    }

    final String qIdStr = questionId.toString();
    final DocumentReference<Map<String, dynamic>> docRef = firestore
        .collection('schools')
        .doc(cleanSchoolId)
        .collection('lecturer_notes')
        .doc(qIdStr);

    try {
      final DocumentSnapshot<Map<String, dynamic>> existing =
          await docRef.get().timeout(requestTimeout);
      if (!existing.exists) {
        await docRef
            .set(<String, Object?>{
              'questionId': qIdStr,
              'officialQuestionNumber': qIdStr,
              'noteText': _clip(noteText, 2000),
              'authorUid': _clip(resolvedUid, 128),
              'authorName': _clip(
                authorName.trim().isEmpty ? 'Wykładowca OSK' : authorName,
                120,
              ),
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .timeout(requestTimeout);
      } else {
        await docRef
            .update(<String, Object?>{
              'officialQuestionNumber': qIdStr,
              'noteText': _clip(noteText, 2000),
              'authorUid': _clip(resolvedUid, 128),
              'authorName': _clip(
                authorName.trim().isEmpty ? 'Wykładowca OSK' : authorName,
                120,
              ),
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .timeout(requestTimeout);
      }
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskLecturerNotes',
        'Błąd zapisu wskazówki pytania $qIdStr (${error.code}): ${error.message}',
      );
    } on TimeoutException {
      AppLogger.instance.info(
        'FirestoreOskLecturerNotes',
        'Przekroczono czas zapisu wskazówki pytania $qIdStr.',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskLecturerNotes',
          'Nie udało się zapisać wskazówki wykładowcy zdalnie: $error',
        );
      }
    }
  }

  @override
  Future<void> deleteNote({
    required String schoolId,
    required int questionId,
  }) async {
    final FirebaseFirestore? firestore = _resolveFirestore();
    final String cleanSchoolId = schoolId.trim().replaceAll('/', '_');
    if (firestore == null || cleanSchoolId.isEmpty || questionId <= 0) {
      return;
    }

    try {
      await firestore
          .collection('schools')
          .doc(cleanSchoolId)
          .collection('lecturer_notes')
          .doc(questionId.toString())
          .delete()
          .timeout(requestTimeout);
    } on FirebaseException catch (error) {
      AppLogger.instance.error(
        'FirestoreOskLecturerNotes',
        'Błąd usuwania wskazówki pytania $questionId (${error.code}): ${error.message}',
      );
    } catch (error) {
      if (!PlatformEnv.isSocketException(error)) {
        AppLogger.instance.info(
          'FirestoreOskLecturerNotes',
          'Nie udało się usunąć wskazówki wykładowcy zdalnie: $error',
        );
      }
    }
  }
}
