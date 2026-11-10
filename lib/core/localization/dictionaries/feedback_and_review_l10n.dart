/// Słownik lokalizacyjny systemu ocen App Store (`in_app_review`) oraz zgłaszania uwag do pytań (PL, EN, DE, UK).
const Map<String, List<String>> feedbackAndReviewL10n =
    <String, List<String>>{
  // Opcja zgłaszania błędu w pytaniu
  '🚩 Zgłoś #{id}': [
    '🚩 Zgłoś #{id}',
    '🚩 Report #{id}',
    '🚩 Melden #{id}',
    '🚩 Скарга #{id}',
  ],
  '🚩 Zgłoś uwagę do pytania #{id}': [
    '🚩 Zgłoś uwagę do pytania #{id}',
    '🚩 Report an issue with question #{id}',
    '🚩 Problem zu Frage #{id} melden',
    '🚩 Повідомити про помилку в питанні #{id}',
  ],
  'Zgłoś uwagę do pytania #{id}': [
    'Zgłoś uwagę do pytania #{id}',
    'Report issue for question #{id}',
    'Hinweis zu Frage #{id} melden',
    'Повідомити про питання #{id}',
  ],
  'Wybierz rodzaj problemu, abyśmy mogli szybko poprawić treść pytania lub multimedia.':
      [
    'Wybierz rodzaj problemu, abyśmy mogli szybko poprawić treść pytania lub multimedia.',
    'Choose the issue type so we can quickly fix the question or media.',
    'Wähle die Problemart, damit wir Frage oder Medien schnell korrigieren können.',
    'Оберіть тип проблеми, щоб ми могли швидко виправити питання або медіа.',
  ],
  'Wybierz rodzaj zgłoszenia': [
    'Wybierz rodzaj zgłoszenia',
    'Select issue type',
    'Problemart auswählen',
    'Оберіть тип проблеми',
  ],
  'Film się nie ładuje': [
    'Film się nie ładuje',
    'Video fails to load',
    'Video lädt nicht',
    'Відео не завантажується',
  ],
  'Błąd w tłumaczeniu': [
    'Błąd w tłumaczeniu',
    'Translation error',
    'Übersetzungsfehler',
    'Помилка в перекладі',
  ],
  'Nieaktualny przepis': [
    'Nieaktualny przepis',
    'Outdated regulation',
    'Veraltete Vorschrift',
    'Застаріле правило',
  ],
  'Niejasne wyjaśnienie': [
    'Niejasne wyjaśnienie',
    'Unclear explanation',
    'Unklare Erklärung',
    'Незрозуміле пояснення',
  ],
  'Dodatkowy opis (opcjonalnie)': [
    'Dodatkowy opis (opcjonalnie)',
    'Additional note (optional)',
    'Zusätzliche Beschreibung (optional)',
    'Додатковий опис (необов’язково)',
  ],
  'Opisz krótko, co wymaga poprawy...': [
    'Opisz krótko, co wymaga poprawy...',
    'Briefly describe what needs fixing...',
    'Beschreibe kurz, was korrigiert werden muss...',
    'Коротко опишіть, що потрібно виправити...',
  ],
  'Diagnostyka zgłoszenia': [
    'Diagnostyka zgłoszenia',
    'Report diagnostics',
    'Diagnosedaten',
    'Діагностика звернення',
  ],
  'Kopiuj diagnostykę': [
    'Kopiuj diagnostykę',
    'Copy diagnostics',
    'Diagnose kopieren',
    'Скопіювати діагностику',
  ],
  'Wyślij zgłoszenie': [
    'Wyślij zgłoszenie',
    'Send report',
    'Meldung senden',
    'Надіслати звіт',
  ],
  'Skopiowano diagnostykę pytania #{id} do schowka.': [
    'Skopiowano diagnostykę pytania #{id} do schowka.',
    'Copied diagnostics for question #{id} to clipboard.',
    'Diagnosedaten für Frage #{id} in die Zwischenablage kopiert.',
    'Діагностику питання #{id} скопійовано в буфер обміну.',
  ],
  'Zapisano zgłoszenie dla pytania #{id}. Dziękujemy za pomoc!': [
    'Zapisano zgłoszenie dla pytania #{id}. Dziękujemy za pomoc!',
    'Saved report for question #{id}. Thank you for your feedback!',
    'Meldung für Frage #{id} gespeichert. Vielen Dank für dein Feedback!',
    'Звіт щодо питання #{id} збережено. Дякуємо за допомогу!',
  ],
  'Zapisano zgłoszenie #{id} i skopiowano diagnostykę do schowka.': [
    'Zapisano zgłoszenie #{id} i skopiowano diagnostykę do schowka.',
    'Saved report #{id} and copied diagnostics to clipboard.',
    'Meldung #{id} gespeichert und Diagnosedaten in die Zwischenablage kopiert.',
    'Звіт #{id} збережено, а діагностику скопійовано в буфер обміну.',
  ],
  'Wersja aplikacji: {version}': [
    'Wersja aplikacji: {version}',
    'App version: {version}',
    'App-Version: {version}',
    'Версія додатку: {version}',
  ],
  'Kategoria: Kat. {code}': [
    'Kategoria: Kat. {code}',
    'License: Cat. {code}',
    'Klasse: Kat. {code}',
    'Категорія: Кат. {code}',
  ],

  // Globalna obsługa błędów i sekcja Diagnostyka w Ustawieniach
  'Coś poszło nie tak – spróbuj odświeżyć ekran': [
    'Coś poszło nie tak – spróbuj odświeżyć ekran',
    'Something went wrong – try refreshing the screen',
    'Etwas ist schiefgelaufen – versuche den Bildschirm neu zu laden',
    'Щось пішло не так – спробуйте оновити екран',
  ],
  'Odśwież ekran': [
    'Odśwież ekran',
    'Refresh screen',
    'Bildschirm aktualisieren',
    'Оновити екран',
  ],
  'Diagnostyka': [
    'Diagnostyka',
    'Diagnostics',
    'Diagnose',
    'Діагностика',
  ],
  'Narzędzia wsparcia technicznego': [
    'Narzędzia wsparcia technicznego',
    'Technical support tools',
    'Werkzeuge für den technischen Support',
    'Інструменти технічної підтримки',
  ],
  'Kopiuj raport diagnostyczny': [
    'Kopiuj raport diagnostyczny',
    'Copy diagnostic report',
    'Diagnosebericht kopieren',
    'Скопіювати діагностичний звіт',
  ],
  'Zarejestrowane zdarzenia: {count} / {max}': [
    'Zarejestrowane zdarzenia: {count} / {max}',
    'Recorded events: {count} / {max}',
    'Erfasste Ereignisse: {count} / {max}',
    'Зафіксовані події: {count} / {max}',
  ],
  'Raport nie zawiera danych osobowych (PII).': [
    'Raport nie zawiera danych osobowych (PII).',
    'The report contains no personal data (PII).',
    'Der Bericht enthält keine personenbezogenen Daten (PII).',
    'Звіт не містить персональних даних (PII).',
  ],
  'Skopiowano raport diagnostyczny do schowka.': [
    'Skopiowano raport diagnostyczny do schowka.',
    'Diagnostic report copied to clipboard.',
    'Diagnosebericht in die Zwischenablage kopiert.',
    'Діагностичний звіт скопійовано в буфер обміну.',
  ],
};
