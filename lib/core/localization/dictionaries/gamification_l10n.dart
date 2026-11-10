/// Słownik lokalizacyjny systemu grywalizacji Duolingo (Passa, Cel Dzienny, 12 Odznak) (PL, EN, DE, UK).
const Map<String, List<String>> gamificationL10n = <String, List<String>>{
  // Dni tygodnia (Pn..Nd)
  'Pn': ['Pn', 'Mo', 'Mo', 'Пн'],
  'Wt': ['Wt', 'Tu', 'Di', 'Вт'],
  'Śr': ['Śr', 'We', 'Mi', 'Ср'],
  'Cz': ['Cz', 'Th', 'Do', 'Чт'],
  'Pt': ['Pt', 'Fr', 'Fr', 'Пт'],
  'So': ['So', 'Sa', 'Sa', 'Сб'],
  'Nd': ['Nd', 'Su', 'So', 'Нд'],

  // Daily Streak & Weekly Calendar
  'Passa dni nauki': [
    'Passa dni nauki',
    'Daily study streak',
    'Tägliche Lernserie',
    'Серія днів навчання',
  ],
  'Kalendarz tygodnia': [
    'Kalendarz tygodnia',
    'Weekly calendar',
    'Wochenkalender',
    'Календар тижня',
  ],
  'Min. 20 pytań lub 1 egzamin dziennie': [
    'Min. 20 pytań lub 1 egzamin dziennie',
    'Min. 20 questions or 1 mock exam/day',
    'Mind. 20 Fragen oder 1 Test/Tag',
    'Мін. 20 питань або 1 іспит/день',
  ],
  'Rekord passy: {days} {unit}': [
    'Rekord passy: {days} {unit}',
    'Best streak: {days} {unit}',
    'Bestserie: {days} {unit}',
    'Рекорд серії: {days} {unit}',
  ],
  'Dziś aktywny • Passa podtrzymana 🔥': [
    'Dziś aktywny • Passa podtrzymana 🔥',
    'Active today • Streak kept 🔥',
    'Heute aktiv • Serie gesichert 🔥',
    'Сьогодні активно • Серію збережено 🔥',
  ],

  // Daily Goal Ring
  'Dzienny cel': [
    'Dzienny cel',
    'Daily goal',
    'Tagesziel',
    'Денна ціль',
  ],
  '{done} / {target} pytań dzisiaj': [
    '{done} / {target} pytań dzisiaj',
    '{done} / {target} questions today',
    '{done} / {target} Fragen heute',
    '{done} / {target} питань сьогодні',
  ],
  'Cel dnia osiągnięty! 🔥': [
    'Cel dnia osiągnięty! 🔥',
    'Daily goal completed! 🔥',
    'Tagesziel erreicht! 🔥',
    'Ціль дня виконано! 🔥',
  ],
  'Brakuje jeszcze {remaining} pyt.': [
    'Brakuje jeszcze {remaining} pyt.',
    '{remaining} questions left today',
    'Noch {remaining} Fragen bis zum Ziel',
    'Залишилось ще {remaining} пит.',
  ],
  '{questions} pyt. / dzień': [
    '{questions} pyt. / dzień',
    '{questions} q. / day',
    '{questions} Fr. / Tag',
    '{questions} пит. / день',
  ],

  // Achievements / Badges UI
  'Odznaki osiągnięć': [
    'Odznaki osiągnięć',
    'Achievement badges',
    'Erfolgsabzeichen',
    'Значки досягнень',
  ],
  'Odblokowano {unlocked} / {total}': [
    'Odblokowano {unlocked} / {total}',
    'Unlocked {unlocked} / {total}',
    'Freigeschaltet {unlocked} / {total}',
    'Відкрито {unlocked} / {total}',
  ],
  'Wszystkie (12)': [
    'Wszystkie (12)',
    'View all (12)',
    'Alle (12)',
    'Усі (12)',
  ],
  'Zdobyto': ['Zdobyto', 'Earned', 'Verdient', 'Отримано'],
  'W toku: {progress}': [
    'W toku: {progress}',
    'Progress: {progress}',
    'Fortschritt: {progress}',
    'Прогрес: {progress}',
  ],

  // 12 Achievement Titles
  'Pierwsze Kółko': [
    'Pierwsze Kółko',
    'First Lap',
    'Erste Runde',
    'Перше Коло',
  ],
  'Mistrz Znaków': [
    'Mistrz Znaków',
    'Sign Master',
    'Schilder-Meister',
    'Майстер Знаків',
  ],
  'Snajper 74/74': [
    'Snajper 74/74',
    'Sniper 74/74',
    'Scharfschütze 74/74',
    'Снайпер 74/74',
  ],
  'Pogromca Pułapek': [
    'Pogromca Pułapek',
    'Trap Slayer',
    'Fallen-Bezwinger',
    'Приборкувач Пасток',
  ],
  '7 Dni w Gazie': [
    '7 Dni w Gazie',
    '7-Day Streak',
    '7 Tage Vollgas',
    '7 Днів на Газу',
  ],
  'Cel Dzienny': [
    'Cel Dzienny',
    'Daily Finisher',
    'Tagesziel-Profi',
    'Денна Ціль',
  ],
  'Rozgrzewka 3 Dni': [
    'Rozgrzewka 3 Dni',
    '3-Day Warmup',
    '3-Tage-Serie',
    'Розминка 3 Дні',
  ],
  'Próg 68/74': [
    'Próg 68/74',
    'Pass Mark 68/74',
    'Bestanden 68/74',
    'Поріг 68/74',
  ],
  'Hat-Trick WORD': [
    'Hat-Trick WORD',
    'WORD Hat-Trick',
    'WORD-Hattrick',
    'Хет-трик WORD',
  ],
  'Błyskawica Sprintu': [
    'Błyskawica Sprintu',
    'Sprint Lightning',
    'Sprint-Blitz',
    'Блискавка Спринту',
  ],
  'Stalowe Nerwy': [
    'Stalowe Nerwy',
    'Steel Nerves',
    'Stahlnerven',
    'Сталеві Нерви',
  ],
  'Mistrz 22 Działów': [
    'Mistrz 22 Działów',
    '22-Topic Explorer',
    '22-Kapitel-Entdecker',
    'Майстер 22 Розділів',
  ],

  // 12 Achievement Descriptions
  'Ukończ swój pierwszy egzamin próbny w aplikacji.': [
    'Ukończ swój pierwszy egzamin próbny w aplikacji.',
    'Complete your first mock exam in the app.',
    'Schließe deine erste Übungsprüfung ab.',
    'Пройди свій перший пробний іспит у додатку.',
  ],
  'Osiągnij 100% poprawności w działach znaków lub 10/10 w Quizie Znaków.': [
    'Osiągnij 100% poprawności w działach znaków lub 10/10 w Quizie Znaków.',
    'Score 100% in sign topics or 10/10 in Road Sign Quiz.',
    'Erreiche 100 % in Schilder-Kapiteln oder 10/10 im Schilder-Quiz.',
    'Отримай 100% у темах знаків або 10/10 у Вікторині знаків.',
  ],
  'Zdobądź maksymalny wynik 74/74 pkt na pełnym egzaminie WORD.': [
    'Zdobądź maksymalny wynik 74/74 pkt na pełnym egzaminie WORD.',
    'Achieve a perfect 74/74 points score on a full WORD exam.',
    'Erreiche die Höchstpunktzahl 74/74 in einer Vollprüfung.',
    'Набери максимальні 74/74 бали на повному іспиті WORD.',
  ],
  'Rozwiąż serię 50 pytań za 3 punkty pod rząd bez ani jednego błędu.': [
    'Rozwiąż serię 50 pytań za 3 punkty pod rząd bez ani jednego błędu.',
    'Answer 50 three-point questions in a row with zero mistakes.',
    'Löse 50 3-Punkte-Fragen hintereinander fehlerfrei.',
    'Відповідай правильно на 50 питань по 3 бали поспіль без помилок.',
  ],
  'Utrzymaj 7-dniową passę nauki (min. 20 pytań lub 1 egzamin dziennie).': [
    'Utrzymaj 7-dniową passę nauki (min. 20 pytań lub 1 egzamin dziennie).',
    'Maintain a 7-day streak (min. 20 questions or 1 exam daily).',
    'Halte eine 7-Tage-Serie (mind. 20 Fragen oder 1 Test täglich).',
    'Підтримуй 7-денну серію (мін. 20 питань або 1 іспит щодня).',
  ],
  'Wypełnij 100% pierścienia dziennego celu pytań.': [
    'Wypełnij 100% pierścienia dziennego celu pytań.',
    'Fill 100% of your daily question goal ring.',
    'Fülle deinen Tagesziel-Ring zu 100 %.',
    'Заповни кільце денної цілі питань на 100%.',
  ],
  'Utrzymaj passę codziennej aktywności przez 3 dni z rzędu.': [
    'Utrzymaj passę codziennej aktywności przez 3 dni z rzędu.',
    'Keep an active study streak for 3 consecutive days.',
    'Halte deine Lernserie 3 Tage in Folge.',
    'Утримуй серію активного навчання 3 дні поспіль.',
  ],
  'Zdaj po raz pierwszy pełną symulację egzaminu WORD (min. 68 pkt).': [
    'Zdaj po raz pierwszy pełną symulację egzaminu WORD (min. 68 pkt).',
    'Pass a full WORD exam simulation for the first time (68+ pts).',
    'Bestehe erstmals eine volle WORD-Simulation (mind. 68 Pkt).',
    'Вперше склади повну симуляцію іспиту WORD (мін. 68 б.).',
  ],
  'Zdaj co najmniej 3 pełne egzaminy próbne WORD.': [
    'Zdaj co najmniej 3 pełne egzaminy próbne WORD.',
    'Pass at least 3 full mock WORD exams.',
    'Bestehe mindestens 3 volle WORD-Übungsprüfungen.',
    'Склади щонайменше 3 повні пробні іспити WORD.',
  ],
  'Zalicz Szybki Sprint Egzaminacyjny (10 pytań / 25 pkt).': [
    'Zalicz Szybki Sprint Egzaminacyjny (10 pytań / 25 pkt).',
    'Pass the Quick Exam Sprint (10 questions / 25 pts).',
    'Bestehe den Prüfungs-Sprint (10 Fragen / 25 Pkt).',
    'Склади Швидкий Іспитовий Спринт (10 питань / 25 б.).',
  ],
  'Odpowiedz poprawnie na 15 pytań z rzędu w trybie „Nagła Śmierć”.': [
    'Odpowiedz poprawnie na 15 pytań z rzędu w trybie „Nagła Śmierć”.',
    'Answer 15 questions in a row correctly in Sudden Death mode.',
    'Beantworte 15 Fragen in Folge im Sudden-Death-Modus richtig.',
    'Відповідай правильно на 15 питань поспіль у режимі «Раптова Смерть».',
  ],
  'Rozwiąż co najmniej jedno pytanie w każdym z 22 działów tematycznych.': [
    'Rozwiąż co najmniej jedno pytanie w każdym z 22 działów tematycznych.',
    'Answer at least one question in every one of the 22 topics.',
    'Löse mindestens eine Frage in jedem der 22 Themenbereiche.',
    'Розв’яжи принаймні по одному питанню в кожному з 22 розділів.',
  ],
};
