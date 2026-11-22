# 🗺️ CODE_MAP.MD — Techniczna Mapa Architektury Projektu `nauka_jazdy`

> **INSTRUKCJA DLA AGENTA (TRYB SNAJPERA):**
> Przeczytaj ten plik NA SAMYM POCZĄTKU przed edycją kodu. NIE skanuj całego repozytorium za pomocą `find` / `grep`, jeśli ścieżka i klasa znajdują się poniżej. Po ukończeniu każdego zadania z `queue.md` dopisz nowe pliki/klasy w 1 zwięzłej linijce do odpowiedniej sekcji tego pliku.

---

## 1. Architektura, Stos Technologiczny i Główne Providery

* **Framework & SDK:** Flutter (Dart `^3.6.0-127.0.dev`), iOS (StoreKit 2), Android (Google Play Billing), Web (Laptopy 16:9 / OSK).
* **Zarządzanie stanem:** `flutter_riverpod: ^3.5.0` (`NotifierProvider`, `Provider`) + zsynchronizowane singletony serwisów (`ChangeNotifier` / `ValueNotifier`) z trwałością w `SharedPreferences`.
* **Nawigacja:** `go_router: ^18.1.4` (`appRouterProvider` w `lib/core/router/app_router.dart`) z `StatefulShellRoute.indexedStack` (5 głównych zakładek: `/dashboard`, `/learn`, `/exam`, `/saved`, `/profile`).
* **Lokalizacja (4 języki: `PL`, `EN`, `DE`, `UA`):**
  * Klasa statyczna `T.t(String key, {int? langIndex, Map<String, String>? params})` w `lib/tlumaczenia.dart` delegująca do `AppLocalizations` (`lib/core/localization/app_localizations.dart`) oraz 16 słowników domenowych w `lib/core/localization/dictionaries/*_l10n.dart`.
  * Enum `AppLanguage { pl(0), en(1), de(2), uk(3) }` oraz `LicenseCategory { b(0, 'B'), a(1, 'A'), c(2, 'C'), d(3, 'D'), t(4, 'T') }` w `lib/core/providers/app_settings_models.dart`.
* **Główne Providery i Singletony:**
  * `sharedPreferencesProvider` (`Provider<SharedPreferences?>`) — inicjalizowany w `main.dart`.
  * `appSettingsProvider` (`NotifierProvider<AppSettingsNotifier, AppSettingsState>`) — język, kategoria prawa jazdy (`A/B/C/D/T`), motyw (`ThemeMode`), dźwięki, wibracje, powiadomienia, dostępność (skala tekstu, wysoki kontrast, redukcja animacji, lektor TTS, data egzaminu).
  * `subscriptionProvider` (`NotifierProvider<SubscriptionNotifier, SubscriptionState>`) & `SubscriptionService.instance` (`lib/features/paywall/services/subscription_service.dart`) — obsługa Freemium/PRO (`prawko_pro_monthly` 7,99 zł, `prawko_pro_quarterly` 19,99 zł, `prawko_pro_lifetime` 29,99 zł), StoreKit 2 + Google Play Billing (`StoreKitRevenueCatGatewayAdapter`), synchronizacja wygasania `syncEntitlementsFromStore()`.
  * `QuestionRepository.instance` (`lib/data/repositories/question_repository.dart`) — in-memory cache O(1) dla `3549` pytań z `assets/DANE1.csv` oraz 22 działów z `assets/pogrupowaneBazy/1..22.csv`.
  * `ProgressRepository.instance` (`lib/data/repositories/progress_repository.dart`) — postępy pytań (`QuestionStatus`: `unseen`, `correct`, `wrong`), licznik błędów, powtórki SM-2, ulubione.
  * `ExamHistoryRepository.instance` (`lib/data/repositories/exam_history_repository.dart`) — zapis ukończonych symulacji egzaminów państwowych WORD (`ExamAttemptModel`).
  * `RoadSignRepository.instance` (`lib/data/repositories/road_sign_repository.dart`) — wczytuje `359` znaków drogowych z `assets/road_signs_pl.json`.
  * `DrivingLessonsRepository.instance` (`lib/features/practical/repositories/driving_lessons_repository.dart`) — dziennik 30 godzin jazd praktycznych kursanta.

---

## 2. Drzewo Plików Projektu i Odpowiedzialność Modułów

### `lib/` (Rdzeń i Punkt Wejścia)
* `lib/main.dart` — inicjalizacja usług (`SharedPreferences`, `DataMigrationService`, `SubscriptionService`, `OfflineMediaManager`, `ConnectivityService`, `NotificationService`, `QuickActionsService`), `MyApp` z `WidgetsBindingObserver`.
* `lib/tlumaczenia.dart` — fasada tłumaczeń `T.t(...)` kompatybilna z całym UI.
* `lib/kategorie.dart` — widok 22 działów tematycznych (`Kategorie`, `dashboardThematicCategories`) z bramkami Freemium/PRO (działy 1–3 darmowe, 4–22 po 5 pytań próbnych lub pełny dostęp PRO).
* Legacy/Wrappery kompatybilności: `lib/mainPage.dart`, `lib/testy.dart`, `lib/listyTestow.dart`, `lib/question.dart`, `lib/testQuestion.dart`, `lib/gratulacje.dart`, `lib/zapisanePyt.dart`, `lib/znakiDrogowe.dart`, `lib/lista_znakow.dart`, `lib/progresBar.dart`.

### `lib/core/` (Infrastruktura, Motyw, Lokalizacja, Usługi)
* `lib/core/platform/platform_env.dart` (`platform_env_io.dart`, `platform_env_web.dart`), `platform_io.dart` & `test/core/platform_env_test.dart` — wieloplatformowa fasada `PlatformEnv` i adapter `dart:io`/Web bez bezpośrednich importów `dart:io` w `lib/`.
* `lib/core/providers/app_settings_models.dart` — `AppLanguage`, `LicenseCategory`, `AppSettingsState`.
* `lib/core/providers/app_settings_provider.dart` — `AppSettingsNotifier`, `appSettingsProvider`, `sharedPreferencesProvider`.
* `lib/core/router/app_router.dart` — konfiguracja `GoRouter` (`/onboarding`, `/dashboard`, `/learn`, `/exam`, `/saved`, `/profile`, `/paywall`, `/signs`, `/cheatsheet`, `/intersections`, `/dashboard-lights`, `/practical-exam`, `/driving-lessons`, `/statistics`, `/exam-traps`, `/flashcards`, `/question-search`, `/legal/*`).
* `lib/core/theme/app_colors.dart` — paleta `AppColors` oraz `AppColorExtension` (`context.appColors`).
* `lib/core/theme/app_typography.dart` — skala typograficzna `AppTypography` (font `Inter`).
* `lib/core/theme/app_theme.dart` — definicje `AppTheme.lightTheme` i `AppTheme.darkTheme` (Material 3).
* `lib/core/theme/adaptive_layout.dart` — breakpointy responsywne (`phone < 600`, `tablet >= 600`, `desktop >= 1024`), orientacje ekranu i siatki wielokolumnowe.
* `lib/core/localization/app_localizations.dart` & `lib/core/localization/dictionaries/*_l10n.dart` — 16 plików słowników `[PL, EN, DE, UA]`.
* `lib/core/localization/multilingual_question_explanation_service.dart` & `test/core/multilingual_question_explanation_test.dart` — `MultilingualQuestionExplanationService` (wielojęzyczny silnik wyjaśnień kodeksowych `PL/EN/DE/UA` ze znakami `road_signs_pl.json` i podstawą prawną PoRD 2026).
* `lib/core/services/app_logger.dart` — strukturalny logger zdarzeń i błędów.
* `lib/core/services/backup_service.dart` — eksport/import postępów użytkownika do JSON z sumą kontrolną SHA-256.
* `lib/core/services/connectivity_service.dart` — monitor stanu połączenia sieciowego (`connectivity_plus`).
* `lib/core/services/data_migration_service.dart` — migracje schematu `SharedPreferences`.
* `lib/core/services/explanation_translator_service.dart` — pomocnik tłumaczenia wyjaśnień pytań.
* `lib/core/services/haptic_service.dart` — wibracje haptyczne respektujące ustawienia użytkownika.
* `lib/core/services/media_preloader_service.dart` — buforowanie zdjęć i wideo pytań z CDN (`https://srv75229.seohost.com.pl/`).
* `lib/core/services/notification_service.dart` — lokalne przypomnienia o nauce i serii dni (`streak`).
* `lib/core/services/offline_media_manager.dart` — pobieranie paczek mediów (zdjęć/wideo) do pamięci urządzenia dla trybu 100% Offline.
* `lib/core/services/question_report_service.dart` — zgłaszanie uwag do pytań.
* `lib/core/services/question_tts_service.dart` — synteza mowy / czytanie pytań dla dostępności.
* `lib/core/services/quick_actions_service.dart` — skróty z ikony aplikacji na ekranie głównym iOS/Android.
* `lib/core/services/review_prompt_service.dart` — wyzwalanie oceny w App Store / Google Play po udanym egzaminie.
* `lib/core/services/spaced_repetition_service.dart` — algorytm powtórek SM-2 dla trudnych pytań.

### `lib/data/` (Modele Danych, Presety i Repozytoria)
* `lib/data/models/question_model.dart` — `QuestionModel` (ID, oficjalny numer, treść i odpowiedzi w 4 językach, `MediaType`, punkty `1/2/3`, kategorie `A/B/C/D/T`, dział tematyczny, `explanation`).
* `lib/data/models/road_sign_model.dart` — `RoadSignModel` (z polami Czerwonej Księgi: `officialAssetPath`, `signShape`, `wordTrapNotePl`, `penaltyInfoPl`, `confusedWithCodes`) i `RoadSignCategory`.
* `tool/validate_road_signs_db.dart` & `test/features/signs/road_signs_database_audit_test.dart` — skrypt CLI i test audytu 359 znaków `assets/road_signs_pl.json` wg Dz.U. 2019 poz. 2310.
* `tool/fetch_official_polish_signs_svg.dart`, `assets/signs_svg/` (`manifest.json` + 359 plików `.svg`) & `test/features/signs/official_svg_assets_test.dart` — generator/pobieracz oficjalnych wektorów SVG znaków (`OfficialPolishSignSvgGenerator`, `flutter_svg`).
* `lib/data/models/user_progress_model.dart` — `QuestionProgress`, `QuestionStatus`.
* `lib/data/models/exam_attempt_model.dart` — zapis podejścia do egzaminu WORD (`score / 74`, czas, odpowiedzi).
* `lib/data/presets/word_exam_presets.dart` — zestawy egzaminacyjne WORD.
* `lib/data/repositories/question_repository.dart` — ładowanie `assets/DANE1.csv` i `assets/pogrupowaneBazy/1..22.csv`.
* `lib/data/repositories/progress_repository.dart` — zapis postępów nauki i statystyk działowych.
* `lib/data/repositories/exam_history_repository.dart` — historia egzaminów.
* `lib/data/repositories/road_sign_repository.dart` — repozytorium znaków z `assets/road_signs_pl.json`.
* `tool/audit_questions_legal_integrity.dart`, `test/data/audit_questions_scanner_test.dart` & `test/data/zero_contradictory_hints_test.dart` — skaner integralności merytorycznej i strukturalnej `3549` pytań (`QuestionsLegalIntegrityScanner`, kategorie K1–K7, 0 błędów K1/K2 po naprawie `assets/DANE1.csv` i `assets/pogrupowaneBazy/1..22.csv`).
* `test/data/legal_accuracy_2026_test.dart` — weryfikacja zgodności merytorycznej `Podpowiedz` w `assets/DANE1.csv` ze stanem prawnym PoRD 2026 i braku uciętych wyjaśnień (`< 30 znaków`).
* `tool/verify_against_ministry_catalog.dart` & `test/data/ministry_catalog_consistency_test.dart` — automatyczna walidacja krzyżowa i korekta `assets/DANE1.csv` + `assets/pogrupowaneBazy/18.csv` względem katalogu Ministerstwa (`katalog_pytania_egzminacyjne_kandydat_01072024.xlsx` / `pytaniaNaukaJazdy.xlsx`, 3549 pytań).
* `tool/rebuild_thematic_csvs.dart` & `test/data/thematic_csv_sync_test.dart` — deterministyczna przebudowa 22 plików działowych `assets/pogrupowaneBazy/1..22.csv` z oczyszczonego `assets/DANE1.csv` (usunięcie złamanych `\n`, 100% spójności 3549 pytań wg `dashboardThematicCategories`).
* `tool/complete_ukrainian_translations.dart`, `tool/data/ua_translation_cache.json` & `test/data/four_languages_100_percent_coverage_test.dart` — uzupełnienie brakujących 1497 tłumaczeń `[UA]` (`TrafficTermEntry`, `kTrafficTerminologyDictionary`, 100% pokrycia `PL/EN/DE/UA` dla 3549 pytań w `DANE1.csv` i `1..22.csv`).

### `lib/features/` (Moduły Funkcjonalne)
* **Dashboard (`lib/features/dashboard/`):**
  * `dashboard_screen.dart` — ekran główny Bento (postęp kategorii, licznik do egzaminu, szybki egzamin WORD, skróty do Znaków, Pod Maską, Kompendium, Pułapek, Fiszek + baner prawny z klikalnym linkiem `https://www.gov.pl/web/infrastruktura`).
  * `widgets/desktop_bento_dashboard.dart` & `test/features/dashboard/desktop_dashboard_bento_test.dart` — desktopowa siatka Bento 16:9 (`DesktopBentoDashboard`, `DashboardOskPassData`, `MobileOskCourseBanner`) dla ekranów `>= 1024 px` (2/3 Hero + 1/3 Przepustka do Auta + 3 kolumny dolne).
* **AI Instruktor (`lib/features/ai_instructor/`):**
  * `ai_instructor_sheet.dart` — dolny arkusz czatu i wyjaśnień *„✨ Zapytaj AI Instruktora”*.
  * `models/ai_instructor_models.dart`, `widgets/ask_ai_instructor_button.dart`.
  * `services/ai_instructor_service.dart`, `services/offline_word_knowledge.dart` & `test/features/ai_instructor/offline_word_knowledge_audit_test.dart` — hybrydowy silnik AI (Gemini API + `OfflineRuleBasedAiInstructorService` z 4-krokową strukturą PoRD 2026, `QuestionSignLinkerService` i `LegalArticleCitationResolver`, audyt 25 podchwytliwych pytań).
* **Egzamin Państwowy WORD (`lib/features/exam/`):**
  * `exam_hub_screen.dart` — centrum startowe egzaminów (losowy egzamin WORD 32 pytania, zestawy predefiniowane, historia).
  * `exam_question_screen.dart` — symulator egzaminu państwowego 1:1 (20 pytań podstawowych TAK/NIE: 20s na przeczytanie + 15s na odpowiedź; 12 pytań specjalistycznych A/B/C: 50s na odpowiedź; max 74 pkt, próg zdania 68 pkt).
  * `widgets/desktop_word_exam_station_layout.dart` & `test/features/exam/desktop_word_exam_station_test.dart` — stanowisko egzaminacyjne WORD 1:1 na laptopy `>= 1024 px` (`DesktopWordExamStationLayout`: górny pasek statusu, układ 64%/36% 16:9 bez przewijania, AI Instruktor i `RelatedRoadSignsStrip`).
  * `widgets/exam_keyboard_shortcuts_controller.dart` & `test/features/exam/exam_keyboard_shortcuts_test.dart` — obsługa fizycznej klawiatury (`ExamKeyboardShortcutsController`, `ExamKeyboardListener`, `KeyboardShortcutKeyBadge`) dla egzaminu WORD i trybu nauki (`T/1/←`, `N/2/→`, `A/B/C`, `Space/Enter` z debounce `350 ms`, `I`, `R`).
  * `exam_results_screen.dart` — podsumowanie wyniku `XX / 74 pkt`, przegląd wszystkich 32 pytań z wyjaśnieniami i udostępnianiem karty wyniku (`widgets/shareable_result_card.dart`).
  * `exam_history_screen.dart`, `screens/exam_center_screen.dart`, `services/word_exam_generator.dart`, `services/exam_media_preloader_service.dart` (`ExamMediaPreloaderService`, `ExamMediaWebController`, `ExamMediaWebLoadState` + `test/features/exam/exam_media_preloader_test.dart`), `widgets/word_exam_offline_guard.dart`.
* **Nauka, Pułapki i Fiszki (`lib/features/learning/`):**
  * `question_screen.dart` — główny ekran nauki pytań z natychmiastową weryfikacją odpowiedzi, wyjaśnieniem, przyciskiem AI Instruktora i limitem 5 darmowych pytań w działach PRO `4..22`.
  * `exam_traps_screen.dart` & `test/features/learning/exam_traps_curated_audit_test.dart` — moduł *„Top 100 Pułapek Egzaminacyjnych WORD”* (8 kategorii `WordTrapCategory`, pytania 3 i 2 pkt, licznik „Opanowane Pułapki: X / 100” zintegrowany z `OskCourseRoadmapScreen` via `countMasteredTop100Traps` oraz `ExamTrap32ChallengeScreen`).
  * `flashcards_screen.dart` — szybkie fiszki egzaminacyjne.
  * `question_search_screen.dart` — wyszukiwarka pytań z bazy.
  * `session_summary_screen.dart` — podsumowanie sesji nauki działu.
* **Znaki Drogowe (`lib/features/signs/`):**
  * `road_signs_home_screen.dart`, `road_signs_list_screen.dart`, `road_sign_detail_screen.dart`, `road_sign_quiz_screen.dart`.
  * `widgets/road_sign_badge.dart` — widżet `RoadSignBadge` w architekturze 1:1 (`assets/signs_svg/` + `PolishOfficialSignCanvas`, opcjonalny `CachedNetworkImage`, modal powiększenia i wysokiego kontrastu `interactiveZoomOnTap`).
  * `widgets/polish_official_sign_canvas.dart` & `test/features/signs/polish_official_sign_canvas_test.dart` — precyzyjny silnik geometryczny `PolishOfficialSignCanvas` / `PolishOfficialSignPainter` (CustomPainter 1:1 wg Czerwonej Księgi dla 359 znaków `A..G`, `T-*`, `P-*`, `S-*`, `AT/BT`).
  * `services/road_sign_insights_service.dart` — wskazówki prawne i egzaminacyjne dla znaków.
  * `services/question_sign_linker_service.dart`, `widgets/related_road_signs_strip.dart` & `test/features/signs/question_sign_linker_test.dart` — automatyczne linkowanie i klikalny pasek znaków pod pytaniami WORD, wynikami egzaminu i w `AiInstructorSheet`.
  * `widgets/broken_priority_simulator.dart` & `test/features/signs/broken_priority_simulator_test.dart` — interaktywny symulator 2D skrzyżowań z łamanym pierwszeństwem (`BrokenPriorityIntersectionSimulator`, `BrokenPrioritySimulatorScreen`) dla znaków `D-1`, `A-7`, `B-20`, `A-5`, `T-6a..T-6d`, `C-12`.
  * `classroom_board_screen.dart` & `test/features/signs/classroom_board_screen_test.dart` — Tryb Wykładowcy OSK / Rzutnik 16:9 (`ClassroomBoardScreen`) z porównywarką 1–4 znaków, wskaźnikiem laserowym, flamastrem/strzałką, wyszukiwarką kodów z klawiatury i przełącznikiem kontrastu rzutnika.
  * `models/twin_signs_catalog.dart`, `widgets/twin_signs_duel_view.dart` & `test/features/signs/twin_signs_duel_test.dart` — moduł „Bliźniacze Znaki WORD (25 Par)” (`wordTwinSignsCatalog`, `TwinSignsDuelView`, `RoadSignQuizMode.twinSigns`) z tabelą różnic i pojedynkiem 8 s.
* **Kompendium Wiedzy (`lib/features/knowledge/`, `lib/features/compendium/`):**
  * `lib/features/knowledge/services/legal_article_citation_resolver.dart` & `test/features/knowledge/legal_article_citation_resolver_test.dart` — automatyczny resolver podstawy prawnej PoRD 2026 i Rozporządzenia ZSD (`LegalArticleCitationResolver`, `LegalCitation`, `LegalBasisPill` w `ExamExplanationCard` i `AiInstructorSheet`).
  * `lib/features/compendium/presentation/osk_penalty_recidivism_simulator_screen.dart` & `test/features/compendium/osk_penalty_recidivism_simulator_test.dart` — Symulator Punktów Karnych, Mandatów i Recydywy Drogowej 2026 (`OskPenaltyRecidivismSimulatorScreen`, trasa `/compendium/penalty-simulator`, kalkulator prędkości 2x, alert >50 km/h i koszyk młodego kierowcy 20 pkt).
  * `highway_code_cheatsheet_screen.dart`, `models/highway_code_cheatsheet_model.dart` & `test/features/knowledge/highway_code_legal_audit_test.dart` — ściąga PoRD 2026 (8 profili prędkości, trójkąt Art. 50, zakazy Art. 49, alkohol, badania 3-2-1, punkty 20/24 i taryfikator).
  * `intersections_guide_screen.dart`, `models/intersection_lesson_model.dart`, `widgets/intersection_diagram_painter.dart` — przewodnik po skrzyżowaniach i pierwszeństwie.
  * `dashboard_lights_screen.dart`, `models/dashboard_light_model.dart`, `widgets/dashboard_light_icon.dart` — kontrolki deski rozdzielczej.
* **Część Praktyczna (`lib/features/practical/`):**
  * `practical_exam_screen.dart`, `models/practical_exam_model.dart`, `widgets/engine_bay_interactive_diagram.dart` — moduł *„Pod maską i światła”* (Zadanie 1 na placu manewrowym WORD).
  * `presentation/osk_maneuvering_yard_simulator_screen.dart` & `test/features/practical/osk_maneuvering_yard_simulator_test.dart` — Interaktywny Symulator Placu Manewrowego WORD (`OskManeuveringYardSimulatorScreen`, trasa `/osk/yard-simulator`: losowanie 5-min, 5 kroków przygotowania, Łuk 2D z suwakiem, Górka 0,2 m i Tabela 12 błędów).
  * `presentation/osk_voice_examiner_simulator_screen.dart` & `test/features/practical/osk_voice_examiner_simulator_test.dart` — AI Egzaminator Głosowy na Placu Manewrowym WORD (`OskVoiceExaminerSimulatorScreen`, trasa `/osk/voice-examiner`: TTS komenda 5-min, 1 z 5 elementów pod maską + 1 z 9 świateł zewnętrznych z pułapkami, kolejność `Fotel → Zagłówek → Lusterka → Pasy → Drzwi` i werdykt WORD).
  * `models/osk_dashboard_warning_light.dart`, `widgets/osk_dashboard_warning_light_painter.dart`, `presentation/osk_dashboard_warning_lights_simulator_screen.dart` & `test/features/practical/osk_dashboard_warning_lights_test.dart` — Wirtualny Kokpit WORD — Symulator 32 Kontrolek (`OskDashboardWarningLightsSimulatorScreen`, trasa `/osk/dashboard-lights`, `OskDashboardWarningLightPainter`: 10 czerwonych, 14 żółtych, 8 zielonych/niebieskich, Tryb Eksploracji + Szybki Egzamin 10 pytań).
  * `presentation/osk_word_exam_cars_guide_screen.dart` & `test/features/practical/osk_word_exam_cars_guide_test.dart` — Atlas Samochodów Egzaminacyjnych WORD w Polsce (`OskWordExamCarsGuideScreen`, trasa `/osk/word-cars`: 5 modeli aut, miasta WORD, komora silnika 1:1 z kolorami korków, 9 świateł zewnętrznych, maska/zatrzask, sprzęgło/bieg `R` i wymiary na łuku).
  * `driving_lessons_tracker_screen.dart`, `models/driving_lesson_entry.dart`, `repositories/driving_lessons_repository.dart` — dziennik 30h jazd praktycznych.
  * `models/osk_practical_skills_checklist.dart`, `services/osk_practical_lessons_checklist_service.dart`, `widgets/osk_practical_skills_checklist_card.dart` & `test/features/practical/osk_practical_skills_checklist_test.dart` — Karta Opanowania 20 Obowiązkowych Zadań Egzaminacyjnych WORD (0..3, gotowość %, lista manewrów do przećwiczenia) zintegrowana z Dziennikiem Jazd, `OskStudentTrainingCardScreen` i `OskAdminStudentDetailDrawer`.
* **Centrum Powtórek (`lib/features/saved/`):**
  * `review_center_screen.dart` — zakładka Powtórki (Inteligentne powtórki SM-2, Moje Błędy, Zapisane/Ulubione, Wskazówki).
* **Paywall & Subskrypcje (`lib/features/paywall/`):**
  * `paywall_screen.dart` (oraz re-eksport `presentation/paywall_screen.dart`) — ekran *Nauka Jazdy PRO* z 3 planami, tabelą porównawczą Free vs PRO i stopką zgodności App Store / Google Play.
  * `constants/iap_products.dart` — ID produktów IAP (`prawko_pro_monthly`, `prawko_pro_quarterly`, `prawko_pro_lifetime`).
  * `services/subscription_service.dart` & `test/features/paywall/osk_voucher_entitlement_test.dart` — `SubscriptionService`, `SubscriptionNotifier`, `EntitlementSource` (`storeIap`, `oskSchoolVoucher`, `developerSimulation`), `StoreKitRevenueCatGatewayAdapter`, `SubscriptionPaywallTriggers`.
* **Profil, Statystyki, Gamifikacja i Dokumenty Prawne (`lib/features/profile/`):**
  * `presentation/profile_screen.dart` — ustawienia kategorii, języka, motywu, dźwięków, powiadomień, trybu offline, kopii zapasowej i dokumentów prawnych.
  * `statistics_screen.dart`, `services/readiness_calculator.dart`, `gamification_service.dart`, `widgets/gamification_widgets.dart`, `widgets/offline_media_panel.dart`, `widgets/backup_restore_card.dart`.
  * `legal/privacy_policy_screen.dart`, `legal/terms_of_use_screen.dart`, `legal/data_sources_disclaimer_screen.dart`, `legal/legal_document_scaffold.dart`, `legal/legal_screens.dart`.
* **Onboarding (`lib/features/onboarding/`):**
  * `onboarding_screen.dart` — konfiguracja języka, kategorii prawa jazdy i daty egzaminu przy pierwszym uruchomieniu.
* **Stanowisko Biura OSK (`lib/features/osk/`):**
  * `presentation/kiosk_exam_station_screen.dart`, `data/kiosk_exam_registry_store.dart` & `test/features/osk/kiosk_exam_station_test.dart` — Tryb Kiosk (`KioskExamStationScreen`, `KioskExamRegistryStore`, trasa `/osk/kiosk`) z blokadą PIN instruktora, rejestrem egzaminów wewnętrznych i generatorem protokołów A4.
  * `models/osk_course_models.dart`, `repositories/osk_course_repository.dart` & `test/features/osk/osk_course_repository_test.dart` — 30-godzinny Kurs Teoretyczny OSK (`OskCourseCurriculumModel`, `OskModule`, `OskLessonSlide`, `OskStudentCourseProgress`, `OskCourseRepository`, `oskCourseProgressProvider`) z sekwencyjnym odblokowywaniem modułów `1..15`, zapisem `SharedPreferences` i warunkiem „Przepustki do Auta”.
  * `data/osk_curriculum_part1_data.dart` & `test/features/osk/osk_curriculum_part1_test.dart` — kompletna baza merytoryczna Modułów 01–08 (`OskCurriculumPart1Data.modules`, 16h lekcyjnych, po 6 slajdów PoRD 2026 z kodami SVG i pułapkami WORD).
  * `data/osk_curriculum_part2_data.dart`, `data/osk_course_curriculum_catalog.dart` & `test/features/osk/osk_curriculum_complete_test.dart` — baza Modułów 09–15 (`OskCurriculumPart2Data.modules`, 14h lekcyjnych) oraz pełny katalog `OskCourseCurriculumCatalog.allModules` (15 modułów = 30h / 1350 min, 99 slajdów).
  * `services/osk_study_timer_service.dart` & `test/features/osk/osk_study_timer_service_test.dart` — silnik nadzoru czasu nauki OSK art. 23 (`OskStudyTimerService`, `OskStudyTimerState`, `oskStudyTimerServiceProvider`) z blokadą przeklikania slajdów, pauzą po `90 s` bezczynności lub w tle (`paused`/`hidden`) i wstrzykiwalnym `tick(Duration)`.
  * `presentation/osk_lecture_player_screen.dart` & `test/features/osk/osk_lecture_player_screen_test.dart` — odtwarzacz e-wykładów OSK (`OskLecturePlayerScreen`) dla desktopu 16:9 i mobile ze znakami SVG 1:1 (`RoadSignBadge`), lektorem TTS (`QuestionTtsService`), AI Instruktorem (`AiInstructorSheet`), zegarem `OskStudyTimerService` i skrótami `ArrowLeft`/`ArrowRight`.
  * `presentation/osk_module_checkpoint_quiz_screen.dart` & `test/features/osk/osk_module_checkpoint_quiz_test.dart` — test kontrolny modułu OSK (`OskModuleCheckpointQuizScreen`, `OskCheckpointQuizSelector`, `OskCheckpointAnswerRecord`) losujący 10 pytań priorytetowych z działów modułu, z obsługą klawiatury, AI Instruktorem, `RelatedRoadSignsStrip` i progiem zaliczenia 80% odblokowującym kolejny moduł.
  * `presentation/osk_course_roadmap_screen.dart` & `test/features/osk/osk_course_roadmap_screen_test.dart` — główny ekran ścieżki „Twój Kurs OSK – Przepustka do Auta” (`OskCourseRoadmapScreen`, trasa `/osk/course`) z kartą statusu dopuszczenia do jazd, edycją danych kursanta/kodu OSK, podglądem protokołu i 4-etapowym lejkiem (15 modułów, Top 100 Pułapek, Błędy, Egzamin Wewnętrzny).
  * `services/osk_internal_exam_service.dart`, `presentation/osk_internal_exam_screen.dart` & `test/features/osk/osk_internal_exam_test.dart` — silnik i ekran Oficjalnego Egzaminu Wewnętrznego OSK (`OskInternalExamService`, `OskInternalExamScreen`) z odblokowaniem po 15 modułach lub PIN-em instruktora, rygorem WORD 68/74 pkt bez podpowiedzi/AI i zapisem 32 pytań w `OskCourseRepository`.
  * `services/osk_exam_integrity_guard_service.dart` & `test/features/osk/osk_exam_integrity_guard_test.dart` — Strażnik Rzetelności Egzaminu Wewnętrznego OSK (`OskExamIntegrityGuardService`, `OskIntegrityViolationEvent`) wykrywający utratę fokusu/zmianę `AppLifecycleState` i skróty kopiowania, przerywający egzamin w trybie rygorystycznym (`>= 3`) i raportujący wskaźnik samodzielności w protokole A4.
  * `services/osk_exam_protocol_generator.dart`, `presentation/osk_exam_protocol_screen.dart` & `test/features/osk/osk_exam_protocol_test.dart` — generator Oficjalnego Protokołu Egzaminu Wewnętrznego A4 (5 sekcji, tabela 32 pytań, SHA-256, eksport HTML/SharePlus) i Raportu Diagnostycznego AI dla Instruktora (`OskExamProtocolGenerator`, `OskExamProtocolScreen`, trasa `/osk/protocol`).
  * `services/osk_cloud_auth_service.dart`, `services/osk_cloud_sync_service.dart` & `test/features/osk/osk_cloud_sync_merger_test.dart` — konta B2C/B2B2C (`OskCloudAuthService`, kod OSK/e-mail+PIN/6-cyfrowe parowanie), bezstratne scalanie CRDT (`OskProgressMerger`) i adaptery chmurowe (`RestJsonOskCloudBackendAdapter` z `pendingSyncQueue`, `LocalSharedStorageOskCloudAdapter`).
  * `services/osk_voucher_service.dart`, `presentation/osk_voucher_redeem_sheet.dart` & `test/features/osk/osk_voucher_redeem_test.dart` — silnik kryptograficznych voucherów OSK (`OskVoucherService`, `OSK-<SZKOŁA>-<KAT><DNI>-<HMAC>` i `OSK-2026-XXXX`) oraz formularz aktywacji PRO + kategorii (`OskVoucherRedeemSheet`) z wejściem z Onboarding, Dashboard/Sidebar, Paywall i Profilu.
  * `models/osk_school_branding_model.dart`, `widgets/osk_school_header_banner.dart` & `test/features/osk/osk_school_branding_test.dart` — system Co-Brandingu / White-Label OSK (`OskSchoolBrandingModel`, `OskSchoolBrandingRegistry`, `OskSchoolHeaderBanner`, `OskSchoolContactDialog`, `OskSchoolBrandingEditorDialog`) zintegrowany z `DashboardScreen`, `DesktopSidebar`, `OskCourseRoadmapScreen` i voucherami OSK.
  * `services/osk_cross_device_pairing_service.dart`, `services/osk_gzip_codec.dart`, `services/osk_qr_matrix.dart`, `presentation/osk_device_sync_screen.dart` & `test/features/osk/osk_cross_device_pairing_test.dart` — błyskawiczne parowanie Telefon ↔ Laptop (`OskCrossDevicePairingService`, tokeny `OSK-SYNC-...` gzip+base64url+SHA-256, wektorowy `OskQrCodePainter`, CRDT merge przez `OskProgressMerger` i `OskDeviceSyncScreen` na `/osk/device-sync`).
  * `services/osk_foreign_student_bilingual_helper.dart`, `presentation/osk_legal_glossary_screen.dart` & `test/features/osk/osk_foreign_student_glossary_test.dart` — wielojęzyczny tryb szkolenia obcokrajowców `PL ↔ UA/EN/DE` (`OskForeignStudentBilingualHelper`, słownik 100 pojęć/komend WORD `OskLegalGlossaryScreen` na `/osk/glossary`, przełącznik dwujęzyczny i polski TTS w `OskLecturePlayerScreen`).
  * `presentation/osk_student_training_card_screen.dart` & `test/features/osk/osk_student_training_card_test.dart` — Elektroniczna Karta Przeprowadzonych Zajęć Teoretycznych i Praktycznych OSK (`OskStudentTrainingCardScreen`, trasa `/osk/training-card`, 15 modułów 30h teorii, pierwsza pomoc RKO 30:2 4h, integracja 30h jazd z `DrivingLessonsRepository`, egzamin wewnętrzny i eksport HTML A4).
  * `presentation/osk_car_pass_qr_screen.dart` & `test/features/osk/osk_car_pass_qr_screen_test.dart` — Cyfrowa „Przepustka do Auta” (`OskCarPassQrScreen`, trasa `/osk/car-pass`) z animowanym hologramem, zegarem czasu rzeczywistego, tarczą statusu, kodem QR, 8-znakowym hashem SHA-256 i 3 wskazówkami AI dla instruktora.
  * `services/osk_instructor_assignments_service.dart`, `widgets/osk_assigned_homework_card.dart`, `presentation/osk_homework_practice_screen.dart` & `test/features/osk/osk_instructor_assignments_test.dart` — System Zdalnych Zadań Domowych od Instruktora (`OskInstructorAssignmentsService`, 5 szablonów + dowolny dział, `OskAssignedHomeworkCard`, `showOskAssignHomeworkDialog`, `OskHomeworkPracticeScreen`) zintegrowany z `DashboardScreen`, `OskCourseRoadmapScreen` i Panelem Instruktora.
  * `presentation/osk_first_aid_interactive_trainer_screen.dart` & `test/features/osk/osk_first_aid_interactive_trainer_test.dart` — Interaktywny Trener Pierwszej Pomocy Przedmedycznej (`OskFirstAidInteractiveTrainerScreen`, trasa `/osk/first-aid`, metronom RKO 30:2 w tempie 110 BPM z 2 oddechami ratowniczymi oraz symulator 5 scenariuszy wypadku drogowego).
  * `data/osk_intersection_lab_catalog.dart`, `presentation/osk_interactive_intersection_lab_screen.dart` & `test/features/osk/osk_interactive_intersection_lab_test.dart` — Interaktywne Laboratorium 30 Skrzyżowań WORD 2D (`OskInteractiveIntersectionLabScreen`, trasa `/osk/intersection-lab`, 5 poziomów PoRD 2026 z klikalną kolejnością `1→2→3→4`, animacją kolizji i AI Instruktorem).
  * `presentation/osk_braking_distance_physics_lab_screen.dart` & `test/features/osk/osk_braking_distance_physics_lab_test.dart` — Symulator Fizyki Drogi Zatrzymania (`OskBrakingDistancePhysicsLabScreen` / `OskBrakingDistancePhysicsLab`, `OskBrakingPhysicsCalculator`, trasa `/osk/braking-lab`: $s_r = v \cdot t_r$, $s_h = v^2/(2g\mu)$, przejścia `30/50/100 m`, prędkość uderzenia i porównanie 4 nawierzchni).
  * `services/osk_ai_adaptive_study_planner_service.dart`, `widgets/osk_daily_study_plan_card.dart` & `test/features/osk/osk_ai_adaptive_study_planner_test.dart` — Adaptacyjny Planer Nauki AI „Zdaję za X dni” (`OskAiAdaptiveStudyPlannerService`, `OskDailyStudyPlanCard`, 3 zadania 20–35 min, Tryb Ratunkowy 72h <= 3 dni) na `OskCourseRoadmapScreen` i `DashboardScreen`.
  * `services/osk_ai_mistake_clinic_service.dart`, `presentation/osk_ai_mistake_clinic_screen.dart` & `test/features/osk/osk_ai_mistake_clinic_test.dart` — Klinika Błędów AI (`OskAiMistakeClinicService`, `OskAiMistakeClinicScreen`, trasa `/osk/mistake-clinic`: diagnoza luk wiedzy z `ProgressRepository`, 3-min Terapia Naprawcza z 2-zdaniową zasadą, SVG `RoadSignBadge`, 5 pytaniami i odznaką `+4 pkt WORD`).
  * `presentation/specialist/osk_motorcycle_specialist_module_screen.dart` & `test/features/osk/osk_motorcycle_specialist_module_test.dart` — Specjalistyczny Moduł Motocyklowy `Kat. A / A1 / A2 / AM` (`OskMotorcycleSpecialistModuleScreen`, trasa `/osk/motorcycle`: kalkulator uprawnień i limitu dławienia A2, kontrola WORD łańcucha 20–30 mm i 5 m do tyłu, schematy 2D placu, fizyka przeciwskrętu i hamowania 70–80%/20–30% oraz trening pytań Kat. A).
  * `presentation/specialist/osk_professional_truck_bus_module_screen.dart` & `test/features/osk/osk_professional_truck_bus_module_test.dart` — Specjalistyczny Moduł Zawodowy `Kat. C / C+E / D` (`OskProfessionalTruckBusModuleScreen`, `TachographWe561Calculator`, trasa `/osk/truck-bus`: symulator Tachografu WE 561/2006 `4,5h->45min`/`15+30`, `9h/10h`, `56h/90h`, odpoczynki `11h`/`3+9`/`9h`/`45h`/`24h`, wymiary pojazdów, sprzęganie z klinami i trening `Kat. C/D`).
  * `presentation/specialist/osk_tractor_trailer_module_screen.dart` & `test/features/osk/osk_tractor_trailer_module_test.dart` — Specjalistyczny Moduł `Kat. T` oraz Przyczep `B+E` (`OskTractorTrailerModuleScreen`, `TractorTrailerRulesCalculator`, trasa `/osk/tractor-trailer`: wiek 16 lat, limity 30/25 km/h, zakaz D-9/D-7, tablica wyróżniająca, spięte pedały hamulca, zestaw 22 m, drużyna robocza i trening `Kat. T`).
  * `services/osk_driving_schedule_booking_service.dart`, `presentation/osk_student_booking_screen.dart` & `test/features/osk/osk_driving_schedule_booking_test.dart` — System Grafikowania i Rezerwacji Jazd Praktycznych OSK (`OskDrivingScheduleBookingService`, `OskStudentBookingScreen`, trasa `/osk/booking`: bramka Przepustki do Auta 68/74 pkt + wyjątek instruktora, kalendarz tygodniowy 5 okienek 2h, pula 30h i odwołanie >= 24h).
  * `services/osk_school_announcements_service.dart`, `widgets/osk_school_announcement_banner.dart`, `lib/features/osk_admin/presentation/views/osk_admin_announcements_view.dart` & `test/features/osk/osk_school_announcements_test.dart` — Tablica Ogłoszeń i Komunikatów OSK (`OskSchoolAnnouncementsService`, `OskSchoolAnnouncementBanner`, `OskAdminAnnouncementsView`: 4 typy komunikatów, targetowanie na grupę, przycisk potwierdzenia odczytu i licznik potwierdzeń w Panelu OSK).
  * `services/osk_school_referral_service.dart`, `widgets/osk_school_review_booster_card.dart` & `test/features/osk/osk_school_referral_booster_test.dart` — Generator Opinii 5★ Google Maps i Poleceń OSK (`OskSchoolReferralService`, `OskSchoolReviewBoosterCard`, pola `googleMapsReviewUrl`/`referralBonusText` w `OskSchoolBrandingModel`, statystyki kliknięć i poleceń w `OskAdminPortalScreen`).
  * `presentation/osk_pkk_formalities_guide_screen.dart` & `test/features/osk/osk_pkk_formalities_guide_test.dart` — Interaktywny Przewodnik Formalności PKK 2026 (`OskPkkFormalitiesGuideScreen`, `OskPkkFormalitiesCatalog`, trasa `/osk/pkk-guide`: 7 kroków od lekarza 200 zł i zdjęcia 35×45 mm przez numer PKK 0 zł, synchronizację z `OskCourseRoadmapScreen`/`DrivingLessonsRepository`, egzamin WORD, po mObywatela i 100,50 zł z zapisem `SharedPreferences` i FAQ).
* **Panel Administracyjny OSK (`lib/features/osk_admin/`):**
  * `presentation/osk_admin_portal_screen.dart`, `services/osk_admin_state_service.dart` & `test/features/osk_admin/osk_admin_portal_screen_test.dart` — Panel Administracyjny OSK 16:9 (`OskAdminPortalScreen` pod `/osk-admin`, `OskInstructorAuthController`, `OskAdminStateService`) z logowaniem kodem+PIN, trybem 1-Click Live Demo (25 kursantów), 6 kartami KPI i 6 zakładkami roboczymi.
  * `presentation/views/osk_admin_students_roster_view.dart` & `test/features/osk_admin/osk_admin_students_roster_test.dart` — Centrum Dowodzenia Kursantami OSK (`OskAdminStudentsRosterView`, `OskRosterQuickFilter`, `OskRosterSortColumn`, `OskAdminNewStudentInput`) z 6 filtrami pigułkowymi, wyszukiwarką PKK/kodu/grupy, sortowaniem kolumn, szybkimi akcjami i formularzem dodawania kursanta.
  * `presentation/widgets/osk_admin_student_detail_drawer.dart` & `test/features/osk_admin/osk_admin_student_detail_test.dart` — Karta Rentgena Wiedzy Kursanta (`OskAdminStudentDetailDrawer`, `showOskAdminStudentDetailDrawer`) z podsumowaniem PKK, raportem AI przed jazdą w mieście, wykazem 15 modułów, historią egzaminów wewnętrznych A4 i 4 akcjami instruktora.
  * `presentation/views/osk_admin_voucher_generator_view.dart` & `test/features/osk_admin/osk_admin_voucher_generator_test.dart` — Generator i Menedżer Pakietów Kodów OSK (`OskAdminVoucherGeneratorView`, `OskAdminVoucherRecord`, `OskAdminVoucherStatus`, `OskVoucherService.generateBatchVoucherCode`) z kreacją paczek `1..100` szt., filtrami statusu, kopiowaniem wiadomości SMS/WhatsApp, eksportem CSV i podglądem kart A4 z QR.
  * `services/osk_voucher_print_sheet_generator.dart`, `presentation/views/osk_voucher_print_preview_screen.dart` & `test/features/osk_admin/osk_voucher_print_sheet_test.dart` — Generator arkuszy A4 (2×4 = 8 kart/str. z liniami cięcia `✂`, Co-Brandingiem OSK, wektorowym QR `OskQrCodePainter`/SVG i 3 krokami) oraz ekran podglądu/druku HTML/SVG (`OskVoucherPrintSheetGenerator`, `OskVoucherPrintPreviewScreen`, `OskVoucherStarterCardWidget`).
  * `presentation/views/osk_admin_pass_rate_analytics_view.dart` & `test/features/osk_admin/osk_admin_pass_rate_analytics_test.dart` — Analityka Zdawalności OSK & Mapa Cieplna Błędów Kursantów (`OskAdminPassRateAnalyticsView`, `SchoolWeaknessHeatmap` 22 działów z akcjami na Tablicę 16:9 i wysyłką pakietu powtórkowego, symulator rankingu Starostwa z bramką `68/74` / `70/74` oraz Top 10 najtrudniejszych pytań z wyjaśnieniem AI Instruktora).
  * `presentation/views/osk_admin_course_groups_view.dart` & `test/features/osk_admin/osk_admin_course_groups_test.dart` — Zarządzanie Grupami Kursowymi i Harmonogramem Wykładów 30h (`OskAdminCourseGroupsView`, `OskCourseGroupModel`, `OskGroupScheduleSession`, `OskCourseGroupScheduleGenerator` z 15 blokami po 2h, statystyką grupy, paczką kodów i wydrukiem A4 dla Starostwa).
  * `presentation/views/osk_instructor_schedule_view.dart` & `test/features/osk_admin/osk_instructor_schedule_view_test.dart` — Dzienny/Tygodniowy Grafik Instruktora (`OskInstructorScheduleView`, `OskInstructorScheduleSlot`) z wystawianiem wolnych bloków 2h, uwagami AI i elektronicznym podpisem odbytej jazdy dopisywanym do `DrivingLessonsRepository` (`X/30h`) oraz 20 zadań WORD.
  * `services/osk_starostwo_audit_export_service.dart`, `presentation/views/osk_admin_audit_docs_view.dart` & `test/features/osk_admin/osk_starostwo_audit_export_test.dart` — Eksporter Teczki Kontrolnej dla Starostwa (`OskStarostwoAuditExportService`, `OskAdminAuditDocsView`, `OskStarostwoAuditPackage`) z filtrami dat/grup, Kartą Tytułową, Zbiorczym Rejestrem (HTML/A4 + CSV) i kompletem protokołów po 32 pytania.
  * `presentation/osk_b2b_landing_page_screen.dart` & `test/features/osk_admin/osk_b2b_landing_page_test.dart` — Publiczny Landing Page B2B `/dla-szkol-jazdy` (`OskB2bLandingPageScreen`, dostępny bez logowania/onboardingu) z nawigacją OSK, podglądem 3 ekranów, 4 rozwiązaniami, kalkulatorem oszczędności i generatorem 10 darmowych kodów PRO.
  * `presentation/osk_b2b_sales_pitch_demo_screen.dart` & `test/features/osk_admin/osk_b2b_sales_pitch_demo_test.dart` — Ekran Prezentacji B2B dla Właścicieli OSK (`OskB2bSalesPitchDemoScreen` pod `/osk-b2b`, `OskB2bSavingsQuote`) z kalkulatorem oszczędności (`10..200` kursantów), tabelą porównawczą 1:1 i 3 CTA (Live Demo, 10 kodów PRO, Protokół A4 + Karty QR).
  * `presentation/widgets/osk_competitor_live_comparison_modal.dart` & `test/features/osk_admin/osk_competitor_live_comparison_test.dart` — Interaktywna Porównywarka Na Żywo (`OskCompetitorLiveComparisonModal`, `showOskCompetitorLiveComparisonModal`, `OskCompetitorComparisonCatalog`) w 5 scenariuszach OSK z przyciskami „▶ Pokaż tę funkcję na żywo” otwierającymi moduły aplikacji.
  * `presentation/views/osk_sales_proposal_generator_screen.dart` & `test/features/osk_admin/osk_sales_proposal_generator_test.dart` — Generator Spersonalizowanej Oferty Handlowej A4 z 10 Działającymi Kodami PRO (`OskSalesProposalGeneratorScreen` pod `/osk-b2b/proposal`, `OskSalesProposalGeneratorService`, `OskSalesProposalBundle`: Strona 1 list przewodni + oszczędności + Co-Branding, Strona 2 arkusz 8+2 kart startowych QR).
  * `services/osk_b2b_order_and_invoicing_service.dart`, `presentation/views/osk_b2b_order_checkout_screen.dart` & `test/features/osk_admin/osk_b2b_order_and_invoicing_test.dart` — Samoobsługowy Generator Zamówień B2B OSK (`OskB2bOrderAndInvoicingService`, `OskB2bOrderCheckoutScreen` pod `/osk-b2b/checkout`) z walidacją NIP, 4 planami (w tym 10 darmowych kodów startowych), konfiguracją `OskSchoolBrandingModel`, Proformą/Rachunkiem B2B A4 i Umową RODO art. 28 z podpisem SHA-256.
  * `services/osk_school_database_backup_service.dart` & `test/features/osk_admin/osk_school_database_backup_test.dart` — Eksport/Import/Scalanie Pełnej Bazy Szkoły Jazdy Offline `.oskbackup` (`OskSchoolDatabaseBackupService`, `OskBackupRestoreMode`) z sumą kontrolną SHA-256 i przyciskami w zakładce Ustawień `OskAdminPortalScreen`.
  * `repositories/osk_cloud_multi_tenant_repository.dart` & `test/features/osk_admin/osk_cloud_multi_tenant_isolation_test.dart` — Wielodostępne repozytorium `OskCloudMultiTenantRepository` (`OskTenantDataBundle`, `OskTenantSchoolRecord`, `OskTenantAccessDeniedException`, `oskCloudMultiTenantRepositoryProvider`) z rygorystyczną izolacją po `schoolId`, przełączaniem oddziałów w `OskAdminPortalScreen` i symetrią `SharedPreferences` + `OskCloudBackendAdapter`.
  * `test/features/osk_admin/osk_large_school_stress_test.dart` — Testy obciążeniowe i wydajnościowe SuperOSK (500 kursantów w 10 grupach i 4 językach, 500 voucherów w 3 stanach, 500 protokołów / 16 000 odpowiedzi, filtrowanie `< 50 ms`, analityka 22 działów `< 100 ms`, Teczka Starostwa i backup `.oskbackup` SHA-256).
  * `test/e2e/osk_b2b_journey_test.dart` — Kompletny test integracyjny E2E ścieżki B2B OSK na desktopie `1440x900` (Panel OSK, Co-Branding & Voucher, slajdy + quiz + egzamin wewnętrzny z klawiatury, `OskCarPassQrScreen`, `OskExamProtocolScreen` A4 i `OskAdminStudentsRosterView`).
  * `test/e2e/osk_practical_and_booking_e2e_test.dart` — Test E2E Paczki 3 na desktopie `1440x900` (Skrzyżowania 2D `D-1+T-6a`, Wirtualny Kokpit, Moduły `Kat. A/C+D/T`, Atlas Aut WORD, bramka i rezerwacja jazd, zatwierdzenie w `OskInstructorScheduleView`, Karta Zajęć i oferta A4 `OskSalesProposalGeneratorScreen`).
  * `test/release_readiness_audit_test.dart` — Finalny audyt gotowości produkcyjnej (kompletność 16 słowników PL/EN/DE/UA w `app_localizations.dart` + `signs_l10n.dart` oraz `FocusTraversalGroup` na desktopowych ekranach `1440x900`).

### `lib/shared/widgets/` (Współdzielone Komponenty UI)
* `lib/shared/layout/desktop_app_scaffold.dart` & `test/shared/layout/desktop_app_scaffold_test.dart` — responsywny szkielet desktopowy 16:9 (`DesktopAppScaffold`, `DesktopSidebar`, `DesktopNavDestination`) z lewym panelem `272 px`, co-brandingiem OSK, szybkimi przełącznikami kategorii/języka i widżetem „Status Przepustki do Auta”.
* `app_card.dart`, `app_header.dart`, `answer_buttons.dart`, `exam_media_viewer.dart`, `explanation_card.dart`, `progress_bar.dart`, `offline_status_banner.dart`, `question_accessibility_controls.dart`, `question_report_sheet.dart`, `notification_permission_dialog.dart`, `app_error_fallback.dart`.

### `assets/` (Zasoby i Bazy Danych)
* `assets/DANE1.csv` — główna baza `3549` pytań egzaminacyjnych (28 kolumn rozdzielanych średnikiem `;`).
* `assets/pogrupowaneBazy/1.csv` .. `22.csv` — pytania podzielone na 22 działy tematyczne.
* `assets/road_signs_pl.json` — baza `359` polskich znaków drogowych w 4 językach.
* Czcionki: `assets/Inter.ttf`, `assets/Inter-Italic.ttf`.

### `web/` (PWA & Desktop Web)
* `web/index.html`, `web/manifest.json` & `test/core/web_manifest_config_test.dart` — konfiguracja PWA dla sal wykładowych OSK i laptopów (`standalone`, `orientation: any`, SEO/OpenGraph, polski splash CSS `#0B1220` z kołem kierownicy i skróty PWA).
* `tool/build_osk_web_release.sh`, `OSK_WEB_DEPLOYMENT.md` & `test/core/osk_web_deployment_script_test.dart` — zautomatyzowany skrypt budowy i weryfikacji `flutter build web --release` (`build/web/`), instrukcja publikacji (Firebase Hosting / Cloudflare Pages / Netlify) i 4 bezpośrednie linki OSK.

---

## 3. Design System: Kolory, Typografia i Zasady Animacji UI

### Paleta Kolorów (`AppColors` & `context.appColors` w `lib/core/theme/app_colors.dart`)
* **Kolory marki i semantyczne:**
  * `primary`: `#2563EB` (Royal / Electric Blue), `primaryHover`: `#1D4ED8`, `primaryContainerLight`: `#DBEAFE`, `primaryContainerDark`: `#172554`.
  * `secondary`: `#0EA5E9` (Sky Blue), `secondaryDark`: `#0369A1`.
  * `success` (poprawna odpowiedź / zdany egzamin): `#10B981` (Szmaragdowa zieleń), `successSurfaceLight`: `#ECFDF5`, `successSurfaceDark`: `#064E3B`.
  * `error` (błąd / zakaz): `#EF4444` (Koralowa czerwień), `errorSurfaceLight`: `#FEF2F2`, `errorSurfaceDark`: `#2E1418`.
  * `warning` (ostrzeżenie / wskazówka): `#F59E0B` (Bursztynowy), `warningSurfaceLight`: `#FFFBEB`, `warningSurfaceDark`: `#2D220E`.
  * `proPurple`: `#8B5CF6`, `proGold`: `#F59E0B`, `proGradient`: `LinearGradient([#8B5CF6, #F59E0B])`.
* **Powierzchnie Light Mode (Slate Light):**
  * `background`: `#F8FAFC`, `card`: `#FFFFFF`, `surfaceElevated`: `#F1F5F9`, `border`: `#E2E8F0`, `borderStrong`: `#CBD5E1`, `textPrimary`: `#0F172A`, `textSecondary`: `#64748B`.
* **Powierzchnie Dark Mode (OLED Dark):**
  * `background`: `#0B0F19`, `card`: `#111827`, `surfaceElevated`: `#1F2937`, `border`: `#1E293B`, `borderStrong`: `#334155`, `textPrimary`: `#F8FAFC`, `textSecondary`: `#94A3B8`.
* **Oficjalne barwy polskich znaków drogowych (Rozporządzenie Dz.U. 2019 poz. 2310):**
  * Żółty ostrzegawczy: `#F5B800`, Czerwony obwódki/zakazu/STOP: `#D40000`, Niebieski nakazu/informacji: `#0055A5`, Zielony kierunkowy: `#007A33`, Pomarańczowy objazdowy: `#FF7F00`, Asfalt znaków poziomych: `#374151`.

### Typografia (`AppTypography` w `lib/core/theme/app_typography.dart`)
* Rodzina czcionek: **`Inter`** (`letterSpacing >= 0.0` we wszystkich stylach).
* Skala: `displayLarge` (32px, w800), `displayMedium` (28px, w700), `displaySmall` / `headlineLarge` (24px, w700), `headlineMedium` (22px, w700), `headlineSmall` (20px, w700), `titleLarge` (18px, w600), `titleMedium` (16px, w600), `titleSmall` (14px, w600), `bodyLarge` (16px, w400), `bodyMedium` (14px, w400), `bodySmall` (12px, w400), `labelLarge` (14px, w600), `labelMedium` (12px, w600), `labelSmall` (11px, w600).

### Zasady Layoutu, Promieni i Animacji UI
* **Zaokrąglenia (`BorderRadius`):** karty główne `18–22 px`, przyciski i kafelki odpowiedzi `14–16 px`, pigułki/badge `8–12 px`.
* **Animacje:** szybkie, responsywne przejścia `160–240 ms` (`Curves.easeOutCubic`), pełne poszanowanie flagi `settings.reduceMotion` (gdy `true`, czas animacji = `Duration.zero`).
* **Dostępność i Testowalność:** każdy interaktywny przycisk/ekran posiada jawny `Key('...')` oraz `Semantics`, minimalny obszar dotyku `48x48 px`, pełna obsługa klawiatury na ekranach desktopowych (`>= 1024 px`).
