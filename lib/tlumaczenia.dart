import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';

class T {
  // Indeks języka: 0 = PL, 1 = ENG, 2 = GER, 3 = UKR
  static int aktualnyJezyk = 0;

  /// Aktualizuje statyczny indeks języka na podstawie [AppLanguage] z Riverpoda.
  static void syncFromLanguage(AppLanguage language) {
    aktualnyJezyk = language.legacyIndex;
  }

  /// Zwraca aktualny język jako [AppLanguage].
  static AppLanguage get currentLanguage => AppLanguage.fromIndex(aktualnyJezyk);

  /// Reaktywnie pobiera przetłumaczony tekst z wykorzystaniem `appSettingsProvider`.
  static String watch(WidgetRef ref, String tekstPL) {
    final language = ref.watch(
      appSettingsProvider.select((state) => state.language),
    );
    syncFromLanguage(language);
    return t(tekstPL, language: language);
  }

  /// Główna funkcja tłumacząca
  static String t(String tekstPL, {AppLanguage? language}) {
    final int langIndex = language?.legacyIndex ?? aktualnyJezyk;
    if (_slownik.containsKey(tekstPL)) {
      // Zabezpieczenie przed wyjściem poza zakres tablicy (np. gdy dodasz nowy język)
      if (langIndex < 0 || langIndex >= 4) return _slownik[tekstPL]![0];
      return _slownik[tekstPL]![langIndex];
    }
    // Jeśli nie ma tłumaczenia, zwraca oryginał (polski)
    return tekstPL;
  }

  // Słownik: Klucz (PL) -> Lista [PL, ENG, GER, UKR]
  static final Map<String, List<String>> _slownik = {
    // ==========================
    // MAIN PAGE (Menu Główne)
    // ==========================
    "Nauka": ["Nauka", "Learning", "Lernen", "Навчання"],
    "Testy": ["Testy", "Tests", "Tests", "Тести"],
    "Zapisane pytania": ["Zapisane pytania", "Saved questions", "Gespeicherte Fragen", "Збережені питання"],
    "Znaki drogowe": ["Znaki drogowe", "Road signs", "Verkehrszeichen", "Дорожні знаки"],
    "Kategoria": ["Kategoria", "Category", "Kategorie", "Категорія"],
    "Język": ["Język", "Language", "Sprache", "Мова"],
    "Błąd ładowania postępu": ["Błąd ładowania postępu", "Error loading progress", "Fehler beim Laden", "Помилка завантаження"],

    // ==========================
    // KATEGORIE PRAWA JAZDY
    // ==========================
    "Znaki ostrzegawcze": ["Znaki ostrzegawcze", "Warning signs", "Gefahrenzeichen", "Попереджувальні знаки"],
    "Znaki zakazu": ["Znaki zakazu", "Prohibition signs", "Verbotszeichen", "Заборонні знаки"],
    "Znaki nakazu": ["Znaki nakazu", "Mandatory signs", "Gebotszeichen", "Наказові знаки"],
    "Znaki informacyjne": ["Znaki informacyjne", "Information signs", "Hinweiszeichen", "Інформаційні знаки"],
    "Znaki poziome": ["Znaki poziome", "Road markings", "Fahrbahnmarkierungen", "Дорожня розмітка"],
    "Sygnalizacja świetlna": ["Sygnalizacja świetlna", "Traffic lights", "Ampelanlagen", "Світлофори"],
    "Sygnały dawane przez osoby uprawnione": ["Sygnały dawane przez osoby uprawnione", "Signals by authorized persons", "Zeichen autorisierter Personen", "Сигнали регулювальника"],
    "Pierwszeństwo przejazdu": ["Pierwszeństwo przejazdu", "Right of way", "Vorfahrt", "Пріоритет проїзду"],
    "Prędkość i hamowanie": ["Prędkość i hamowanie", "Speed and braking", "Geschwindigkeit und Bremsen", "Швидкість та гальмування"],
    "Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)": ["Manewry na drodze (wyprzedzanie, omijanie, zmiana pasa, cofanie, zawracanie)", "Road maneuvers", "Fahrmanöver", "Маневри на дорозі"],
    "Zatrzymanie i postój": ["Zatrzymanie i postój", "Stopping and parking", "Halten und Parken", "Зупинка та стоянка"],
    "Zachowanie wobec pieszych i rowerzystów": ["Zachowanie wobec pieszych i rowerzystów", "Pedestrians and cyclists", "Fußgänger und Radfahrer", "Пішоходи та велосипедисти"],
    "Włączanie się do ruchu": ["Włączanie się do ruchu", "Joining traffic", "Einfahren in den Verkehr", "Виїзд на дорогу"],
    "Używanie świateł i sygnałów dźwiękowych": ["Używanie świateł i sygnałów dźwiękowych", "Lights and horn", "Licht und Hupsignale", "Світло та сигнали"],
    "Ruch na drogach specjalnych (autostrady, ekspresowe, strefy ruchu)": ["Ruch na drogach specjalnych (autostrady, ekspresowe, strefy ruchu)", "Special roads (highways)", "Sonderstraßen (Autobahnen)", "Спеціальні дороги"],
    "Technika kierowania i obsługa pojazdu": ["Technika kierowania i obsługa pojazdu", "Driving technique", "Fahrtechnik", "Техніка водіння"],
    "Obowiązki kierowcy i dokumenty": ["Obowiązki kierowcy i dokumenty", "Driver duties/docs", "Pflichten/Dokumente", "Обов'язки та документи"],
    "Bezpieczeństwo i wyposażenie pojazdu": ["Bezpieczeństwo i wyposażenie pojazdu", "Safety and equipment", "Sicherheit/Ausrüstung", "Безпека та обладнання"],
    "Wpływ stanu psychofizycznego na jazdę": ["Wpływ stanu psychofizycznego na jazdę", "Psychophysical state", "Psychophysischer Zustand", "Психофізичний стан"],
    "Postępowanie w razie wypadku": ["Postępowanie w razie wypadku", "In case of accident", "Verhalten bei Unfällen", "Дії у разі ДТП"],
    "Pierwsza pomoc": ["Pierwsza pomoc", "First aid", "Erste Hilfe", "Перша допомога"],
    "Holowanie i awarie": ["Holowanie i awarie", "Towing and breakdowns", "Abschleppen/Pannen", "Буксирування та аварії"],

    // ==========================
    // EKRAN EGZAMINU / TESTU (TestQuestion.dart)
    // ==========================
    "Ładowanie pytania...": ["Ładowanie pytania...", "Loading question...", "Frage wird geladen...", "Завантаження питання..."],
    "Wynik Egzaminu": ["Wynik Egzaminu", "Exam Result", "Prüfungsergebnis", "Результат іспиту"],
    "EGZAMIN ZDANY": ["EGZAMIN ZDANY", "EXAM PASSED", "PRÜFUNG BESTANDEN", "ІСПИТ СКЛАДЕНО"],
    "EGZAMIN NIEDANY": ["EGZAMIN NIEDANY", "EXAM FAILED", "PRÜFUNG NICHT BESTANDEN", "ІСПИТ НЕ СКЛАДЕНО"],
    "Twój wynik:": ["Twój wynik:", "Your score:", "Dein Ergebnis:", "Твій результат:"],
    "Odpowiedziano na": ["Odpowiedziano na", "Answered", "Beantwortet", "Відповіли на"],
    "pytań.": ["pytań.", "questions.", "Fragen.", "питань."], // Uwaga na kropkę
    "Podsumowanie pytań (dotknij, by zobaczyć)": ["Podsumowanie pytań (dotknij, by zobaczyć)", "Question summary (tap to view)", "Fragenzusammenfassung (tippen)", "Підсумок питань (натисніть)"],
    
    // Wyniki szczegółowe
    "Poprawna odpowiedź:": ["Poprawna odpowiedź:", "Correct answer:", "Richtige Antwort:", "Правильна відповідь:"],
    "Twoja odp:": ["Twoja odp:", "Your ans:", "Deine Antw:", "Твоя відп:"],
    "Poprawna:": ["Poprawna:", "Correct:", "Richtig:", "Правильна:"],
    "Zdobyto:": ["Zdobyto:", "Earned:", "Erreicht:", "Отримано:"],
    "Stracono:": ["Stracono:", "Lost:", "Verloren:", "Втрачено:"],
    "pkt.": ["pkt.", "pts.", "Pkt.", "б."],
    
    // Przyciski i Dialogi
    "Zamknij": ["Zamknij", "Close", "Schließen", "Закрити"],
    "Powrót do menu": ["Powrót do menu", "Back to menu", "Zurück zum Menü", "Повернутися до меню"],
    "Czas:": ["Czas:", "Time:", "Zeit:", "Час:"],
    "Zakończ": ["Zakończ", "Finish", "Beenden", "Завершити"],
    "Czy napewno chcesz zakończyć test?": ["Czy napewno chcesz zakończyć test?", "Are you sure you want to finish?", "Test wirklich beenden?", "Ви впевнені, що хочете завершити?"],
    "Anuluj": ["Anuluj", "Cancel", "Abbrechen", "Скасувати"],
    "Wyjdź": ["Wyjdź", "Exit", "Verlassen", "Вийти"],
    "Tak": ["Tak", "Yes", "Ja", "Так"],
    "Nie": ["Nie", "No", "Nein", "Ні"],
    "Brak": ["Brak", "None", "Keine", "Немає"],

    // ==========================
    // GRATULACJE (Gratulacje.dart)
    // ==========================
    "Gratulacje!\nPrzerobiłeś wszystkie pytania z tej kategorii.": [
      "Gratulacje!\nPrzerobiłeś wszystkie pytania z tej kategorii.",
      "Congratulations!\nYou completed all questions in this category.",
      "Herzlichen Glückwunsch!\nSie haben alle Fragen dieser Kategorie bearbeitet.",
      "Вітаємо!\nВи пройшли всі питання з цієї категорії."
    ],

    // ==========================
    // LISTA TESTÓW (Testy.dart)
    // ==========================
    // Tutaj musisz zmienić w kodzie: Text("test ${i + 1}") na Text("${T.t('test')} ${i + 1}")
    "test": ["test", "test", "Test", "тест"], 

    // ==========================
    // ZAPISANE PYTANIA (ZapisanePyt.dart)
    // ==========================
    "Brak zapisanych pytań.": ["Brak zapisanych pytań.", "No saved questions.", "Keine gespeicherten Fragen.", "Немає збережених питань."],
    "To ostatnie zapisane pytanie.": ["To ostatnie zapisane pytanie.", "This is the last saved question.", "Das ist die letzte gespeicherte Frage.", "Це останнє збережене питання."],
    // W kodzie masz: "Pytanie:\n#$nrPytania" - musisz to rozbić lub użyć samego słowa Pytanie
    "Pytanie:": ["Pytanie:", "Question:", "Frage:", "Питання:"],

    // ==========================
    // ZNAKI DROGOWE (Menu - ZnakiDrogowe.dart)
    // ==========================
    // Teksty w przyciskach mają znaki nowej linii (\n). Muszą być identyczne jak w kodzie.
    "Znaki\nnakazu": ["Znaki\nnakazu", "Mandatory\nsigns", "Gebots\nzeichen", "Наказові\nзнаки"],
    "Znaki\nzakazu": ["Znaki\nzakazu", "Prohibition\nsigns", "Verbots\nzeichen", "Заборонні\nзнаки"],
    "Znaki\npoziome": ["Znaki\npoziome", "Road\nmarkings", "Fahrbahn\nmarkierungen", "Дорожня\nрозмітка"],
    "Znaki\ndodatkowe": ["Znaki\ndodatkowe", "Additional\nsigns", "Zusatz\nzeichen", "Додаткові\nзнаки"],
    "Sygnalizacja\nświetlna": ["Sygnalizacja\nświetlna", "Traffic\nlights", "Ampel\nanlagen", "Світло\nфори"],
    "Znaki\ninformacyjne": ["Znaki\ninformacyjne", "Information\nsigns", "Hinweis\nzeichen", "Інформаційні\nзнаки"],
    "Znaki\nostrzegawcze": ["Znaki\nostrzegawcze", "Warning\nsigns", "Gefahren\nzeichen", "Попереджувальні\nзнаки"],
    "Znaki\nuzupełniające": ["Znaki\nuzupełniające", "Complementary\nsigns", "Ergänzende\nZeichen", "Доповнювальні\nзнаки"],
    "Tabliczki\ndo znaków": ["Tabliczki\ndo znaków", "Sign\nplates", "Zusatz\ntafeln", "Таблички\nдо знаків"],
    "Znaki\nkierunkowe": ["Znaki\nkierunkowe", "Direction\nsigns", "Richtungs\nzeichen", "Напрямні\nзнаки"],

    // ==========================
    // NAGŁÓWKI PODSTRON ZNAKÓW (Te bez \n)
    // ==========================
    "Sygnalizacja Świetlna": ["Sygnalizacja Świetlna", "Traffic Lights", "Ampelanlagen", "Світлофори"],
    "Znaki dodatkowe": ["Znaki dodatkowe", "Additional signs", "Zusatzzeichen", "Додаткові знаки"],
    "Tabliczki do znaków": ["Tabliczki do znaków", "Sign plates", "Zusatztafeln", "Таблички до знаків"],
    "Znaki kierunkowe": ["Znaki kierunkowe", "Direction signs", "Richtungszeichen", "Напрямні знаки"],
    "Znaki uzupełniające": ["Znaki uzupełniające", "Complementary signs", "Ergänzende Zeichen", "Доповнювальні знаки"],
  };
}