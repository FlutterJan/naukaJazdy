import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/data/models/user_progress_model.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/firebase_osk_cloud_backend_adapter.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('OskCloudAuthService — B2C & B2B2C', () {
    test('domyślny tryb B2C działa bez rejestracji i logowania', () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskCloudAuthService auth = OskCloudAuthService.detached();
      await auth.ensureInitialized(prefs: prefs);

      expect(auth.currentSession.isB2cAnonymous, isTrue);
      expect(auth.currentSession.isAuthenticatedB2b2c, isFalse);
      expect(auth.currentSession.role, OskUserRole.guest);
      expect(auth.currentSession.userId, isNot('b2c_local_user'));
      expect(auth.currentSession.deviceId, isNot('local_device'));
    });

    test(
        'integruje FirebaseAuth (signInAnonymously, linkWithCredential, signInWithEmailAndPassword, createUserWithEmailAndPassword) i collectionGroup(members)',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final _FakeFirebaseAuth fakeAuth = _FakeFirebaseAuth();
      String? queriedUid;
      addTearDown(fakeAuth.dispose);

      final OskCloudAuthService auth = OskCloudAuthService.detached(
        firebaseAuth: fakeAuth,
        queryMemberDocsOverride: (String uid) async {
          queriedUid = uid;
          return <({String schoolId, Map<String, dynamic> data})>[
            (
              schoolId: 'school_alpha_01',
              data: <String, dynamic>{
                'uid': uid,
                'role': 'owner',
                'active': true,
              },
            ),
            (
              schoolId: 'school_inactive',
              data: <String, dynamic>{
                'uid': uid,
                'role': 'owner',
                'active': false,
              },
            ),
          ];
        },
      );
      addTearDown(auth.disposeForTesting);

      await auth.ensureInitialized(prefs: prefs);
      expect(fakeAuth.signInAnonymouslyCount, 1);
      expect(auth.currentSession.isB2cAnonymous, isTrue);
      expect(auth.currentSession.userId, 'fb_uid_anon_1');

      // Konwersja anonimowej sesji B2C do konta e-mail przez linkWithCredential.
      final OskAuthResult linked =
          await auth.linkAnonymousAccountWithEmailAndPassword(
        email: 'kursant@szkola.pl',
        password: 'password123',
        displayName: 'Jan Testowy',
      );
      expect(linked.success, isTrue);
      expect(fakeAuth.linkWithCredentialCount, 1);
      expect(linked.session.userId, 'fb_uid_anon_1');
      expect(linked.session.email, 'kursant@szkola.pl');
      expect(linked.session.isAuthenticatedB2b2c, isTrue);

      // Odczyt przypisanych szkół z collectionGroup('members').where('uid', isEqualTo: uid).
      final List<OskCloudSchoolMembership> memberships =
          await auth.fetchSchoolMembershipsForCurrentUser();
      expect(memberships, hasLength(1));
      expect(memberships.single.schoolId, 'school_alpha_01');
      expect(memberships.single.role, 'owner');
      expect(queriedUid, 'fb_uid_anon_1');

      // Wylogowanie przywraca anonimową sesję B2C.
      await auth.signOut();
      expect(fakeAuth.signOutCount, 1);
      expect(auth.currentSession.isB2cAnonymous, isTrue);

      // Rejestracja całkowicie nowego konta bez poprzedniej sesji.
      fakeAuth.currentUserOverride = null;
      final OskAuthResult created = await auth.registerWithEmailAndPassword(
        email: 'nowy@osk.pl',
        password: 'password123',
        linkIfAnonymous: false,
      );
      expect(created.success, isTrue);
      expect(fakeAuth.createUserCount, 1);
      expect(created.session.userId, 'fb_uid_created_1');

      // Logowanie istniejącym kontem e-mail + hasło.
      final OskAuthResult signedIn = await auth.signInWithEmailAndPassword(
        email: 'nowy@osk.pl',
        password: 'password123',
      );
      expect(signedIn.success, isTrue);
      expect(fakeAuth.signInEmailCount, 1);
      expect(signedIn.session.email, 'nowy@osk.pl');
    });

    test('logowanie kodem OSK-XXXX-XXXX, e-mailem oraz 6-cyfrowym kodem parowania',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskCloudAuthService phoneAuth = OskCloudAuthService.detached();
      await phoneAuth.ensureInitialized(prefs: prefs);

      // Błędny kod szkoły jazdy jest odrzucany.
      final OskAuthResult badCode = await phoneAuth.signInWithSchoolCode(
        schoolCode: 'INVALID-123',
      );
      expect(badCode.success, isFalse);
      expect(badCode.errorCode, 'invalid_school_code');

      // Poprawny kod szkoły jazdy loguje kursanta B2B2C.
      final OskAuthResult okCode = await phoneAuth.signInWithSchoolCode(
        schoolCode: 'osk-2026-wawa',
        studentName: 'Jan Kowalski',
        pkkNumber: '12345678901234567890',
      );
      expect(okCode.success, isTrue);
      expect(okCode.session.isAuthenticatedB2b2c, isTrue);
      expect(okCode.session.schoolCode, 'OSK-2026-WAWA');
      expect(okCode.session.role, OskUserRole.student);

      // Generowanie 6-cyfrowego kodu parowania na telefonie i użycie na laptopie.
      final OskDevicePairingTicket? ticket =
          await phoneAuth.generateDevicePairingCode();
      expect(ticket, isNotNull);
      expect(RegExp(r'^\d{6}$').hasMatch(ticket!.code), isTrue);

      final OskCloudAuthService laptopAuth = OskCloudAuthService.detached();
      await laptopAuth.ensureInitialized(prefs: prefs);
      await laptopAuth.registerExternalPairingTicket(ticket);

      final OskAuthResult paired =
          await laptopAuth.signInWithDevicePairingCode(ticket.code);
      expect(paired.success, isTrue);
      expect(paired.session.userId, phoneAuth.currentSession.userId);
      expect(paired.session.method, OskAuthMethod.devicePairingCode);

      // Logowanie instruktora e-mailem + PIN i wylogowanie z powrotem do B2C.
      final OskAuthResult instructorLogin = await laptopAuth.signInWithEmailAndPin(
        email: 'instruktor@osk-wzgorze.pl',
        pinOrPassword: '9876',
        role: OskUserRole.instructor,
        schoolCode: 'OSK-2026-WAWA',
      );
      expect(instructorLogin.success, isTrue);
      expect(instructorLogin.session.isInstructor, isTrue);

      await laptopAuth.signOut();
      expect(laptopAuth.currentSession.isB2cAnonymous, isTrue);
    });
  });

  group('OskProgressMerger — CRDT Merge-by-Max-Progress (Telefon Offline + Laptop Online)',
      () {
    test('bezstratnie scala slajdy, wyniki quizów, czas nauki, pytania i egzaminy',
        () {
      // Telefon używany offline w autobusie:
      // - przeczytał slajdy modułu 1 i 2,
      // - zaliczył quiz modułu 1 na 90%, modułu 2 na 60%,
      // - uczył się 1800s w module 1 i 900s w module 2,
      // - odpowiedział na pytanie 101 błędnie o godz. 08:00 (ts=1000) oraz na 102 poprawnie (ts=2000),
      // - ma podejście do egzaminu wewnętrznego 'att_phone_1'.
      final OskCloudSyncSnapshot phoneOffline = OskCloudSyncSnapshot(
        studentFullName: 'Anna Nowak',
        oskAccessCode: 'OSK-2026-WAWA',
        completedSlideIds: const <String>{'m01_s01', 'm01_s02', 'm02_s01'},
        moduleQuizBestScores: const <int, int>{1: 90, 2: 60},
        activeStudySecondsPerModule: const <int, int>{1: 1800, 2: 900},
        answeredQuestions: const <int, OskSyncedQuestionRecord>{
          101: OskSyncedQuestionRecord(
            questionId: 101,
            status: QuestionStatus.wrong,
            isMastered: false,
            isFavorite: true,
            mistakeCount: 2,
            updatedAtMs: 1000,
          ),
          102: OskSyncedQuestionRecord(
            questionId: 102,
            status: QuestionStatus.correct,
            isMastered: true,
            isFavorite: false,
            mistakeCount: 0,
            updatedAtMs: 2000,
          ),
        },
        internalExamAttempts: <OskInternalExamAttemptRecord>[
          OskInternalExamAttemptRecord(
            attemptId: 'att_phone_1',
            attemptedAt: DateTime.utc(2026, 11, 20, 8, 15),
            score: 65,
            durationSeconds: 1100,
            questions: const <OskInternalExamQuestionRecord>[],
          ),
        ],
        updatedAtMs: 2000,
      );

      // Laptop używany wieczorem w domu:
      // - przeczytał slajd m02_s02 i m03_s01,
      // - ma niższy wynik quizu w module 1 (80%), ale wyższy w module 2 (85%) i nowy w 3 (100%),
      // - uczył się krócej w module 1 (600s), ale dłużej w module 2 (2400s),
      // - poprawił pytanie 101 wieczorem (ts=5000 -> correct + mastered) i odpowiedział na 103,
      // - ma podejście do egzaminu 'att_laptop_2' oraz duplikat 'att_phone_1'.
      final OskCloudSyncSnapshot laptopOnline = OskCloudSyncSnapshot(
        studentFullName: 'Anna Nowak',
        pkkNumber: '99887766554433221100',
        oskSchoolName: 'OSK Wzorcowy',
        completedSlideIds: const <String>{'m01_s01', 'm02_s02', 'm03_s01'},
        moduleQuizBestScores: const <int, int>{1: 80, 2: 85, 3: 100},
        activeStudySecondsPerModule: const <int, int>{1: 600, 2: 2400, 3: 500},
        answeredQuestions: const <int, OskSyncedQuestionRecord>{
          101: OskSyncedQuestionRecord(
            questionId: 101,
            status: QuestionStatus.correct,
            isMastered: true,
            isFavorite: true,
            mistakeCount: 1,
            updatedAtMs: 5000,
          ),
          103: OskSyncedQuestionRecord(
            questionId: 103,
            status: QuestionStatus.correct,
            isMastered: false,
            isFavorite: true,
            mistakeCount: 0,
            updatedAtMs: 4000,
          ),
        },
        internalExamAttempts: <OskInternalExamAttemptRecord>[
          OskInternalExamAttemptRecord(
            attemptId: 'att_phone_1',
            attemptedAt: DateTime.utc(2026, 11, 20, 8, 15),
            score: 65,
            durationSeconds: 1100,
            questions: const <OskInternalExamQuestionRecord>[],
          ),
          OskInternalExamAttemptRecord(
            attemptId: 'att_laptop_2',
            attemptedAt: DateTime.utc(2026, 11, 20, 20, 30),
            score: 72,
            durationSeconds: 980,
            questions: const <OskInternalExamQuestionRecord>[],
          ),
        ],
        updatedAtMs: 5000,
      );

      final OskCloudSyncSnapshot mergedForward =
          OskProgressMerger.merge(phoneOffline, laptopOnline);
      final OskCloudSyncSnapshot mergedReverse =
          OskProgressMerger.merge(laptopOnline, phoneOffline);

      // Weryfikacja przemienności CRDT.
      expect(mergedForward, equals(mergedReverse));

      // 1. Suma zbiorów slajdów.
      expect(
        mergedForward.completedSlideIds,
        equals(<String>{'m01_s01', 'm01_s02', 'm02_s01', 'm02_s02', 'm03_s01'}),
      );

      // 2. Maksymalne wyniki quizów modułów 1..15.
      expect(mergedForward.moduleQuizBestScores[1], 90);
      expect(mergedForward.moduleQuizBestScores[2], 85);
      expect(mergedForward.moduleQuizBestScores[3], 100);

      // 3. Maksymalny czas nauki na moduł.
      expect(mergedForward.activeStudySecondsPerModule[1], 1800);
      expect(mergedForward.activeStudySecondsPerModule[2], 2400);
      expect(mergedForward.activeStudySecondsPerModule[3], 500);

      // 4. Najnowsza odpowiedź wg updatedAtMs + suma opanowanych i ulubionych.
      expect(mergedForward.answeredQuestions[101]?.status, QuestionStatus.correct);
      expect(mergedForward.answeredQuestions[101]?.isMastered, isTrue);
      expect(mergedForward.answeredQuestions[101]?.mistakeCount, 2);
      expect(mergedForward.masteredQuestions, equals(<int>{101, 102}));
      expect(mergedForward.favorites, equals(<int>{101, 103}));

      // 5. Połączone podejścia do egzaminu po unikalnym attemptId (bez duplikatu att_phone_1).
      expect(mergedForward.internalExamAttempts.length, 2);
      expect(
        mergedForward.internalExamAttempts
            .map((OskInternalExamAttemptRecord a) => a.attemptId)
            .toSet(),
        equals(<String>{'att_phone_1', 'att_laptop_2'}),
      );

      // 6. Uzupełnienie pól profilowych z obu urządzeń.
      expect(mergedForward.studentFullName, 'Anna Nowak');
      expect(mergedForward.pkkNumber, '99887766554433221100');
      expect(mergedForward.oskAccessCode, 'OSK-2026-WAWA');
    });
  });

  group('OskCloudSyncService & OskCloudBackendAdapter', () {
    test(
        'LocalSharedStorageOskCloudAdapter synchronizuje telefon offline i laptop online oraz weryfikuje podpis tokenu',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocalSharedStorageOskCloudAdapter sharedCloud =
          LocalSharedStorageOskCloudAdapter(prefs: prefs);

      // Urządzenie 1: Telefon.
      final OskCloudAuthService phoneAuth = OskCloudAuthService.detached();
      await phoneAuth.ensureInitialized(prefs: prefs);
      await phoneAuth.signInWithSchoolCode(schoolCode: 'OSK-1111-2222');

      final OskCourseRepository phoneRepo = OskCourseRepository.detached();
      await phoneRepo.markSlideCompleted('osk_m01_s01');
      await phoneRepo.recordModuleQuizScore(1, 90);
      await phoneRepo.addActiveStudySeconds(1, 1200);

      final OskCloudSyncService phoneSync = OskCloudSyncService.detached(
        authService: phoneAuth,
        courseRepository: phoneRepo,
        adapter: sharedCloud,
      );
      phoneSync.recordLocalQuestionProgress(
        const OskSyncedQuestionRecord(
          questionId: 500,
          status: QuestionStatus.correct,
          isMastered: true,
          isFavorite: true,
          updatedAtMs: 1000,
        ),
      );
      await phoneSync.syncNow();

      // Urządzenie 2: Laptop zalogowany na to samo konto OSK.
      final OskCloudAuthService laptopAuth = OskCloudAuthService.detached();
      await laptopAuth.ensureInitialized(prefs: prefs);
      await laptopAuth.signInWithSchoolCode(schoolCode: 'OSK-1111-2222');

      final OskCourseRepository laptopRepo = OskCourseRepository.detached();
      await laptopRepo.markSlideCompleted('osk_m02_s01');
      await laptopRepo.recordModuleQuizScore(2, 85);

      final OskCloudSyncService laptopSync = OskCloudSyncService.detached(
        authService: laptopAuth,
        courseRepository: laptopRepo,
        adapter: sharedCloud,
      );
      final OskCloudSyncSnapshot mergedOnLaptop = await laptopSync.syncNow();

      expect(
        mergedOnLaptop.completedSlideIds,
        containsAll(<String>['osk_m01_s01', 'osk_m02_s01']),
      );
      expect(mergedOnLaptop.moduleQuizBestScores[1], 90);
      expect(mergedOnLaptop.moduleQuizBestScores[2], 85);
      expect(mergedOnLaptop.activeStudySecondsPerModule[1], 1200);
      expect(mergedOnLaptop.masteredQuestions, contains(500));
      expect(laptopSync.status.phase, OskSyncPhase.synced);

      // Eksport i weryfikacja podpisanego tokenu stanu (ochrona przed modyfikacją).
      final String token = sharedCloud.exportSignedStateToken(mergedOnLaptop);
      final OskCloudSyncSnapshot? imported =
          sharedCloud.importSignedStateToken(token);
      expect(imported, isNotNull);
      expect(imported!.moduleQuizBestScores[1], 90);

      final String tamperedToken = '${token}tampered';
      expect(sharedCloud.importSignedStateToken(tamperedToken), isNull);
    });

    test(
        'RestJsonOskCloudBackendAdapter kolejkuje zapisy offline w pendingSyncQueue i wysyła po odzyskaniu sieci',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      bool isOnline = false;
      final List<Map<String, dynamic>> serverPayloads = <Map<String, dynamic>>[];

      final MockClient mockHttp = MockClient((http.Request request) async {
        if (!isOnline) {
          return http.Response('Service Unavailable', 503);
        }
        if (request.method == 'PUT') {
          serverPayloads.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response('{"ok":true}', 200);
        }
        if (request.method == 'GET') {
          return http.Response('', 404);
        }
        return http.Response('Not Found', 404);
      });

      final RestJsonOskCloudBackendAdapter defaultUnconfigured =
          RestJsonOskCloudBackendAdapter(httpClient: mockHttp, prefs: prefs);
      expect(defaultUnconfigured.isConfigured, isFalse);
      expect(defaultUnconfigured.baseUri, isNull);

      final RestJsonOskCloudBackendAdapter restAdapter =
          RestJsonOskCloudBackendAdapter(
        baseUri: Uri.parse('https://sync.example.test/v1'),
        httpClient: mockHttp,
        prefs: prefs,
      );

      final OskCloudAuthService auth = OskCloudAuthService.detached();
      await auth.ensureInitialized(prefs: prefs);
      await auth.signInWithSchoolCode(schoolCode: 'OSK-9999-8888');

      final OskCourseRepository repo = OskCourseRepository.detached();
      await repo.markSlideCompleted('osk_m01_s01');

      final OskCloudSyncService sync = OskCloudSyncService.detached(
        authService: auth,
        courseRepository: repo,
        adapter: restAdapter,
      );

      // Próba synchronizacji w trybie offline trafia do kolejki retry.
      await sync.syncNow();
      expect(sync.status.phase, OskSyncPhase.queuedOffline);
      expect(restAdapter.pendingSyncQueue.length, 1);
      expect(serverPayloads, isEmpty);

      // Po odzyskaniu internetu kolejka zostaje opróżniona.
      isOnline = true;
      await sync.syncNow();
      expect(sync.status.phase, OskSyncPhase.synced);
      expect(restAdapter.pendingSyncQueue, isEmpty);
      expect(serverPayloads, isNotEmpty);
    });
  });

  group('FirebaseBootstrap & FirebaseOskCloudBackendAdapter', () {
    tearDown(() {
      FirebaseBootstrap.resetForTesting();
    });

    test(
        'bezpieczny fallback do LocalSharedStorageOskCloudAdapter gdy FirebaseBootstrap.isAvailable == false',
        () async {
      final bool initialized = await FirebaseBootstrap.ensureInitializedSafe();
      expect(initialized, isFalse);
      expect(FirebaseBootstrap.isAvailable, isFalse);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskCloudAuthService auth = OskCloudAuthService.detached();
      await auth.ensureInitialized(prefs: prefs);
      await auth.signInWithSchoolCode(schoolCode: 'OSK-2026-FALL');

      final OskCourseRepository repo = OskCourseRepository.detached();
      await repo.markSlideCompleted('osk_m01_s01');

      final OskCloudSyncService sync = OskCloudSyncService.detached(
        authService: auth,
        courseRepository: repo,
      );

      expect(sync.adapter, isA<LocalSharedStorageOskCloudAdapter>());
      final OskCloudSyncSnapshot snapshot = await sync.syncNow();
      expect(sync.status.phase, OskSyncPhase.synced);
      expect(snapshot.completedSlideIds, contains('osk_m01_s01'));

      final FirebaseOskCloudBackendAdapter firebaseFallback =
          FirebaseOskCloudBackendAdapter(prefs: prefs);
      expect(
        await firebaseFallback.fetchRemoteSnapshot(session: auth.currentSession),
        isNull,
      );
      final OskCloudPushResult pushRes =
          await firebaseFallback.pushMergedSnapshot(
        session: auth.currentSession,
        snapshot: snapshot,
      );
      expect(pushRes.pushed, isFalse);
      expect(pushRes.queuedForRetry, isTrue);
      expect(firebaseFallback.pendingSyncQueue.length, 1);
    });

    test(
        'OskCloudSyncService utrzymuje pendingSyncQueue bez utraty danych przy FirebaseException i SocketException',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskCloudAuthService auth = OskCloudAuthService.detached();
      await auth.ensureInitialized(prefs: prefs);
      final OskAuthResult signInResult =
          await auth.signInWithSchoolCode(schoolCode: 'OSK-2026-ERR1');
      expect(signInResult.success, isTrue);

      final OskCourseRepository repo = OskCourseRepository.detached();
      await repo.markSlideCompleted('osk_m01_s01');

      final _ThrowingCloudAdapter failingAdapter = _ThrowingCloudAdapter();
      final OskCloudSyncService sync = OskCloudSyncService.detached(
        authService: auth,
        courseRepository: repo,
        adapter: failingAdapter,
      );

      // 1. Błąd FirebaseException podczas syncu.
      failingAdapter.errorToThrow = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
        message: 'Service unavailable',
      );
      await sync.syncNow();
      expect(sync.status.phase, OskSyncPhase.queuedOffline);
      expect(sync.pendingSyncQueue.length, 1);
      expect(
        sync.pendingSyncQueue.first.snapshot.completedSlideIds,
        contains('osk_m01_s01'),
      );

      // 2. Kolejna zmiana lokalna i błąd SocketException — dane scalają się bez utraty.
      await repo.markSlideCompleted('osk_m02_s01');
      await repo.recordModuleQuizScore(1, 92);
      failingAdapter.errorToThrow =
          const SocketException('Network is unreachable');
      await sync.syncNow();
      expect(sync.status.phase, OskSyncPhase.queuedOffline);
      expect(sync.pendingSyncQueue.length, 1);
      expect(
        sync.pendingSyncQueue.first.snapshot.completedSlideIds,
        containsAll(<String>['osk_m01_s01', 'osk_m02_s01']),
      );
      expect(
        sync.pendingSyncQueue.first.snapshot.moduleQuizBestScores[1],
        92,
      );

      // 3. Odzyskanie połączenia opróżnia kolejkę i wysyła kompletny snapshot.
      failingAdapter.errorToThrow = null;
      await sync.syncNow();
      expect(sync.status.phase, OskSyncPhase.synced);
      expect(sync.pendingSyncQueue, isEmpty);
      expect(failingAdapter.pushedSnapshots, hasLength(1));
      expect(
        failingAdapter.pushedSnapshots.single.completedSlideIds,
        containsAll(<String>['osk_m01_s01', 'osk_m02_s01']),
      );
      expect(failingAdapter.pushedSnapshots.single.moduleQuizBestScores[1], 92);
    });

    test(
        'FirebaseOskCloudBackendAdapter scala zdalny snapshot przed zapisem i kolejkuje błędy sieciowe',
        () async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final OskCloudAuthService auth = OskCloudAuthService.detached();
      await auth.ensureInitialized(prefs: prefs);
      await auth.signInWithSchoolCode(schoolCode: 'OSK-2026-WAWA');

      String? capturedPath;
      Map<String, dynamic>? capturedPayload;
      Object? writeError = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
        message: 'Offline',
      );

      final Map<String, dynamic> remoteDoc = const OskCloudSyncSnapshot(
        completedSlideIds: <String>{'osk_m01_s01'},
        moduleQuizBestScores: <int, int>{1: 75},
        updatedAtMs: 1000,
      ).toJson();

      final FirebaseOskCloudBackendAdapter adapter =
          FirebaseOskCloudBackendAdapter(
        prefs: prefs,
        readDocumentOverride: (String path) async {
          capturedPath = path;
          return remoteDoc;
        },
        writeDocumentOverride: (
          String path,
          Map<String, dynamic> payload,
        ) async {
          if (writeError != null) {
            throw writeError;
          }
          capturedPath = path;
          capturedPayload = payload;
        },
      );

      const OskCloudSyncSnapshot localSnapshot = OskCloudSyncSnapshot(
        completedSlideIds: <String>{'osk_m02_s01'},
        moduleQuizBestScores: <int, int>{1: 90, 2: 80},
        updatedAtMs: 2000,
      );

      final OskCloudPushResult offlineRes = await adapter.pushMergedSnapshot(
        session: auth.currentSession,
        snapshot: localSnapshot,
      );
      expect(offlineRes.pushed, isFalse);
      expect(offlineRes.queuedForRetry, isTrue);
      expect(adapter.pendingSyncQueue.length, 1);

      // Odzyskanie sieci i opróżnienie kolejki z merge-before-write.
      writeError = null;
      final int flushed =
          await adapter.flushPendingQueue(session: auth.currentSession);
      expect(flushed, 1);
      expect(adapter.pendingSyncQueue, isEmpty);
      expect(
        capturedPath,
        'schools/OSK-2026-WAWA/students/${auth.currentSession.userId}/progress/snapshot',
      );
      expect(capturedPayload, isNotNull);
      expect(capturedPayload!['serverUpdatedAt'], isA<FieldValue>());
      final OskCloudSyncSnapshot written =
          OskCloudSyncSnapshot.fromJson(capturedPayload!);
      expect(
        written.completedSlideIds,
        containsAll(<String>['osk_m01_s01', 'osk_m02_s01']),
      );
      expect(written.moduleQuizBestScores[1], 90);
      expect(written.moduleQuizBestScores[2], 80);
    });
  });
}

class _ThrowingCloudAdapter implements OskCloudBackendAdapter {
  Object? errorToThrow;
  final List<OskCloudSyncSnapshot> pushedSnapshots = <OskCloudSyncSnapshot>[];

  @override
  String get adapterId => 'throwing_test_adapter';

  @override
  List<OskPendingSyncItem> get pendingSyncQueue => const <OskPendingSyncItem>[];

  @override
  Future<OskCloudSyncSnapshot?> fetchRemoteSnapshot({
    required OskAuthSession session,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return null;
  }

  @override
  Future<int> flushPendingQueue({required OskAuthSession session}) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return 0;
  }

  @override
  Future<OskCloudPushResult> pushMergedSnapshot({
    required OskAuthSession session,
    required OskCloudSyncSnapshot snapshot,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    pushedSnapshots.add(snapshot);
    return const OskCloudPushResult(
      pushed: true,
      queuedForRetry: false,
      pendingQueueLength: 0,
    );
  }
}

class _FakeFirebaseUser extends Fake implements User {
  @override
  final String uid;
  @override
  final bool isAnonymous;
  @override
  String? email;
  @override
  String? displayName;

  final Future<UserCredential> Function(AuthCredential credential)? onLink;

  _FakeFirebaseUser({
    required this.uid,
    required this.isAnonymous,
    this.email,
    this.onLink,
  });

  @override
  Future<String> getIdToken([bool forceRefresh = false]) async =>
      'token_$uid';

  @override
  Future<void> updateDisplayName(String? value) async {
    displayName = value;
  }

  @override
  Future<UserCredential> linkWithCredential(AuthCredential credential) async {
    return onLink!(credential);
  }
}

class _FakeUserCredential extends Fake implements UserCredential {
  @override
  final User? user;

  _FakeUserCredential(this.user);
}

class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  final StreamController<User?> _authController =
      StreamController<User?>.broadcast();
  _FakeFirebaseUser? currentUserOverride;
  int signInAnonymouslyCount = 0;
  int linkWithCredentialCount = 0;
  int createUserCount = 0;
  int signInEmailCount = 0;
  int signOutCount = 0;

  @override
  User? get currentUser => currentUserOverride;

  @override
  Stream<User?> authStateChanges() => _authController.stream;

  @override
  Future<UserCredential> signInAnonymously() async {
    signInAnonymouslyCount++;
    final _FakeFirebaseUser user = _FakeFirebaseUser(
      uid: 'fb_uid_anon_$signInAnonymouslyCount',
      isAnonymous: true,
      onLink: (AuthCredential credential) async {
        linkWithCredentialCount++;
        final String linkedEmail =
            credential is EmailAuthCredential ? credential.email : 'linked@test.pl';
        final _FakeFirebaseUser upgraded = _FakeFirebaseUser(
          uid: 'fb_uid_anon_$signInAnonymouslyCount',
          isAnonymous: false,
          email: linkedEmail,
        );
        currentUserOverride = upgraded;
        _authController.add(upgraded);
        return _FakeUserCredential(upgraded);
      },
    );
    currentUserOverride = user;
    _authController.add(user);
    return _FakeUserCredential(user);
  }

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    createUserCount++;
    final _FakeFirebaseUser user = _FakeFirebaseUser(
      uid: 'fb_uid_created_$createUserCount',
      isAnonymous: false,
      email: email,
    );
    currentUserOverride = user;
    _authController.add(user);
    return _FakeUserCredential(user);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signInEmailCount++;
    final _FakeFirebaseUser user = _FakeFirebaseUser(
      uid: currentUserOverride?.uid ?? 'fb_uid_signin_$signInEmailCount',
      isAnonymous: false,
      email: email,
    );
    currentUserOverride = user;
    _authController.add(user);
    return _FakeUserCredential(user);
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    currentUserOverride = null;
    _authController.add(null);
  }

  Future<void> dispose() async {
    await _authController.close();
  }
}
