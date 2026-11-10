import 'package:nauka_jazdy/core/localization/dictionaries/cheatsheet_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/intersections_and_lights_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/practical_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/signs_l10n.dart';

/// Słownik lokalizacyjny: baza wiedzy, znaki drogowe, skrzyżowania, ściąga PoRD, kontrolki oraz egzamin praktyczny i dziennik jazd.
const Map<String, List<String>> knowledgeAndPracticalL10n = <String, List<String>>{
  ...signsL10n,
  ...cheatsheetL10n,
  ...intersectionsAndLightsL10n,
  ...practicalL10n,
  'Zasada': ['Zasada', 'Rule', 'Regel', 'Правило'],
  // Kategorie znaków z przyciskami \n i nagłówkami
  'Znaki\nnakazu': [
    'Znaki\nnakazu',
    'Mandatory\nsigns',
    'Gebots\nzeichen',
    'Наказові\nзнаки',
  ],
  'Znaki\nzakazu': [
    'Znaki\nzakazu',
    'Prohibition\nsigns',
    'Verbots\nzeichen',
    'Заборонні\nзнаки',
  ],
  'Znaki\npoziome': [
    'Znaki\npoziome',
    'Road\nmarkings',
    'Fahrbahn\nmarkierungen',
    'Дорожня\nрозмітка',
  ],
  'Znaki\ndodatkowe': [
    'Znaki\ndodatkowe',
    'Additional\nsigns',
    'Zusatz\nzeichen',
    'Додаткові\nзнаки',
  ],
  'Sygnalizacja\nświetlna': [
    'Sygnalizacja\nświetlna',
    'Traffic\nlights',
    'Ampel\nanlagen',
    'Світло\nфори',
  ],
  'Znaki\ninformacyjne': [
    'Znaki\ninformacyjne',
    'Information\nsigns',
    'Hinweis\nzeichen',
    'Інформаційні\nзнаки',
  ],
  'Znaki\nostrzegawcze': [
    'Znaki\nostrzegawcze',
    'Warning\nsigns',
    'Gefahren\nzeichen',
    'Попереджувальні\nзнаки',
  ],
  'Znaki\nuzupełniające': [
    'Znaki\nuzupełniające',
    'Complementary\nsigns',
    'Ergänzende\nZeichen',
    'Доповнювальні\nзнаки',
  ],
  'Tabliczki\ndo znaków': [
    'Tabliczki\ndo znaków',
    'Sign\nplates',
    'Zusatz\ntafeln',
    'Таблички\nдо знаків',
  ],
  'Znaki\nkierunkowe': [
    'Znaki\nkierunkowe',
    'Direction\nsigns',
    'Richtungs\nzeichen',
    'Напрямні\nзнаки',
  ],
  'Sygnalizacja Świetlna': [
    'Sygnalizacja Świetlna',
    'Traffic Lights',
    'Ampelanlagen',
    'Світлофори',
  ],
  'Znaki dodatkowe': [
    'Znaki dodatkowe',
    'Additional signs',
    'Zusatzzeichen',
    'Додаткові знаки',
  ],
  'Tabliczki do znaków': [
    'Tabliczki do znaków',
    'Sign plates',
    'Zusatztafeln',
    'Таблички до знаків',
  ],
  'Znaki kierunkowe': [
    'Znaki kierunkowe',
    'Direction signs',
    'Richtungszeichen',
    'Напрямні знаки',
  ],
  'Znaki kierunku i miejscowości': [
    'Znaki kierunku i miejscowości',
    'Direction and locality signs',
    'Richtungs- und Ortszeichen',
    'Знаки напрямку та населених пунктів',
  ],
  'Znaki uzupełniające': [
    'Znaki uzupełniające',
    'Complementary signs',
    'Ergänzende Zeichen',
    'Доповнювальні знаки',
  ],

  // Tagi dziennika jazd
  'Łuk': ['Łuk', 'Manoeuvre arc', 'Bogenfahrt', 'Дуга'],
  'Górka': ['Górka', 'Hill start', 'Berganfahrt', 'Підйом'],
  'Parkowanie równoległe': [
    'Parkowanie równoległe',
    'Parallel parking',
    'Längsparken',
    'Паралельне паркування',
  ],
  'Parkowanie prostopadłe': [
    'Parkowanie prostopadłe',
    'Perpendicular parking',
    'Querparken',
    'Перпендикулярне паркування',
  ],
  'Zawracanie': ['Zawracanie', 'U-turn', 'Wenden', 'Розворот'],
  'Ronda': ['Ronda', 'Roundabouts', 'Kreisverkehre', 'Кільцеві розв’язки'],
  'Trasa egzaminacyjna': [
    'Trasa egzaminacyjna',
    'Exam route',
    'Prüfungsstrecke',
    'Екзаменаційний маршрут',
  ],
};
