import 'package:nauka_jazdy/core/providers/app_settings_models.dart';
import 'package:nauka_jazdy/core/services/question_tts_service.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// 4 główne sekcje słownika dla obcokrajowców szkolących się w polskich OSK.
enum OskGlossarySection {
  signPlates('sign_plates'),
  examinerCommands('examiner_commands'),
  highwayCodeTerms('highway_code_terms'),
  underHoodElements('under_hood_elements');

  final String id;

  const OskGlossarySection(this.id);
}

/// Pojedyncze hasło słownika wielojęzycznego WORD (PL ↔ UA / EN / DE).
class OskGlossaryTerm {
  final String id;
  final OskGlossarySection section;
  final String polishTerm;
  final String phoneticHint;
  final String translationUk;
  final String translationEn;
  final String translationDe;
  final String? relatedSignCode;
  final String examContextPl;
  final String examContextUk;
  final String examContextEn;
  final String examContextDe;

  const OskGlossaryTerm({
    required this.id,
    required this.section,
    required this.polishTerm,
    required this.phoneticHint,
    required this.translationUk,
    required this.translationEn,
    required this.translationDe,
    this.relatedSignCode,
    required this.examContextPl,
    required this.examContextUk,
    required this.examContextEn,
    required this.examContextDe,
  });

  String translationFor(AppLanguage language) {
    return switch (language) {
      AppLanguage.pl => polishTerm,
      AppLanguage.uk => translationUk,
      AppLanguage.en => translationEn,
      AppLanguage.de => translationDe,
    };
  }

  String examContextFor(AppLanguage language) {
    return switch (language) {
      AppLanguage.pl => examContextPl,
      AppLanguage.uk => examContextUk,
      AppLanguage.en => examContextEn,
      AppLanguage.de => examContextDe,
    };
  }

  bool matchesQuery(String query) {
    final String normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    return polishTerm.toLowerCase().contains(normalized) ||
        translationUk.toLowerCase().contains(normalized) ||
        translationEn.toLowerCase().contains(normalized) ||
        translationDe.toLowerCase().contains(normalized) ||
        examContextPl.toLowerCase().contains(normalized) ||
        (relatedSignCode?.toLowerCase().contains(normalized) ?? false);
  }
}

/// Wynik analizy slajdu wykładowego OSK w trybie dwujęzycznym.
class OskBilingualSlideAssistance {
  final AppLanguage targetLanguage;
  final String translatedTitle;
  final String translatedKeyRule;
  final String translatedWordTrap;
  final String? translatedLegalBasis;
  final String? translatedMnemonicTip;
  final List<OskGlossaryTerm> matchedTerms;
  final OskGlossaryTerm featuredExaminerCommand;

  const OskBilingualSlideAssistance({
    required this.targetLanguage,
    required this.translatedTitle,
    required this.translatedKeyRule,
    required this.translatedWordTrap,
    this.translatedLegalBasis,
    this.translatedMnemonicTip,
    required this.matchedTerms,
    required this.featuredExaminerCommand,
  });
}

/// Serwis wspierający szkolenie obcokrajowców w polskich OSK (PL + UA / EN / DE).
///
/// Zawiera słownik ponad 140 kluczowych pojęć dla wszystkich 22 modułów kursu OSK,
/// napisów na tabliczkach `T-*`, komend egzaminatora WORD oraz elementów pod maską,
/// a także generator dwujęzycznych podpowiedzi do slajdów wykładowych i polski TTS.
abstract final class OskForeignStudentBilingualHelper {
  static const List<AppLanguage> foreignLanguages = <AppLanguage>[
    AppLanguage.uk,
    AppLanguage.en,
    AppLanguage.de,
  ];

  static String languageDisplayName(AppLanguage language) {
    return switch (language) {
      AppLanguage.pl => 'Polski (PL)',
      AppLanguage.uk => 'Українська (UA)',
      AppLanguage.en => 'English (EN)',
      AppLanguage.de => 'Deutsch (DE)',
    };
  }

  static String languageFlagAndCode(AppLanguage language) {
    return switch (language) {
      AppLanguage.pl => '🇵🇱 PL',
      AppLanguage.uk => '🇺🇦 UA',
      AppLanguage.en => '🇬🇧 EN',
      AppLanguage.de => '🇩🇪 DE',
    };
  }

  /// Normalizuje język obcy do jednego z obsługiwanych języków obcych (domyślnie UA).
  static AppLanguage resolveForeignLanguage(AppLanguage appLanguage) {
    if (appLanguage == AppLanguage.pl) {
      return AppLanguage.uk;
    }
    return appLanguage;
  }

  static String sectionTitle(
    OskGlossarySection section,
    AppLanguage language,
  ) {
    return switch (section) {
      OskGlossarySection.signPlates => switch (language) {
          AppLanguage.pl => '1. Napisy na tabliczkach (T-*)',
          AppLanguage.uk => '1. Написи на табличках (T-*)',
          AppLanguage.en => '1. Sign Plates & Polish Text (T-*)',
          AppLanguage.de => '1. Zusatzzeichen auf Polnisch (T-*)',
        },
      OskGlossarySection.examinerCommands => switch (language) {
          AppLanguage.pl => '2. Komendy Egzaminatora WORD',
          AppLanguage.uk => '2. Команди екзаменатора WORD',
          AppLanguage.en => '2. WORD Examiner Commands',
          AppLanguage.de => '2. Prüfer-Anweisungen (WORD)',
        },
      OskGlossarySection.highwayCodeTerms => switch (language) {
          AppLanguage.pl => '3. Trudne pojęcia Kodeksu',
          AppLanguage.uk => '3. Складні терміни ПДР',
          AppLanguage.en => '3. Highway Code Terms',
          AppLanguage.de => '3. Wichtige StVO-Begriffe',
        },
      OskGlossarySection.underHoodElements => switch (language) {
          AppLanguage.pl => '4. Pod maską i światła (Plac)',
          AppLanguage.uk => '4. Під капотом і світло (WORD)',
          AppLanguage.en => '4. Under the Hood & Lights',
          AppLanguage.de => '4. Motorraum & Beleuchtung',
        },
    };
  }

  static String sectionSubtitle(
    OskGlossarySection section,
    AppLanguage language,
  ) {
    return switch (section) {
      OskGlossarySection.signPlates => switch (language) {
          AppLanguage.pl =>
            'Polskie napisy pod znakami drogowymi, które na drodze występują wyłącznie po polsku.',
          AppLanguage.uk =>
            'Польські написи під дорожніми знаками, які на дорозі бувають лише польською мовою.',
          AppLanguage.en =>
            'Polish inscriptions on road signs and supplementary plates you will see on the street.',
          AppLanguage.de =>
            'Polnische Aufschriften auf Zusatzzeichen, die im Straßenverkehr nur auf Polnisch stehen.',
        },
      OskGlossarySection.examinerCommands => switch (language) {
          AppLanguage.pl =>
            'Dokładne zdania wypowiadane przez egzaminatora WORD na placu i w ruchu miejskim.',
          AppLanguage.uk =>
            'Точні фрази екзаменатора WORD на майданчику та в міському русі.',
          AppLanguage.en =>
            'Exact Polish commands spoken by the WORD examiner on the yard and in city traffic.',
          AppLanguage.de =>
            'Exakte polnische Anweisungen des WORD-Prüfers auf dem Übungsplatz und im Stadtverkehr.',
        },
      OskGlossarySection.highwayCodeTerms => switch (language) {
          AppLanguage.pl =>
            'Kluczowe definicje prawne z Prawa o ruchu drogowym wymagane na teorii i praktyce.',
          AppLanguage.uk =>
            'Ключові юридичні поняття з польських ПДР, необхідні для теорії та практики.',
          AppLanguage.en =>
            'Key Polish Traffic Law definitions tested in both theory and practical exams.',
          AppLanguage.de =>
            'Zentrale Rechtsbegriffe der polnischen Straßenverkehrsordnung für Theorie und Praxis.',
        },
      OskGlossarySection.underHoodElements => switch (language) {
          AppLanguage.pl =>
            'Zadanie nr 1 na placu manewrowym WORD: sprawdzenie płynów i świateł pojazdu.',
          AppLanguage.uk =>
            'Завдання №1 на майданчику WORD: перевірка рідин під капотом та зовнішніх вогнів.',
          AppLanguage.en =>
            'WORD Yard Task #1: identifying fluids under the hood and vehicle lights in Polish.',
          AppLanguage.de =>
            'Aufgabe Nr. 1 auf dem WORD-Platz: Flüssigkeiten im Motorraum und Fahrzeugbeleuchtung.',
        },
    };
  }

  static List<OskGlossaryTerm> termsForSection(OskGlossarySection section) {
    return glossaryTerms
        .where((OskGlossaryTerm term) => term.section == section)
        .toList(growable: false);
  }

  static List<OskGlossaryTerm> searchTerms(
    String query, {
    OskGlossarySection? section,
  }) {
    final Iterable<OskGlossaryTerm> base = section == null
        ? glossaryTerms
        : glossaryTerms.where((OskGlossaryTerm t) => t.section == section);
    if (query.trim().isEmpty) {
      return base.toList(growable: false);
    }
    return base
        .where((OskGlossaryTerm term) => term.matchesQuery(query))
        .toList(growable: false);
  }

  /// Odczytuje polską wymowę komendy lub pojęcia przez TTS (`pl-PL`).
  static Future<bool> speakPolishCommand(
    String polishText, {
    QuestionTtsService? ttsService,
    String utteranceKey = 'osk_bilingual_command',
  }) {
    final QuestionTtsService tts = ttsService ?? QuestionTtsService.instance;
    if (tts.isSpeaking && tts.activeKey == utteranceKey) {
      return tts.stop().then((_) => false);
    }
    return tts.speakText(
      utteranceKey: utteranceKey,
      text: polishText,
      language: AppLanguage.pl,
    );
  }

  /// Buduje dwujęzyczne wsparcie merytoryczne dla bieżącego slajdu wykładu OSK.
  static OskBilingualSlideAssistance buildSlideAssistance({
    required OskLessonSlide slide,
    required AppLanguage targetLanguage,
  }) {
    final AppLanguage lang = resolveForeignLanguage(targetLanguage);
    final List<OskGlossaryTerm> matched = _matchTermsForSlide(slide);
    final OskGlossaryTerm command = _pickFeaturedCommand(slide, matched);

    final String translatedTitle = _translateSlideText(
      polishText: slide.titlePl,
      language: lang,
      matchedTerms: matched,
      prefixLabel: switch (lang) {
        AppLanguage.uk => 'Тема слайду',
        AppLanguage.en => 'Slide topic',
        AppLanguage.de => 'Folienthema',
        AppLanguage.pl => 'Temat slajdu',
      },
    );

    final String translatedKeyRule = _translateSlideText(
      polishText: slide.keyRuleHighlightPl,
      language: lang,
      matchedTerms: matched,
      prefixLabel: switch (lang) {
        AppLanguage.uk => 'Головне правило (іспит)',
        AppLanguage.en => 'Key Exam Rule',
        AppLanguage.de => 'Goldene Prüfungsregel',
        AppLanguage.pl => 'Złota zasada',
      },
    );

    final String translatedWordTrap = _translateSlideText(
      polishText: slide.wordTrapWarningPl,
      language: lang,
      matchedTerms: matched,
      prefixLabel: switch (lang) {
        AppLanguage.uk => 'Пастка WORD (увага)',
        AppLanguage.en => 'WORD Exam Trap',
        AppLanguage.de => 'WORD-Prüfungsfalle',
        AppLanguage.pl => 'Pułapka WORD',
      },
    );

    final String? legalBasisRaw = slide.legalBasisPl?.trim();
    final String? translatedLegalBasis =
        (legalBasisRaw == null || legalBasisRaw.isEmpty)
            ? null
            : _translateSlideText(
                polishText: legalBasisRaw,
                language: lang,
                matchedTerms: matched,
                prefixLabel: switch (lang) {
                  AppLanguage.uk => 'Правова підстава',
                  AppLanguage.en => 'Legal basis',
                  AppLanguage.de => 'Rechtsgrundlage',
                  AppLanguage.pl => 'Podstawa prawna',
                },
              );

    final String? mnemonicTipRaw = slide.mnemonicTipPl?.trim();
    final String? translatedMnemonicTip =
        (mnemonicTipRaw == null || mnemonicTipRaw.isEmpty)
            ? null
            : _translateSlideText(
                polishText: mnemonicTipRaw,
                language: lang,
                matchedTerms: matched,
                prefixLabel: switch (lang) {
                  AppLanguage.uk => 'Як запам’ятати',
                  AppLanguage.en => 'Memory tip',
                  AppLanguage.de => 'Eselsbrücke',
                  AppLanguage.pl => 'Jak zapamiętać',
                },
              );

    return OskBilingualSlideAssistance(
      targetLanguage: lang,
      translatedTitle: translatedTitle,
      translatedKeyRule: translatedKeyRule,
      translatedWordTrap: translatedWordTrap,
      translatedLegalBasis: translatedLegalBasis,
      translatedMnemonicTip: translatedMnemonicTip,
      matchedTerms: matched,
      featuredExaminerCommand: command,
    );
  }

  static List<OskGlossaryTerm> _matchTermsForSlide(OskLessonSlide slide) {
    final Set<String> signSet = slide.relatedSignCodes
        .map((String code) => code.trim().toUpperCase())
        .toSet();
    final String combinedText = '${slide.titlePl} '
            '${slide.bodyParagraphsPl.join(' ')} '
            '${slide.keyRuleHighlightPl} '
            '${slide.wordTrapWarningPl} '
            '${slide.legalBasisPl ?? ''} '
            '${slide.mnemonicTipPl ?? ''}'
        .toLowerCase();

    final List<OskGlossaryTerm> scored = <OskGlossaryTerm>[];
    for (final OskGlossaryTerm term in glossaryTerms) {
      final bool signMatch = term.relatedSignCode != null &&
          signSet.contains(term.relatedSignCode!.toUpperCase());
      final List<String> tokens = term.polishTerm
          .toLowerCase()
          .split(RegExp(r'[^a-ząćęłńóśźż0-9]+'))
          .where((String w) => w.length >= 4)
          .toList(growable: false);
      final bool textMatch =
          tokens.any((String token) => combinedText.contains(token));
      if (signMatch || textMatch) {
        scored.add(term);
      }
      if (scored.length >= 5) break;
    }

    if (scored.isEmpty) {
      return glossaryTerms.take(3).toList(growable: false);
    }
    return scored;
  }

  static OskGlossaryTerm _pickFeaturedCommand(
    OskLessonSlide slide,
    List<OskGlossaryTerm> matched,
  ) {
    for (final OskGlossaryTerm term in matched) {
      if (term.section == OskGlossarySection.examinerCommands) {
        return term;
      }
    }
    final String lower =
        '${slide.titlePl} ${slide.keyRuleHighlightPl}'.toLowerCase();
    final List<OskGlossaryTerm> commands =
        termsForSection(OskGlossarySection.examinerCommands);

    if (lower.contains('mask') ||
        lower.contains('płyn') ||
        lower.contains('olej') ||
        lower.contains('światł')) {
      return commands.firstWhere(
        (OskGlossaryTerm t) => t.id == 'cmd_02',
        orElse: () => commands.first,
      );
    }
    if (lower.contains('parkow') || lower.contains('postój')) {
      return commands.firstWhere(
        (OskGlossaryTerm t) => t.id == 'cmd_11',
        orElse: () => commands.first,
      );
    }
    if (lower.contains('zawr') || lower.contains('skrzyżowan')) {
      return commands.firstWhere(
        (OskGlossaryTerm t) => t.id == 'cmd_09',
        orElse: () => commands.first,
      );
    }
    return commands.first;
  }

  static String _translateSlideText({
    required String polishText,
    required AppLanguage language,
    required List<OskGlossaryTerm> matchedTerms,
    required String prefixLabel,
  }) {
    String working = polishText;
    for (final _BilingualPhraseReplacement rule in _phraseReplacements) {
      if (working.toLowerCase().contains(rule.plPattern)) {
        final String replacement = switch (language) {
          AppLanguage.uk => rule.uk,
          AppLanguage.en => rule.en,
          AppLanguage.de => rule.de,
          AppLanguage.pl => rule.plPattern,
        };
        working = working.replaceAll(
          RegExp(RegExp.escape(rule.plPattern), caseSensitive: false),
          replacement,
        );
      }
    }

    final String termsHint = matchedTerms.isEmpty
        ? ''
        : ' [${matchedTerms.take(2).map((OskGlossaryTerm t) => '${t.polishTerm} = ${t.translationFor(language)}').join(' • ')}]';

    return '$prefixLabel: $working$termsHint';
  }

  static const List<_BilingualPhraseReplacement> _phraseReplacements =
      <_BilingualPhraseReplacement>[
    _BilingualPhraseReplacement(
      plPattern: 'pierwszeństwo przejazdu',
      uk: 'перевага в русі (пріоритет)',
      en: 'right of way (priority)',
      de: 'Vorfahrt',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'droga z pierwszeństwem',
      uk: 'головна дорога (з перевагою)',
      en: 'priority road',
      de: 'Vorfahrtstraße',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'skrzyżowanie równorzędne',
      uk: 'рівнозначне перехрестя (правило правої руки)',
      en: 'uncontrolled intersection (right-hand rule)',
      de: 'gleichrangige Kreuzung (Rechts-vor-Links)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'obszar zabudowany',
      uk: 'населений пункт (ліміт 50 км/год)',
      en: 'built-up area (50 km/h limit)',
      de: 'geschlossene Ortschaft (50 km/h)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'strefa zamieszkania',
      uk: 'житлова зона (20 км/год, пішохід має абсолютну перевагу)',
      en: 'living street / residential zone (20 km/h, pedestrians have full priority)',
      de: 'verkehrsberuhigter Bereich (20 km/h, Fußgänger haben Vorrang)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'przejście dla pieszych',
      uk: 'пішохідний перехід',
      en: 'pedestrian crossing',
      de: 'Fußgängerüberweg',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'zakaz wyprzedzania',
      uk: 'заборона обгону',
      en: 'no overtaking',
      de: 'Überholverbot',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'zatrzymanie',
      uk: 'зупинка (до 1 хвилини)',
      en: 'stopping (up to 1 minute)',
      de: 'Halten (bis 1 Minute)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'postój',
      uk: 'стоянка (понад 1 хвилину)',
      en: 'parking (over 1 minute)',
      de: 'Parken (über 1 Minute)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'zielona strzałka',
      uk: 'зелена стрілка (обов’язкова зупинка перед стоп-лінією)',
      en: 'conditional green arrow (mandatory full stop first)',
      de: 'Grünpfeil (zuerst zwingend anhalten)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'prędkość maksymalna',
      uk: 'максимальна швидкість',
      en: 'maximum speed limit',
      de: 'zulässige Höchstgeschwindigkeit',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'światła mijania',
      uk: 'ближнє світло фар',
      en: 'dipped-beam headlights',
      de: 'Abblendlicht',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'światła drogowe',
      uk: 'дальнє світло фар',
      en: 'high-beam headlights',
      de: 'Fernlicht',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'przejazd kolejowy',
      uk: 'залізничний переїзд',
      en: 'railway level crossing',
      de: 'Bahnübergang',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'autostrada',
      uk: 'автомагістраль (ліміт 140 км/год для кат. B)',
      en: 'motorway (140 km/h limit for cat. B)',
      de: 'Autobahn (140 km/h für Klasse B)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'droga ekspresowa',
      uk: 'швидкісна дорога (120 км/год двосмугова / 100 км/год односмугова)',
      en: 'expressway (120 km/h dual / 100 km/h single carriageway)',
      de: 'Schnellstraße (120 km/h zweibahnig / 100 km/h einbahnig)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'jazda na suwak',
      uk: 'рух за принципом «блискавки» (обов’язковий у заторі)',
      en: 'zipper merge (mandatory in traffic congestion)',
      de: 'Reißverschlussverfahren (bei Stau vorgeschrieben)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'korytarz życia',
      uk: 'коридор життя (рятувальний коридор для спецтранспорту)',
      en: 'emergency corridor (life corridor for rescue vehicles)',
      de: 'Rettungsgasse (für Einsatzfahrzeuge)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'defibrylator aed',
      uk: 'автоматичний зовнішній дефібрилятор (AED)',
      en: 'automated external defibrillator (AED)',
      de: 'automatisierter externer Defibrillator (AED)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'pojazd elektryczny',
      uk: 'електромобіль (EV, високовольтна батарея)',
      en: 'electric vehicle (EV, high-voltage battery)',
      de: 'Elektrofahrzeug (EV, Hochvoltbatterie)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'tachograf',
      uk: 'тахограф (реєстратор часу водіння та відпочинку)',
      en: 'tachograph (driving and rest time recorder)',
      de: 'Fahrtenschreiber (Tachograph)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'recydywa',
      uk: 'рецидив (подвійний штраф за повторне порушення протягом 2 років)',
      en: 'recidivism (double fine for repeat serious offence within 2 years)',
      de: 'Wiederholungstat (doppeltes Bußgeld innerhalb von 2 Jahren)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'strefa ruchu',
      uk: 'зона руху (діють усі правила ПДР)',
      en: 'traffic zone (full Highway Code applies)',
      de: 'Verkehrszone (volle StVO gilt)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'droga wewnętrzna',
      uk: 'внутрішня дорога (прилегла територія)',
      en: 'internal / private road',
      de: 'Privatstraße / innerbetriebliche Straße',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'włączanie się do ruchu',
      uk: 'початок руху / виїзд на дорогу (обов’язково дати дорогу всім)',
      en: 'entering traffic (must yield to all road users)',
      de: 'Einfahren in den fließenden Verkehr (Vorfahrt gewähren)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'zasada ograniczonego zaufania',
      uk: 'принцип обмеженої довіри',
      en: 'principle of limited trust',
      de: 'Grundsatz des eingeschränkten Vertrauens',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'akwaplanacja',
      uk: 'аквапланування (втрата зчеплення на шарі води)',
      en: 'aquaplaning (hydroplaning on wet road)',
      de: 'Aquaplaning (Aufschwimmen auf nasser Fahrbahn)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'martwe pole',
      uk: 'сліпа зона дзеркал',
      en: 'blind spot',
      de: 'toter Winkel',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'okres próbny',
      uk: 'випробувальний термін (2 роки для нового водія)',
      en: 'probationary period (2 years for new drivers)',
      de: 'Probezeit (2 Jahre für Fahranfänger)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'resuscytacja',
      uk: 'серцево-легенева реанімація (30:2)',
      en: 'cardiopulmonary resuscitation (CPR 30:2)',
      de: 'Herz-Lungen-Wiederbelebung (30:2)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'ruch okrężny',
      uk: 'круговий рух (кільце)',
      en: 'roundabout traffic',
      de: 'Kreisverkehr',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'pojazd uprzywilejowany',
      uk: 'транспортний засіб із проблисковим маячком та сиреною',
      en: 'emergency vehicle (with blue lights and siren)',
      de: 'Einsatzfahrzeug mit Sonderrechten (Blaulicht und Martinshorn)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'droga zatrzymania',
      uk: 'зупинний шлях (реакція + гальмування)',
      en: 'stopping distance (reaction + braking)',
      de: 'Anhalteweg (Reaktionsweg + Bremsweg)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'zmiana pasa ruchu',
      uk: 'перестроювання (зміна смуги руху)',
      en: 'lane change',
      de: 'Fahrstreifenwechsel',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'prawo o ruchu drogowym',
      uk: 'Закон «Про дорожній рух» (PoRD)',
      en: 'Polish Road Traffic Act (PoRD)',
      de: 'Polnisches Straßenverkehrsgesetz (PoRD)',
    ),
    _BilingualPhraseReplacement(
      plPattern: 'adas',
      uk: 'системи допомоги водієві ADAS (AEB, LKA, ACC)',
      en: 'ADAS driver assistance systems (AEB, LKA, ACC)',
      de: 'ADAS-Fahrerassistenzsysteme (AEB, LKA, ACC)',
    ),
  ];

  /// Kompletny słownik 144 kluczowych pojęć i komend WORD dla wszystkich 22 modułów.
  static const List<OskGlossaryTerm> glossaryTerms = <OskGlossaryTerm>[
    // =========================================================================
    // SEKCJA 1: NAPISY NA POLSKICH TABLICZKACH POD ZNAKAMI (T-*) — 25 POJĘĆ
    // =========================================================================
    OskGlossaryTerm(
      id: 'plate_01',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Nie dotyczy…',
      phoneticHint: 'nye doh-TI-chi',
      translationUk: 'Не стосується… (виняток із дії знака)',
      translationEn: 'Does not apply to… (exemption from the sign)',
      translationDe: 'Gilt nicht für… (Ausnahme vom Verkehrszeichen)',
      relatedSignCode: 'T-22',
      examContextPl:
          'Wskazuje pojazdy lub służby zwolnione z zakazu (np. Nie dotyczy rowerów / ZTM).',
      examContextUk:
          'Вказує транспортні засоби, на які заборона не поширюється (напр. велосипеди).',
      examContextEn:
          'Indicates vehicles exempt from the restriction (e.g. bicycles, municipal buses).',
      examContextDe:
          'Zeigt Fahrzeuge, die vom Verbot ausgenommen sind (z. B. Fahrräder, Linienbusse).',
    ),
    OskGlossaryTerm(
      id: 'plate_02',
      section: OskGlossarySection.signPlates,
      polishTerm: 'W godz. 8:00–18:00',
      phoneticHint: 'v go-DZHEE-nahkh',
      translationUk: 'У години 8:00–18:00 (час дії знака)',
      translationEn: 'Between 8:00–18:00 (active hours of the sign)',
      translationDe: 'In der Zeit 8:00–18:00 Uhr (Gültigkeitszeitraum)',
      relatedSignCode: 'B-36',
      examContextPl:
          'Poza wskazanymi godzinami zakaz lub ograniczenie ze znaku głównego nie obowiązuje.',
      examContextUk:
          'Поза вказаними годинами заборона або обмеження основного знака не діє.',
      examContextEn:
          'Outside the stated hours, the restriction on the main sign does not apply.',
      examContextDe:
          'Außerhalb der angegebenen Uhrzeiten gilt das Hauptzeichen nicht.',
    ),
    OskGlossaryTerm(
      id: 'plate_03',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Za wyjątkiem mieszkańców',
      phoneticHint: 'za vi-YONT-kyem myesh-KAN-tsoof',
      translationUk: 'За винятком мешканців',
      translationEn: 'Except residents',
      translationDe: 'Anlieger frei (ausgenommen Anwohner)',
      relatedSignCode: 'B-1',
      examContextPl:
          'Kursant na egzaminie WORD NIE może wjechać za ten znak, bo nie jest mieszkańcem.',
      examContextUk:
          'На іспиті WORD заїжджати за цей знак ЗАБОРОНЕНО — ви не є мешканцем.',
      examContextEn:
          'During the WORD exam you MUST NOT enter past this sign as you are not a resident.',
      examContextDe:
          'In der WORD-Prüfung dürfen Sie hier NICHT einfahren, da Sie kein Anwohner sind.',
    ),
    OskGlossaryTerm(
      id: 'plate_04',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Droga wewnętrzna',
      phoneticHint: 'DRO-ga vev-NEN-trzna',
      translationUk: 'Внутрішня дорога (не є дорогою загального користування)',
      translationEn: 'Internal road (private / non-public road)',
      translationDe: 'Privatweg / Innerbetriebliche Straße',
      relatedSignCode: 'D-46',
      examContextPl:
          'Wyjeżdżając z drogi wewnętrznej na drogę publiczną włączasz się do ruchu — ustąp wszystkim.',
      examContextUk:
          'Виїжджаючи з внутрішньої дороги на публічну, ви в’їжджаєте в рух — поступіться всім.',
      examContextEn:
          'Leaving an internal road means joining traffic — you must yield to everyone.',
      examContextDe:
          'Beim Ausfahren aus einer wewnętrzna-Straße fügen Sie sich in den Verkehr ein — Vorfahrt gewähren.',
    ),
    OskGlossaryTerm(
      id: 'plate_05',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Strefa ruchu',
      phoneticHint: 'STRE-fa ROO-khoo',
      translationUk: 'Зона руху (діють усі правила ПДР)',
      translationEn: 'Traffic zone (full Highway Code rules apply)',
      translationDe: 'Verkehrszone (vollständige StVO gilt)',
      relatedSignCode: 'D-52',
      examContextPl:
          'Na parkingach centrów handlowych ze znakiem D-52 obowiązują skrzyżowania równorzędne i znaki.',
      examContextUk:
          'На паркінгах зі знаком D-52 діють правила рівнозначних перехресть та всі знаки.',
      examContextEn:
          'In shopping mall car parks with D-52, standard right-hand priority and signs apply.',
      examContextDe:
          'Auf Parkplätzen mit D-52 gelten alle StVO-Regeln und Rechts-vor-Links.',
    ),
    OskGlossaryTerm(
      id: 'plate_06',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Koniec',
      phoneticHint: 'KO-nyets',
      translationUk: 'Кінець (дії знака або зони)',
      translationEn: 'End (of restriction or zone)',
      translationDe: 'Ende (einer Beschränkung oder Zone)',
      relatedSignCode: 'D-41',
      examContextPl:
          'Słowo „Koniec” na białej lub przekreślonej tabliczce odwołuje wcześniejszy nakaz lub strefę.',
      examContextUk:
          'Слово «Koniec» скасовує дію попереднього обмеження або зони.',
      examContextEn:
          'The word “Koniec” cancels the preceding restriction or special zone.',
      examContextDe:
          'Das Wort „Koniec“ hebt die vorherige Beschränkung oder Zone auf.',
    ),
    OskGlossaryTerm(
      id: 'plate_07',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Wyjazd z budowy',
      phoneticHint: 'VI-yazd z boo-DO-vi',
      translationUk: 'Виїзд із будівництва (увага: вантажівки)',
      translationEn: 'Construction site exit (watch for trucks)',
      translationDe: 'Baustellenausfahrt (Achtung LKW)',
      relatedSignCode: 'A-30',
      examContextPl:
          'Ostrzega przed ciężkimi pojazdami wyjeżdżającymi z placu budowy oraz zanieczyszczeniem jezdni.',
      examContextUk:
          'Попереджає про виїзд важкої будівельної техніки та можливий бруд на дорозі.',
      examContextEn:
          'Warns of heavy trucks exiting a construction site and mud on the road.',
      examContextDe:
          'Warnt vor ausfahrenden Baufahrzeugen und möglicher Fahrbahnverschmutzung.',
    ),
    OskGlossaryTerm(
      id: 'plate_08',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Nie dotyczy służb miejskich',
      phoneticHint: 'nye doh-TI-chi swoozhb MYEY-skikh',
      translationUk: 'Не стосується міських служб',
      translationEn: 'Does not apply to municipal services',
      translationDe: 'Gilt nicht für städtische Dienste',
      relatedSignCode: 'B-2',
      examContextPl:
          'Zwolnienie dotyczy wyłącznie pojazdów komunalnych (np. śmieciarek, pługów) — nie zwykłych aut.',
      examContextUk:
          'Виняток стосується лише комунального транспорту, а не звичайних легкових авто.',
      examContextEn:
          'Applies strictly to municipal service vehicles, never to regular passenger cars.',
      examContextDe:
          'Gilt nur für kommunale Dienstfahrzeuge, nicht für normale PKW.',
    ),
    OskGlossaryTerm(
      id: 'plate_09',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Nie dotyczy zaopatrzenia',
      phoneticHint: 'nye doh-TI-chi za-o-pa-TSHE-nya',
      translationUk: 'Не стосується доставки товарів',
      translationEn: 'Does not apply to deliveries',
      translationDe: 'Lieferverkehr frei',
      relatedSignCode: 'B-1',
      examContextPl:
          'Samochód egzaminacyjny WORD nie jest zaopatrzeniem — nie wolno wjeżdżać.',
      examContextUk:
          'Екзаменаційне авто WORD не є доставкою — в’їзд заборонено.',
      examContextEn:
          'An exam car is not a delivery vehicle — entering is a major exam failure.',
      examContextDe:
          'Ein Prüfungsfahrzeug ist kein Lieferverkehr — Einfahrt verboten.',
    ),
    OskGlossaryTerm(
      id: 'plate_10',
      section: OskGlossarySection.signPlates,
      polishTerm: 'W dni robocze',
      phoneticHint: 'v dnee ro-BO-cheh',
      translationUk: 'У робочі дні (понеділок–п’ятниця, інколи субота)',
      translationEn: 'On working days (Mon–Fri, check local holidays)',
      translationDe: 'Werktags (Montag bis Freitag/Samstag)',
      relatedSignCode: 'B-35',
      examContextPl:
          'W Polsce za dni robocze uznaje się dni od poniedziałku do soboty niebędące świętami.',
      examContextUk:
          'У Польщі робочими днями вважаються дні з понеділка по суботу, крім державних свят.',
      examContextEn:
          'In Polish law, working days include Monday through Saturday except public holidays.',
      examContextDe:
          'In Polen gelten Montag bis Samstag (außer Feiertage) als Werktage.',
    ),
    OskGlossaryTerm(
      id: 'plate_11',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Nie dotyczy autobusów',
      phoneticHint: 'nye doh-TI-chi a-oo-to-BOO-soof',
      translationUk: 'Не стосується автобусів',
      translationEn: 'Does not apply to buses',
      translationDe: 'Linienbusse / Busse frei',
      relatedSignCode: 'B-2',
      examContextPl:
          'Częste przy wjazdach na buspasy lub śluzy autobusowe — auto kat. B ma zakaz wjazdu.',
      examContextUk:
          'Часто біля в’їзду на смугу для автобусів — легковому авто кат. B в’їзд заборонено.',
      examContextEn:
          'Common at bus gates — category B passenger cars are strictly prohibited.',
      examContextDe:
          'Häufig an Busspuren/Busschleusen — für PKW der Klasse B verboten.',
    ),
    OskGlossaryTerm(
      id: 'plate_12',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Nie dotyczy rowerów',
      phoneticHint: 'nye doh-TI-chi ro-VE-roof',
      translationUk: 'Не стосується велосипедів (контрсмуга / проїзд)',
      translationEn: 'Does not apply to bicycles (contraflow allowed)',
      translationDe: 'Radfahrer frei',
      relatedSignCode: 'T-22',
      examContextPl:
          'Na ulicy jednokierunkowej spodziewaj się rowerzysty jadącego z naprzeciwka.',
      examContextUk:
          'На односторонній вулиці очікуйте велосипедиста, що їде вам назустріч.',
      examContextEn:
          'On a one-way street, expect cyclists riding toward you in the opposite direction.',
      examContextDe:
          'In einer Einbahnstraße müssen Sie mit entgegenkommenden Radfahrern rechnen.',
    ),
    OskGlossaryTerm(
      id: 'plate_13',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Płatny / Strefa płatnego parkowania',
      phoneticHint: 'PWAT-ni / STRE-fa pwat-NE-go',
      translationUk: 'Платне паркування / Зона платного паркування',
      translationEn: 'Paid parking / Paid parking zone',
      translationDe: 'Gebührenpflichtig / Parkraumbewirtschaftungszone',
      relatedSignCode: 'D-44',
      examContextPl:
          'Informuje o obowiązku opłaty za postój w parkomacie lub aplikacji.',
      examContextUk:
          'Інформує про необхідність оплати стоянки в паркоматі або додатку.',
      examContextEn:
          'Indicates that parking fees apply via ticket machine or mobile app.',
      examContextDe:
          'Weist auf gebührenpflichtiges Parken am Automaten oder per App hin.',
    ),
    OskGlossaryTerm(
      id: 'plate_14',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Dla inwalidów / Osób niepełnosprawnych',
      phoneticHint: 'dla een-va-LEE-doof',
      translationUk: 'Для осіб з інвалідністю (копія/місце P-24)',
      translationEn: 'For persons with disabilities (disabled bay)',
      translationDe: 'Für Schwerbehinderte (Behindertenparkplatz)',
      relatedSignCode: 'T-29',
      examContextPl:
          'Parkowanie bez karty parkingowej grozi wysokim mandatem (1200 zł) i odholowaniem.',
      examContextUk:
          'Паркування без спеціальної картки загрожує високим штрафом та евакуацією.',
      examContextEn:
          'Parking without a valid disability badge results in a heavy fine and towing.',
      examContextDe:
          'Parken ohne gültigen Ausweis führt zu hohem Bußgeld und Abschleppen.',
    ),
    OskGlossaryTerm(
      id: 'plate_15',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Odholowanie na koszt właściciela',
      phoneticHint: 'od-kho-lo-VA-nye na kosht vwa-shchee-CHYE-la',
      translationUk: 'Евакуація авто за рахунок власника',
      translationEn: 'Vehicle will be towed at owner’s expense',
      translationDe: 'Abschleppen auf Kosten des Halters',
      relatedSignCode: 'T-24',
      examContextPl:
          'Tabliczka T-24 pod B-35/B-36 oznacza natychmiastowe odholowanie źle zaparkowanego auta.',
      examContextUk:
          'Табличка T-24 означає примусову евакуацію неправильно припаркованого авто.',
      examContextEn:
          'Plate T-24 under a no-parking sign warns of immediate towing at owner expense.',
      examContextDe:
          'Zusatzzeichen T-24 warnt vor sofortigem Abschleppen auf Kosten des Halters.',
    ),
    OskGlossaryTerm(
      id: 'plate_16',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Kontrola prędkości / Fotoradar',
      phoneticHint: 'kon-TRO-la prend-KOSH-chee',
      translationUk: 'Контроль швидкості / Фоторадар',
      translationEn: 'Speed check / Speed camera',
      translationDe: 'Geschwindigkeitskontrolle / Radarkontrolle',
      relatedSignCode: 'D-51',
      examContextPl:
          'Znak D-51 ostrzega o automatycznej kontroli prędkości na danym odcinku drogi.',
      examContextUk:
          'Знак D-51 попереджає про автоматичний контроль швидкості на ділянці.',
      examContextEn:
          'Sign D-51 warns of automated speed enforcement ahead.',
      examContextDe:
          'Zeichen D-51 warnt vor automatischer Geschwindigkeitsüberwachung.',
    ),
    OskGlossaryTerm(
      id: 'plate_17',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Odcinkowy pomiar prędkości',
      phoneticHint: 'od-cheen-KO-vi PO-myar',
      translationUk: 'Секційне вимірювання середньої швидкості',
      translationEn: 'Average speed check zone',
      translationDe: 'Abschnittsgeschwindigkeitskontrolle (Section Control)',
      relatedSignCode: 'D-51a',
      examContextPl:
          'Kamery liczą średnią prędkość przejazdu między bramką początkową a końcową.',
      examContextUk:
          'Камери обчислюють середню швидкість руху між початком і кінцем ділянки.',
      examContextEn:
          'Cameras calculate your average speed between the start and end gates.',
      examContextDe:
          'Kameras berechnen Ihre Durchschnittsgeschwindigkeit zwischen Start und Ende.',
    ),
    OskGlossaryTerm(
      id: 'plate_18',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Śliska nawierzchnia / Gołoledź',
      phoneticHint: 'SHLEE-ska na-VYERZKH-nya',
      translationUk: 'Слизьке покриття / Ожеледиця',
      translationEn: 'Slippery road surface / Black ice',
      translationDe: 'Schleudergefahr / Glatteis',
      relatedSignCode: 'A-15',
      examContextPl:
          'Wymaga zmniejszenia prędkości i unikania gwałtownego hamowania lub skrętu.',
      examContextUk:
          'Вимагає зменшити швидкість та уникати різкого гальмування чи поворотів.',
      examContextEn:
          'Requires reducing speed and avoiding sudden braking or sharp steering.',
      examContextDe:
          'Erfordert Tempo reduzieren und ruckartiges Bremsen oder Lenken vermeiden.',
    ),
    OskGlossaryTerm(
      id: 'plate_19',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Uwaga! Zmiana organizacji ruchu',
      phoneticHint: 'oo-VA-ga ZMYA-na or-ga-nee-ZA-tsyee',
      translationUk: 'Увага! Зміна організації руху',
      translationEn: 'Attention! Changed traffic layout',
      translationDe: 'Achtung! Geänderte Verkehrsführung',
      relatedSignCode: 'A-30',
      examContextPl:
          'Częste na trasach egzaminacyjnych WORD przy remontach — patrz uważnie na żółte linie.',
      examContextUk:
          'Часто на маршрутах WORD під час ремонтів — уважно стежте за жовтою розміткою.',
      examContextEn:
          'Common on WORD exam routes during roadworks — follow yellow temporary markings.',
      examContextDe:
          'Häufig bei Baustellen auf WORD-Routen — gelbe Markierungen beachten.',
    ),
    OskGlossaryTerm(
      id: 'plate_20',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Objazd',
      phoneticHint: 'OB-yazd',
      translationUk: 'Об’їзд (помаранчеві знаки F-9)',
      translationEn: 'Detour / Diversion',
      translationDe: 'Umleitung',
      relatedSignCode: 'F-9',
      examContextPl:
          'Pomarańczowe tablice wyznaczają tymczasową trasę objazdu podczas zamknięcia drogi.',
      examContextUk:
          'Помаранчеві таблички вказують тимчасовий маршрут об’їзду перекритої дороги.',
      examContextEn:
          'Orange signs mark a temporary detour route when a road is closed.',
      examContextDe:
          'Orangefarbene Schilder weisen auf eine vorübergehende Umleitung hin.',
    ),
    OskGlossaryTerm(
      id: 'plate_21',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Droga bez przejazdu / Ślepa ulica',
      phoneticHint: 'DRO-ga bez psheh-YAZ-doo',
      translationUk: 'Тупик (дорога без наскрізного проїзду)',
      translationEn: 'Dead end / No through road',
      translationDe: 'Sackgasse',
      relatedSignCode: 'D-4a',
      examContextPl:
          'Wjazd jest dozwolony, ale na końcu musisz zawrócić.',
      examContextUk:
          'В’їзд дозволений, але в кінці вулиці доведеться розвернутися.',
      examContextEn:
          'Entry is permitted, but there is no through exit at the end.',
      examContextDe:
          'Einfahrt erlaubt, aber am Ende müssen Sie wenden.',
    ),
    OskGlossaryTerm(
      id: 'plate_22',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Nie dotyczy pojazdów elektrycznych (EV)',
      phoneticHint: 'nye doh-TI-chi eh-lek-TRICH-nikh',
      translationUk: 'Не стосується електромобілів',
      translationEn: 'Does not apply to electric vehicles',
      translationDe: 'Elektrofahrzeuge frei',
      relatedSignCode: 'D-18a',
      examContextPl:
          'Dotyczy wyłącznie pojazdów z zielonymi tablicami rejestracyjnymi (zeroemisyjnych).',
      examContextUk:
          'Стосується виключно авто з зеленими номерами (електромобілів).',
      examContextEn:
          'Applies only to zero-emission vehicles with green license plates.',
      examContextDe:
          'Gilt nur für reine Elektrofahrzeuge mit grünem Kennzeichen.',
    ),
    OskGlossaryTerm(
      id: 'plate_23',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Zakaz zawracania nie dotyczy skrzyżowania',
      phoneticHint: 'ZA-kaz za-vra-TSA-nya',
      translationUk: 'Заборона розвороту діє до перехрестя',
      translationEn: 'No U-turn applies up to the intersection',
      translationDe: 'Wendeverbot gilt bis zur nächsten Kreuzung',
      relatedSignCode: 'B-23',
      examContextPl:
          'Znak B-23 zabrania zawracania do najbliższego skrzyżowania włącznie.',
      examContextUk:
          'Знак B-23 забороняє розворот аж до найближчого перехрестя включно.',
      examContextEn:
          'Sign B-23 prohibits U-turns up to and including the next intersection.',
      examContextDe:
          'Zeichen B-23 verbietet das Wenden bis einschließlich der nächsten Kreuzung.',
    ),
    OskGlossaryTerm(
      id: 'plate_24',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Ustąp pierwszeństwa na zwężonym odcinku',
      phoneticHint: 'OO-stomp pyerv-SHEN-stva',
      translationUk: 'Поступіться дорогою на вузькій ділянці',
      translationEn: 'Give way to oncoming traffic on narrow section',
      translationDe: 'Vorrang des Gegenverkehrs',
      relatedSignCode: 'B-31',
      examContextPl:
          'B-31 nakazuje ustąpić pojazdowi nadjeżdżającemu z przeciwka przed wjazdem w zwężenie.',
      examContextUk:
          'B-31 зобов’язує пропустити зустрічний транспорт перед звуженням дороги.',
      examContextEn:
          'B-31 requires yielding to oncoming traffic before entering a narrow section.',
      examContextDe:
          'B-31 verpflichtet zum Warten vor einer Engstelle bei Gegenverkehr.',
    ),
    OskGlossaryTerm(
      id: 'plate_25',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Tylko dla pojazdów z identyfikatorem',
      phoneticHint: 'TIL-ko dla po-YAZ-doof z ee-den-ti-fee-ka-TO-rem',
      translationUk: 'Тільки для авто зі спеціальною перепусткою',
      translationEn: 'Permit holders only',
      translationDe: 'Nur mit Sondergenehmigung / Ausweis',
      relatedSignCode: 'B-1',
      examContextPl:
          'Bez widocznego identyfikatora za szybą wjazd za taki znak kończy egzamin wynikiem negatywnym.',
      examContextUk:
          'Без перепустки під склом в’їзд за цей знак означає негативний результат іспиту.',
      examContextEn:
          'Entering without the required permit causes an immediate practical exam fail.',
      examContextDe:
          'Einfahrt ohne gültigen Ausweis führt zum sofortigen Nichtbestehen.',
    ),

    // =========================================================================
    // SEKCJA 2: KOMENDY EGZAMINATORA PODCZAS EGZAMINU WORD — 25 KOMEND
    // =========================================================================
    OskGlossaryTerm(
      id: 'cmd_01',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę przygotować pojazd do jazdy.',
      phoneticHint: 'PRO-sheh pshi-go-TO-vach PO-yazd do YAZ-di',
      translationUk: 'Будь ласка, підготуйте автомобіль до руху.',
      translationEn: 'Please prepare the vehicle for driving.',
      translationDe: 'Bitte machen Sie das Fahrzeug fahrbereit.',
      examContextPl:
          'Ustaw fotel, zagłówek, lusterka, zapnij pasy bezpieczeństwa i włącz światła mijania.',
      examContextUk:
          'Відрегулюйте сидіння, підголівник, дзеркала, пристебніть ремінь і увімкніть ближнє світло.',
      examContextEn:
          'Adjust seat, headrest, mirrors, fasten seatbelt, and turn on dipped headlights.',
      examContextDe:
          'Sitz, Kopfstütze und Spiegel einstellen, anschnallen und Abblendlicht einschalten.',
    ),
    OskGlossaryTerm(
      id: 'cmd_02',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę wskazać i sprawdzić poziom oleju silnikowego.',
      phoneticHint: 'PRO-sheh fSKA-zach ee SPRAVDZ-eech PO-zyom o-LE-yoo',
      translationUk: 'Будь ласка, покажіть та перевірте рівень моторної оливи.',
      translationEn: 'Please point to and check the engine oil level.',
      translationDe: 'Bitte zeigen und prüfen Sie den Motorölstand.',
      examContextPl:
          'Wyjmij bagnet, wytrzyj go, włóż ponownie, wyjmij i sprawdź stan między MIN a MAX.',
      examContextUk:
          'Витягніть щуп, протріть, вставте знову і перевірте рівень між мітками MIN та MAX.',
      examContextEn:
          'Pull out the dipstick, wipe it clean, reinsert it, and check between MIN and MAX.',
      examContextDe:
          'Ölmessstab herausziehen, abwischen, erneut einstecken und Stand zwischen MIN/MAX prüfen.',
    ),
    OskGlossaryTerm(
      id: 'cmd_03',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę włączyć światła drogowe oraz przeciwmgłowe tylne.',
      phoneticHint: 'PRO-sheh VWON-chich SHFYA-twa dro-GO-veh',
      translationUk: 'Будь ласка, увімкніть дальнє світло та задні протитуманні фари.',
      translationEn: 'Please switch on high-beam and rear fog lights.',
      translationDe: 'Bitte schalten Sie das Fernlicht und die Nebelschlussleuchte ein.',
      examContextPl:
          'Włącz zapłon i światła mijania, następnie przełącz na drogowe oraz przeciwmgłowe tylne.',
      examContextUk:
          'Увімкніть запалювання і ближнє світло, потім дальнє та задню протитуманну фару.',
      examContextEn:
          'Turn on ignition and dipped beams first, then high beams and rear fog light.',
      examContextDe:
          'Zündung und Abblendlicht einschalten, danach Fernlicht und Nebelschlussleuchte.',
    ),
    OskGlossaryTerm(
      id: 'cmd_04',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę włączyć światła awaryjne i sygnał dźwiękowy.',
      phoneticHint: 'PRO-sheh VWON-chich SHFYA-twa a-va-RIY-neh',
      translationUk: 'Будь ласка, увімкніть аварійну сигналізацію та звуковий сигнал.',
      translationEn: 'Please turn on the hazard lights and sound the horn.',
      translationDe: 'Bitte schalten Sie die Warnblinkanlage ein und hupen Sie.',
      examContextPl:
          'Czerwony przycisk z trójkątem na desce rozdzielczej oraz krótki klakson na kierownicy.',
      examContextUk:
          'Червона кнопка з трикутником на панелі та коротке натискання клаксона на кермі.',
      examContextEn:
          'Red triangle button on the dashboard and a brief press on the steering wheel horn.',
      examContextDe:
          'Roter Dreieck-Schalter am Armaturenbrett und kurzes Betätigen der Hupe.',
    ),
    OskGlossaryTerm(
      id: 'cmd_05',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę płynnie ruszyć i jechać pasem ruchu po łuku.',
      phoneticHint: 'PRO-sheh PWIN-nye ROO-shich',
      translationUk: 'Будь ласка, плавно рушайте і їдьте по смузі по дузі.',
      translationEn: 'Please pull away smoothly and drive along the curved lane.',
      translationDe: 'Bitte fahren Sie sanft an und folgen Sie dem Bogen in der Spur.',
      examContextPl:
          'Zadanie na placu: jazda do przodu i do tyłu pasem bez najechania na linie i potrącenia pachołków.',
      examContextUk:
          'Завдання на майданчику: рух вперед і назад без наїзду на лінії та збивання конусів.',
      examContextEn:
          'Yard task: drive forward and reverse in the lane without touching lines or cones.',
      examContextDe:
          'Platzaufgabe: Vorwärts- und Rückwärtsfahren im Bogen ohne Linien/Pylonen zu berühren.',
    ),
    OskGlossaryTerm(
      id: 'cmd_06',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę ruszyć na wzniesieniu z użyciem hamulca awaryjnego.',
      phoneticHint: 'PRO-sheh ROO-shich na vznye-SHYE-nyoo',
      translationUk: 'Будь ласка, рушайте на підйомі з використанням ручного гальма.',
      translationEn: 'Please perform a hill start using the handbrake.',
      translationDe: 'Bitte fahren Sie am Berg mit der Handbremse an.',
      examContextPl:
          'Auto nie może cofnąć się o więcej niż 20 cm ani zgasnąć.',
      examContextUk:
          'Автомобіль не може відкотитися більш ніж на 20 см і двигун не повинен заглохнути.',
      examContextEn:
          'The car must not roll back more than 20 cm and the engine must not stall.',
      examContextDe:
          'Das Fahrzeug darf max. 20 cm zurückrollen und der Motor darf nicht absterben.',
    ),
    OskGlossaryTerm(
      id: 'cmd_07',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Na najbliższym skrzyżowaniu proszę skręcić w lewo.',
      phoneticHint: 'na nay-BLEESH-shim skshi-zho-VA-nyoo PRO-sheh SKREN-cheech v LE-vo',
      translationUk: 'На найближчому перехресті, будь ласка, поверніть ліворуч.',
      translationEn: 'At the next intersection, please turn left.',
      translationDe: 'An der nächsten Kreuzung biegen Sie bitte links ab.',
      examContextPl:
          'Włącz lewy kierunkowskaz, zbliż się do osi jezdni (lub lewej krawędzi na jednokierunkowej) i ustąp jadącym z przeciwka.',
      examContextUk:
          'Увімкніть лівий поворотник, займіть крайнє ліве положення і пропустіть зустрічних.',
      examContextEn:
          'Signal left, position near the center line (or left edge if one-way), and yield to oncoming traffic.',
      examContextDe:
          'Links blinken, einordnen und dem Gegenverkehr Vorfahrt gewähren.',
    ),
    OskGlossaryTerm(
      id: 'cmd_08',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Na najbliższym skrzyżowaniu proszę skręcić w prawo.',
      phoneticHint: 'na nay-BLEESH-shim skshi-zho-VA-nyoo PRO-sheh SKREN-cheech v PRA-vo',
      translationUk: 'На найближчому перехресті, будь ласка, поверніть праворуч.',
      translationEn: 'At the next intersection, please turn right.',
      translationDe: 'An der nächsten Kreuzung biegen Sie bitte rechts ab.',
      examContextPl:
          'Sprawdź prawe lusterko i martwe pole pod kątem rowerzystów i pieszych na przejściu.',
      examContextUk:
          'Перевірте праве дзеркало і сліпу зону щодо велосипедистів та пішоходів.',
      examContextEn:
          'Check your right mirror and blind spot for cyclists and pedestrians.',
      examContextDe:
          'Rechten Spiegel und toten Winkel auf Radfahrer und Fußgänger prüfen.',
    ),
    OskGlossaryTerm(
      id: 'cmd_09',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę zawrócić z wykorzystaniem infrastruktury drogowej.',
      phoneticHint: 'PRO-sheh za-VROO-cheech z vi-ko-shis-TA-nyem',
      translationUk: 'Будь ласка, розверніться з використанням дорожньої інфраструктури.',
      translationEn: 'Please make a U-turn using the road infrastructure (driveway/bay).',
      translationDe: 'Bitte wenden Sie unter Nutzung der Straßeninfrastruktur (Einfahrt/Bucht).',
      examContextPl:
          'Możesz użyć wjazdu do bramy, zatoki lub drogi poprzecznej z użyciem biegu wstecznego — unikaj zakazów.',
      examContextUk:
          'Використайте заїзд у двір або бічну дорогу із застосуванням задньої передачі.',
      examContextEn:
          'Use a driveway, bay, or side road with reverse gear if needed — watch for no-entry signs.',
      examContextDe:
          'Nutzen Sie eine Einfahrt, Bucht oder Seitenstraße mit Rückwärtsgang — Schilder beachten.',
    ),
    OskGlossaryTerm(
      id: 'cmd_10',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę wykonać parkowanie równoległe.',
      phoneticHint: 'PRO-sheh vi-KO-nach par-ko-VA-nye roov-no-LEG-weh',
      translationUk: 'Будь ласка, виконайте паралельне паркування.',
      translationEn: 'Please perform parallel parking.',
      translationDe: 'Bitte parken Sie längs (parallel) ein.',
      examContextPl:
          'Wjeżdżasz tyłem między zaparkowane auta wzdłuż krawężnika. Masz prawo do 1 korekty.',
      examContextUk:
          'Заїзд заднім ходом уздовж бордюру між припаркованими авто (дозволена 1 корекція).',
      examContextEn:
          'Reverse into a space parallel to the curb. One corrective maneuver is allowed.',
      examContextDe:
          'Rückwärts parallel zum Bordstein einparken. Eine Korrektur ist erlaubt.',
    ),
    OskGlossaryTerm(
      id: 'cmd_11',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę wykonać parkowanie prostopadłe przodem lub tyłem.',
      phoneticHint: 'PRO-sheh vi-KO-nach par-ko-VA-nye pros-to-PAD-weh',
      translationUk: 'Будь ласка, виконайте перпендикулярне паркування передом або задом.',
      translationEn: 'Please perform perpendicular parking (forward or reverse).',
      translationDe: 'Bitte parken Sie quer (vorwärts oder rückwärts) ein.',
      examContextPl:
          'Ustaw pojazd równolegle do linii stanowiska, nie przekraczając linii wyznaczających miejsce.',
      examContextUk:
          'Поставте авто рівно між лініями паркомісця, не наїжджаючи на розмітку.',
      examContextEn:
          'Center the car cleanly between the bay lines without crossing them.',
      examContextDe:
          'Fahrzeug mittig zwischen den Markierungslinien abstellen.',
    ),
    OskGlossaryTerm(
      id: 'cmd_12',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę wykonać parkowanie skośne.',
      phoneticHint: 'PRO-sheh vi-KO-nach par-ko-VA-nye SKOSH-neh',
      translationUk: 'Будь ласка, виконайте діагональне (під кутом) паркування.',
      translationEn: 'Please perform angle (diagonal) parking.',
      translationDe: 'Bitte parken Sie schräg ein.',
      examContextPl:
          'Zazwyczaj wykonywane przodem w wyznaczone skośne stanowisko z kierunkowskazem.',
      examContextUk:
          'Зазвичай виконується передом під кутом із увімкненим поворотником.',
      examContextEn:
          'Usually performed driving forward into an angled bay while signaling.',
      examContextDe:
          'Wird meist vorwärts in eine Schrägparkbucht mit Blinker ausgeführt.',
    ),
    OskGlossaryTerm(
      id: 'cmd_13',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę zahamować we wskazanym miejscu.',
      phoneticHint: 'PRO-sheh za-kha-MO-vach ve fska-ZA-nim MYEY-stsoo',
      translationUk: 'Будь ласка, загальмуйте у вказаному місці.',
      translationEn: 'Please brake and stop at the indicated spot.',
      translationDe: 'Bitte bremsen Sie an der angegebenen Stelle.',
      examContextPl:
          'Hamuj płynnie, z odpowiednim wyprzedzeniem, pamiętając o sprawdzeniu lusterka wstecznego.',
      examContextUk:
          'Гальмуйте плавно та завчасно, обов’язково подивіться у дзеркало заднього виду.',
      examContextEn:
          'Brake smoothly in good time and check your rear-view mirror first.',
      examContextDe:
          'Gleichmäßig und rechtzeitig bremsen, dabei Innenspiegel beobachten.',
    ),
    OskGlossaryTerm(
      id: 'cmd_14',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Na rondzie proszę pojechać drugim zjazdem (prosto).',
      phoneticHint: 'na RON-dzheh PRO-sheh po-YE-khach DROO-geem ZYAZ-dem',
      translationUk: 'На кільці їдьте другим з’їздом (прямо).',
      translationEn: 'At the roundabout, take the second exit (straight ahead).',
      translationDe: 'Im Kreisverkehr nehmen Sie bitte die zweite Ausfahrt (geradeaus).',
      examContextPl:
          'Nie włączaj kierunkowskazu przed wjazdem na rondo; włącz prawy dopiero po minięciu 1. zjazdu.',
      examContextUk:
          'Не вмикайте поворотник перед в’їздом на кільце; увімкніть правий перед своїм з’їздом.',
      examContextEn:
          'Do not signal before entering; signal right only after passing the 1st exit.',
      examContextDe:
          'Vor der Einfahrt nicht blinken; erst nach der 1. Ausfahrt rechts blinken.',
    ),
    OskGlossaryTerm(
      id: 'cmd_15',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę zmienić pas ruchu na lewy / prawy.',
      phoneticHint: 'PRO-sheh ZMYE-neech pas ROO-khoo',
      translationUk: 'Будь ласка, перестройтесь на ліву / праву смугу.',
      translationEn: 'Please change lanes to the left / right.',
      translationDe: 'Bitte wechseln Sie auf den linken / rechten Fahrstreifen.',
      examContextPl:
          'Zasada: Lusterko → Kierunkowskaz → Martwe pole (rzut oka przez ramię) → Płynna zmiana pasa.',
      examContextUk:
          'Правило: Дзеркало → Поворотник → Сліпа зона (погляд через плече) → Маневр.',
      examContextEn:
          'Mirror → Signal → Shoulder check (blind spot) → Smooth lane change.',
      examContextDe:
          'Spiegel → Blinker → Schulterblick (toter Winkel) → Spurwechsel.',
    ),
    OskGlossaryTerm(
      id: 'cmd_16',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę wyprzedzić pojazd jadący przed nami.',
      phoneticHint: 'PRO-sheh vi-PSHE-dzeech PO-yazd',
      translationUk: 'Будь ласка, обженіть транспортний засіб попереду.',
      translationEn: 'Please overtake the vehicle ahead of us.',
      translationDe: 'Bitte überholen Sie das vorausfahrende Fahrzeug.',
      examContextPl:
          'Sprawdź czy nie ma znaku B-25, linii ciągłej P-4 ani przejścia dla pieszych!',
      examContextUk:
          'Перевірте, чи немає знаку B-25, суцільної лінії P-4 або пішохідного переходу!',
      examContextEn:
          'Verify there is no B-25 sign, solid line P-4, or pedestrian crossing ahead!',
      examContextDe:
          'Prüfen Sie auf Überholverbot B-25, durchgezogene Linie P-4 oder Zebrastreifen!',
    ),
    OskGlossaryTerm(
      id: 'cmd_17',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę ominąć przeszkodę na naszym pasie.',
      phoneticHint: 'PRO-sheh o-MEE-nonch pshesh-KO-deh',
      translationUk: 'Будь ласка, об’їдьте перешкоду на нашій смузі.',
      translationEn: 'Please pass around the obstacle in our lane.',
      translationDe: 'Bitte umfahren Sie das Hindernis auf unserem Fahrstreifen.',
      examContextPl:
          'Zachowaj bezpieczny odstęp (min. 1 m od roweru/pieszych) i użyj kierunkowskazu przy zmianie toru.',
      examContextUk:
          'Зберігайте безпечний інтервал (мін. 1 м від велосипеда) і ввімкніть поворотник.',
      examContextEn:
          'Keep safe lateral distance (min. 1 m from cyclists) and signal if crossing lane lines.',
      examContextDe:
          'Sicherheitsabstand halten (min. 1 m zu Radfahrern) und bei Spurwechsel blinken.',
    ),
    OskGlossaryTerm(
      id: 'cmd_18',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę rozwinąć prędkość dopuszczalną na tym odcinku.',
      phoneticHint: 'PRO-sheh roz-VEE-nonch PREND-koshch',
      translationUk: 'Будь ласка, наберіть дозволену на цій ділянці швидкість.',
      translationEn: 'Please accelerate to the permitted speed on this stretch.',
      translationDe: 'Bitte beschleunigen Sie auf die hier zulässige Geschwindigkeit.',
      examContextPl:
          'Zbyt wolna jazda bez powodu utrudnia ruch i jest błędem (tzw. brak dynamiki jazdy).',
      examContextUk:
          'Надто повільна їзда без причини створює перешкоду та є помилкою на іспиті.',
      examContextEn:
          'Driving unnecessarily slow impedes traffic and is penalized as lack of dynamics.',
      examContextDe:
          'Unnötig langsames Fahren behindert den Verkehr und wird als Fehler gewertet.',
    ),
    OskGlossaryTerm(
      id: 'cmd_19',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę jechać zgodnie z kierunkiem nakazanym znakami.',
      phoneticHint: 'PRO-sheh YE-khach ZGOD-nye z kye-ROON-kyem',
      translationUk: 'Будь ласка, їдьте відповідно до напрямку, вказаного знаками.',
      translationEn: 'Please follow the direction mandated by the road signs.',
      translationDe: 'Bitte fahren Sie entsprechend den vorgeschriebenen Richtungspfeilen.',
      examContextPl:
          'Kiedy egzaminator nic nie mówi, zawsze jedziesz prosto — chyba że znak C-* nakazuje inaczej.',
      examContextUk:
          'Якщо екзаменатор мовчить, завжди їдьте прямо, якщо знак C-* не наказує інше.',
      examContextEn:
          'If the examiner gives no direction, continue straight unless signs C-* force a turn.',
      examContextDe:
          'Wenn der Prüfer nichts sagt, fahren Sie geradeaus, sofern Schilder nichts anderes vorschreiben.',
    ),
    OskGlossaryTerm(
      id: 'cmd_20',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę zawrócić na najbliższym skrzyżowaniu.',
      phoneticHint: 'PRO-sheh za-VROO-cheech na nay-BLEESH-shim',
      translationUk: 'Будь ласка, розверніться на найближчому перехресті.',
      translationEn: 'Please make a U-turn at the next intersection.',
      translationDe: 'Bitte wenden Sie an der nächsten Kreuzung.',
      examContextPl:
          'Uwaga na sygnalizator kierunkowy S-3 (strzałka w lewo) — na S-3 NIE WOLNO zawracać!',
      examContextUk:
          'Увага на світлофор S-3 (стрілка ліворуч) — на ньому розворот ЗАБОРОНЕНО!',
      examContextEn:
          'Watch out for directional arrow signal S-3 (left) — U-turns are FORBIDDEN on S-3!',
      examContextDe:
          'Achtung bei Richtungspfeil-Ampel S-3 (links) — Wenden ist auf S-3 VERBOTEN!',
    ),
    OskGlossaryTerm(
      id: 'cmd_21',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę zatrzymać się w bezpiecznym miejscu i wyłączyć silnik.',
      phoneticHint: 'PRO-sheh za-TSHI-mach sheh',
      translationUk: 'Будь ласка, зупиніться в безпечному місці та вимкніть двигун.',
      translationEn: 'Please stop in a safe place and switch off the engine.',
      translationDe: 'Bitte halten Sie an einer sicheren Stelle an und schalten den Motor aus.',
      examContextPl:
          'Zatrzymaj się bez łamania zakazów, wrzuć 1. bieg (lub P), zaciągnij hamulec postojowy.',
      examContextUk:
          'Зупиніться без порушень, поставте 1-шу передачу (або P) і затягніть ручне гальмо.',
      examContextEn:
          'Stop legally, select 1st gear (or P), engage the handbrake, and turn off the engine.',
      examContextDe:
          'Legal anhalten, 1. Gang (oder P) einlegen, Handbremse ziehen, Motor abstellen.',
    ),
    OskGlossaryTerm(
      id: 'cmd_22',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę ustąpić pierwszeństwa pieszym na przejściu.',
      phoneticHint: 'PRO-sheh oo-STOM-peech pyer-SHEN-stva PYE-shim',
      translationUk: 'Будь ласка, поступіться дорогою пішоходам на переході.',
      translationEn: 'Please yield to pedestrians at the crossing.',
      translationDe: 'Bitte gewähren Sie den Fußgängern am Überweg Vorrang.',
      examContextPl:
          'W Polsce pieszy WCHODZĄCY na przejście ma już bezwzględne pierwszeństwo.',
      examContextUk:
          'У Польщі пішохід, який ВХОДИТЬ на перехід, вже має абсолютну перевагу.',
      examContextEn:
          'In Poland, a pedestrian ENTERING a crossing already has absolute priority.',
      examContextDe:
          'In Polen hat ein Fußgänger bereits beim BETRETEN des Überwegs absoluten Vorrang.',
    ),
    OskGlossaryTerm(
      id: 'cmd_23',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę włączyć właściwy kierunkowskaz.',
      phoneticHint: 'PRO-sheh VWON-chich vwash-CHEE-vi kye-roon-KOF-skaz',
      translationUk: 'Будь ласка, увімкніть відповідний покажчик повороту.',
      translationEn: 'Please use the appropriate turn indicator.',
      translationDe: 'Bitte setzen Sie den passenden Blinker.',
      examContextPl:
          'Kierunkowskaz włączamy przed każdą zmianą pasa ruchu, kierunku jazdy oraz przy omijaniu.',
      examContextUk:
          'Поворотник вмикаємо перед кожною зміною смуги, напрямку руху та при об’їзді.',
      examContextEn:
          'Signal before every lane change, turn, pulling away from curb, or passing.',
      examContextDe:
          'Blinken Sie vor jedem Spurwechsel, Abbiegen, Anfahren und Vorbeifahren.',
    ),
    OskGlossaryTerm(
      id: 'cmd_24',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę powtórzyć manewr — ma Pan/Pani jeszcze jedną próbę.',
      phoneticHint: 'PRO-sheh pof-TOO-zhich MA-nevr',
      translationUk: 'Будь ласка, повторіть маневр — у вас є ще одна спроба.',
      translationEn: 'Please repeat the maneuver — you have one more attempt.',
      translationDe: 'Bitte wiederholen Sie das Manöver — Sie haben noch einen Versuch.',
      examContextPl:
          'Nie panikuj! Na placu i przy parkowaniu drobny błąd pozwala na jedną powtórkę zadania.',
      examContextUk:
          'Не панікуйте! На майданчику та при паркуванні дозволяється одна повторна спроба.',
      examContextEn:
          'Stay calm! On the yard or during parking, a minor mistake grants a second attempt.',
      examContextDe:
          'Ruhe bewahren! Auf dem Platz und beim Einparken ist ein zweiter Versuch erlaubt.',
    ),
    OskGlossaryTerm(
      id: 'cmd_25',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Egzamin zakończony wynikiem pozytywnym.',
      phoneticHint: 'eg-ZA-meen za-kon-CHO-ni vi-NEE-kyem po-zi-TIV-nim',
      translationUk: 'Іспит складено успішно (позитивний результат).',
      translationEn: 'Exam completed with a positive result (PASSED).',
      translationDe: 'Prüfung mit positivem Ergebnis abgeschlossen (BESTANDEN).',
      examContextPl:
          'Gratulacje! Oznacza to zdany egzamin państwowy i przekazanie danych do Starostwa.',
      examContextUk:
          'Вітаємо! Ви склали державний іспит, дані будуть передані до Староства.',
      examContextEn:
          'Congratulations! You passed the state practical exam.',
      examContextDe:
          'Herzlichen Glückwunsch! Sie haben die staatliche Fahrprüfung bestanden.',
    ),

    // =========================================================================
    // SEKCJA 3: TRUDNE POJĘCIA Z KODEKSU DROGOWEGO — 25 POJĘĆ
    // =========================================================================
    OskGlossaryTerm(
      id: 'code_01',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Skrzyżowanie równorzędne',
      phoneticHint: 'skshi-zho-VA-nye roov-no-ZHEND-neh',
      translationUk: 'Рівнозначне перехрестя (діє правило правої руки)',
      translationEn: 'Equal-priority intersection (right-hand rule)',
      translationDe: 'Gleichrangige Kreuzung (Rechts-vor-Links)',
      relatedSignCode: 'A-5',
      examContextPl:
          'Ustępujesz pojazdom nadjeżdżającym z prawej strony; wyjątek: tramwaj ma zawsze pierwszeństwo.',
      examContextUk:
          'Поступаєтеся транспорту справа; виняток: трамвай завжди має перевагу.',
      examContextEn:
          'Yield to traffic from the right; exception: trams always have priority here.',
      examContextDe:
          'Rechts vor Links beachten; Ausnahme: Straßenbahnen haben immer Vorrang.',
    ),
    OskGlossaryTerm(
      id: 'code_02',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Droga z pierwszeństwem łamanym',
      phoneticHint: 'DRO-ga z pyer-SHEN-stvem wa-MA-nim',
      translationUk: 'Головна дорога, що змінює напрямок',
      translationEn: 'Broken / bending priority road (T-6a / T-6c)',
      translationDe: 'Abknickende Vorfahrtstraße (T-6a / T-6c)',
      relatedSignCode: 'T-6a',
      examContextPl:
          'Gruba linia na tabliczce T-6a/T-6c pokazuje przebieg głównej drogi. Pamiętaj o kierunkowskazie!',
      examContextUk:
          'Товста лінія на табличці T-6 показує головну дорогу. Не забудьте про поворотник!',
      examContextEn:
          'The thick line on plate T-6 shows the priority route. Always signal when following a bend!',
      examContextDe:
          'Die dicke Linie auf T-6 zeigt die Vorfahrtstraße. Beim Abknicken immer blinken!',
    ),
    OskGlossaryTerm(
      id: 'code_03',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Warunkowy skręt na zielonej strzałce (S-2)',
      phoneticHint: 'va-roon-KO-vi skrent na zhe-LO-ney STSHAW-tseh',
      translationUk: 'Умовний поворот на зелену стрілку',
      translationEn: 'Conditional turn on a green arrow signal (S-2)',
      translationDe: 'Grünpfeil-Signal (S-2) mit Haltgebot',
      relatedSignCode: 'S-2',
      examContextPl:
          'MUSISZ zatrzymać pojazd przed sygnalizatorem (do 0 km/h), ustąpić pieszym i innym pojazdom.',
      examContextUk:
          'ВИ ПОВИННІ повністю зупинити авто перед світлофором (0 км/год) і пропустити всіх.',
      examContextEn:
          'You MUST come to a complete stop (0 km/h) before the line and yield to all traffic/pedestrians.',
      examContextDe:
          'Sie MÜSSEN komplett anhalten (0 km/h) und Fußgängern sowie Querverkehr Vorrang gewähren.',
    ),
    OskGlossaryTerm(
      id: 'code_04',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Wymijanie',
      phoneticHint: 'vi-mee-YA-nye',
      translationUk: 'Зустрічний роз’їзд (рух назустріч один одному)',
      translationEn: 'Passing oncoming traffic',
      translationDe: 'Vorbeifahren im Gegenverkehr (Begegnen)',
      examContextPl:
          'Przejeżdżanie obok pojazdu jadącego w przeciwnym kierunku.',
      examContextUk:
          'Проїзд повз транспорт, що рухається у зустрічному напрямку.',
      examContextEn:
          'Passing a vehicle traveling in the opposite direction.',
      examContextDe:
          'Aneinander-Vorbeifahren zweier entgegenkommender Fahrzeuge.',
    ),
    OskGlossaryTerm(
      id: 'code_05',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Omijanie',
      phoneticHint: 'o-mee-YA-nye',
      translationUk: 'Об’їзд (нерухомої перешкоди або припаркованого авто)',
      translationEn: 'Passing a stationary obstacle / parked vehicle',
      translationDe: 'Vorbeifahren an einem stehenden Hindernis',
      examContextPl:
          'Przejeżdżanie obok nieporuszającego się pojazdu, pieszego lub przeszkody.',
      examContextUk:
          'Проїзд повз нерухомий транспортний засіб, пішохода чи перешкоду.',
      examContextEn:
          'Passing around a stationary vehicle, pedestrian, or obstacle.',
      examContextDe:
          'Vorbeifahren an einem haltenden/parkenden Fahrzeug oder Hindernis.',
    ),
    OskGlossaryTerm(
      id: 'code_06',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Wyprzedzanie',
      phoneticHint: 'vi-pshe-DZA-nye',
      translationUk: 'Обгін (випередження рухомого транспорту)',
      translationEn: 'Overtaking (a moving vehicle)',
      translationDe: 'Überholen (eines fahrenden Fahrzeugs)',
      relatedSignCode: 'B-25',
      examContextPl:
          'Przejeżdżanie obok pojazdu jadącego w tym samym kierunku. Zakazane na przejściu dla pieszych!',
      examContextUk:
          'Випередження транспорту, що рухається в тому ж напрямку. Заборонено на переходах!',
      examContextEn:
          'Passing a vehicle moving in the same direction. Strictly forbidden on pedestrian crossings!',
      examContextDe:
          'Vorbeifahren an einem in derselben Richtung fahrenden Fahrzeug. Auf Zebrastreifen verboten!',
    ),
    OskGlossaryTerm(
      id: 'code_07',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Zatrzymanie pojazdu',
      phoneticHint: 'za-tshi-MA-nye po-YAZ-doo',
      translationUk: 'Зупинка (до 1 хв, не викликана умовами руху)',
      translationEn: 'Stopping (up to 1 minute, voluntary)',
      translationDe: 'Halten (freiwillig, bis zu 1 Minute)',
      relatedSignCode: 'B-36',
      examContextPl:
          'Unieruchomienie pojazdu niewynikające z warunków ruchu, trwające nie dłużej niż 1 minutę.',
      examContextUk:
          'Припинення руху не через затор чи світлофор, тривалістю до 1 хвилини.',
      examContextEn:
          'Voluntary immobilization of a vehicle for up to 1 minute (not due to traffic/signals).',
      examContextDe:
          'Freiwilliges Anhalten für maximal 1 Minute, nicht verkehrsbedingt.',
    ),
    OskGlossaryTerm(
      id: 'code_08',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Postój pojazdu',
      phoneticHint: 'POS-tooy po-YAZ-doo',
      translationUk: 'Стоянка (понад 1 хвилину)',
      translationEn: 'Parking (longer than 1 minute)',
      translationDe: 'Parken (länger als 1 Minute)',
      relatedSignCode: 'B-35',
      examContextPl:
          'Unieruchomienie pojazdu trwające dłużej niż 1 minutę (zakazane pod znakiem B-35).',
      examContextUk:
          'Припинення руху тривалістю понад 1 хвилину (заборонено під знаком B-35).',
      examContextEn:
          'Immobilization lasting over 1 minute (prohibited under sign B-35).',
      examContextDe:
          'Unbewegliches Stehen länger als 1 Minute (unter Zeichen B-35 verboten).',
    ),
    OskGlossaryTerm(
      id: 'code_09',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Włączanie się do ruchu',
      phoneticHint: 'vwon-CHA-nye sheh do ROO-khoo',
      translationUk: 'В’їзд у потік руху (виїзд із двору, паркінгу, узбіччя)',
      translationEn: 'Joining traffic (leaving driveway, yard, parking, curb)',
      translationDe: 'Einfügen in den fließenden Verkehr',
      examContextPl:
          'Wyjeżdżając ze strefy zamieszkania, drogi wewnętrznej lub pobocza — ustępujesz WSZYSTKIM.',
      examContextUk:
          'Виїжджаючи з житлової зони, двору чи узбіччя — поступаєтеся ВСІМ учасникам руху.',
      examContextEn:
          'Leaving a residential zone, driveway, or shoulder — you yield to ALL road users.',
      examContextDe:
          'Beim Verlassen eines Grundstücks oder einer Wohnzone gilt: Allen Vorrang gewähren.',
    ),
    OskGlossaryTerm(
      id: 'code_10',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Szczególna ostrożność',
      phoneticHint: 'shcheh-GOOL-na os-TROZH-noshch',
      translationUk: 'Особлива обережність (перед переходом, перехрестям, колією)',
      translationEn: 'Special / heightened caution',
      translationDe: 'Besondere Vorsicht',
      examContextPl:
          'Zwiększenie uwagi i dostosowanie zachowania tak, by móc natychmiast zareagować (np. przed przejściem).',
      examContextUk:
          'Підвищена увага та готовність миттєво зреагувати (наприклад, перед переходом).',
      examContextEn:
          'Heightened vigilance and readiness to react immediately (e.g. approaching crossings).',
      examContextDe:
          'Erhöhte Aufmerksamkeit und Reaktionsbereitschaft (z. B. vor Überwegen/Kreuzungen).',
    ),
    OskGlossaryTerm(
      id: 'code_11',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Strefa zamieszkania (D-40)',
      phoneticHint: 'STRE-fa za-myesh-KA-nya',
      translationUk: 'Житлова зона (20 км/год, пріоритет пішоходів скрізь)',
      translationEn: 'Residential zone (20 km/h, pedestrians rule the road)',
      translationDe: 'Verkehrsberuhigter Bereich (20 km/h, Fußgänger haben Vorrang)',
      relatedSignCode: 'D-40',
      examContextPl:
          'Limit 20 km/h, brak obowiązku chodnika dla pieszych, parkowanie TYLKO w wyznaczonych miejscach.',
      examContextUk:
          'Ліміт 20 км/год, пішоходи ходять по всій дорозі, паркування ТІЛЬКИ у визначених місцях.',
      examContextEn:
          '20 km/h limit, pedestrians may use full road width, park ONLY in marked bays.',
      examContextDe:
          'Max. 20 km/h, Fußgänger dürfen die ganze Straße nutzen, Parken NUR auf markierten Flächen.',
    ),
    OskGlossaryTerm(
      id: 'code_12',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Obszar zabudowany (D-42)',
      phoneticHint: 'OB-shar za-boo-do-VA-ni',
      translationUk: 'Населений пункт (обмеження швидкості 50 км/год цілодобово)',
      translationEn: 'Built-up area (50 km/h speed limit 24/7)',
      translationDe: 'Geschlossene Ortschaft (50 km/h rund um die Uhr)',
      relatedSignCode: 'D-42',
      examContextPl:
          'W Polsce od 2021 r. limit 50 km/h w obszarze zabudowanym obowiązuje przez całą dobę.',
      examContextUk:
          'У Польщі ліміт 50 км/год у населеному пункті діє цілодобово (і вдень, і вночі).',
      examContextEn:
          'In Poland, the 50 km/h limit in built-up areas applies 24 hours a day.',
      examContextDe:
          'In Polen gilt innerorts rund um die Uhr Tempo 50 km/h.',
    ),
    OskGlossaryTerm(
      id: 'code_13',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Przejazd dla rowerzystów',
      phoneticHint: 'PSHE-yazd dla ro-ve-ZHIS-toof',
      translationUk: 'Велосипедний переїзд',
      translationEn: 'Cycle crossing',
      translationDe: 'Radfahrerfurt / Radwegüberfahrt',
      relatedSignCode: 'D-6a',
      examContextPl:
          'Rowerzysta będący już na przejeździe ma pierwszeństwo; skręcając w drogę poprzeczną ustępujesz mu zawsze.',
      examContextUk:
          'Велосипедист на переїзді має перевагу; при повороті на бічну вулицю завжди пропускайте його.',
      examContextEn:
          'Cyclists on the crossing have priority; when turning into a side road, always yield to them.',
      examContextDe:
          'Radfahrer auf der Furt haben Vorrang; beim Abbiegen müssen Sie stets warten.',
    ),
    OskGlossaryTerm(
      id: 'code_14',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Korytarz życia',
      phoneticHint: 'ko-RI-tash ZHI-cha',
      translationUk: 'Коридор життя (проїзд для швидкої та поліції)',
      translationEn: 'Emergency corridor',
      translationDe: 'Rettungsgasse',
      examContextPl:
          'W korku lewy pas zjeżdża maksymalnie w lewo, a pozostałe pasy w prawo.',
      examContextUk:
          'У заторі ліва смуга приймає вліво, а всі інші смуги — вправо.',
      examContextEn:
          'In a traffic jam, the leftmost lane pulls left and all other lanes pull right.',
      examContextDe:
          'Bei Stau weicht die linke Spur nach links aus, alle anderen Spuren nach rechts.',
    ),
    OskGlossaryTerm(
      id: 'code_15',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Jazda na suwak (zamkowy)',
      phoneticHint: 'YAZ-da na SOO-vak',
      translationUk: 'Правило застібки-блискавки (почергове влиття)',
      translationEn: 'Zipper merge rule',
      translationDe: 'Reißverschlussverfahren',
      examContextPl:
          'Gdy kończy się pas przy zatorze, wpuszczasz po 1 aucie bezpośrednio przed miejscem zwężenia.',
      examContextUk:
          'Коли смуга закінчується в заторі, впускайте по 1 авто безпосередньо перед звуженням.',
      examContextEn:
          'When a lane ends in congestion, merge alternately (1 by 1) right before the bottleneck.',
      examContextDe:
          'Endet ein Fahrstreifen bei Stau, direkt vor dem Engpass abwechselnd einfädeln lassen.',
    ),
    OskGlossaryTerm(
      id: 'code_16',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Prędkość bezpieczna',
      phoneticHint: 'PREND-koshch bez-PYECH-na',
      translationUk: 'Безпечна швидкість (залежить від погоди, оглядовості, дороги)',
      translationEn: 'Safe speed (adapted to road and weather conditions)',
      translationDe: 'Angepasste / sichere Geschwindigkeit',
      examContextPl:
          'To prędkość zapewniająca panowanie nad pojazdem — może być niższa niż limit na znaku.',
      examContextUk:
          'Швидкість, що гарантує контроль над авто — може бути нижчою за ліміт на знаку.',
      examContextEn:
          'Speed ensuring full control — it may be lower than the posted speed limit.',
      examContextDe:
          'Geschwindigkeit für sichere Fahrzeugkontrolle — oft niedriger als das Tempolimit.',
    ),
    OskGlossaryTerm(
      id: 'code_17',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Pojazd uprzywilejowany',
      phoneticHint: 'PO-yazd oo-pshi-vee-le-yo-VA-ni',
      translationUk: 'Спецтранспорт (увімкнені сині проблискові маячки + сирена)',
      translationEn: 'Emergency vehicle (flashing blue lights + siren)',
      translationDe: 'Einsatzfahrzeug mit Sonderrechten (Blaulicht + Martinshorn)',
      examContextPl:
          'Musisz ułatwić mu przejazd, w tym zjechać na bok lub zatrzymać się. Zakaz wyprzedzania w obszarze zabudowanym!',
      examContextUk:
          'Ви зобов’язані звільнити шлях. У населеному пункті обгін такого транспорту заборонений!',
      examContextEn:
          'You must clear the way. Overtaking an active emergency vehicle in built-up areas is forbidden!',
      examContextDe:
          'Freie Bahn schaffen. Überholen innerorts ist bei aktivem Blaulicht/Horn verboten!',
    ),
    OskGlossaryTerm(
      id: 'code_18',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Sygnalizator bezkolizyjny (S-3)',
      phoneticHint: 'sig-na-lee-ZA-tor bez-ko-lee-ZIY-ni',
      translationUk: 'Світлофор із контурною стрілкою (безконфліктний проїзд)',
      translationEn: 'Protected directional traffic signal (S-3)',
      translationDe: 'Richtungspfeil-Ampel ohne Gegenverkehr (S-3)',
      relatedSignCode: 'S-3',
      examContextPl:
          'Zielona strzałka wewnątrz czarnego koła daje pełne bezkolizyjne prawo jazdy w tym kierunku — bez zawracania!',
      examContextUk:
          'Зелена стрілка в колі гарантує відсутність зустрічного руху, але забороняє розворот!',
      examContextEn:
          'Green arrow inside the lens guarantees no conflicting traffic — U-turns are forbidden.',
      examContextDe:
          'Der Grünpfeil im Signal garantiert freie Fahrt ohne Querverkehr — Wenden verboten.',
    ),
    OskGlossaryTerm(
      id: 'code_19',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Linia podwójna ciągła (P-4)',
      phoneticHint: 'LEE-nya pod-VOOY-na CHONG-gwa',
      translationUk: 'Подвійна суцільна лінія (P-4)',
      translationEn: 'Double solid center line (P-4)',
      translationDe: 'Doppelte durchgezogene Linie (P-4)',
      relatedSignCode: 'P-4',
      examContextPl:
          'Bezwzględny zakaz przejeżdżania przez linię i najeżdżania na nią kołami.',
      examContextUk:
          'Сувора заборона перетину та наїзду колесами на подвійну суцільну лінію.',
      examContextEn:
          'Absolute prohibition against crossing or touching the double solid line.',
      examContextDe:
          'Striktes Überfahr- und Berührungsverbot der doppelten durchgezogenen Linie.',
    ),
    OskGlossaryTerm(
      id: 'code_20',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Linia bezwzględnego zatrzymania (P-12)',
      phoneticHint: 'LEE-nya bez-VZGLEND-ne-go',
      translationUk: 'Стоп-лінія перед знаком STOP або світлофором (P-12)',
      translationEn: 'Mandatory stop line (P-12)',
      translationDe: 'Haltlinie (P-12)',
      relatedSignCode: 'P-12',
      examContextPl:
          'Przed linią P-12 w parze ze znakiem B-20 (STOP) należy zatrzymać auto na minimum 1–2 sekundy.',
      examContextUk:
          'Перед лінією P-12 зі знаком STOP авто має зупинитися повністю (0 км/год).',
      examContextEn:
          'Before line P-12 with a STOP sign, bring the vehicle to a complete standstill.',
      examContextDe:
          'Vor der Haltlinie P-12 am STOP-Schild vollständig zum Stillstand kommen.',
    ),
    OskGlossaryTerm(
      id: 'code_21',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Oś jezdni',
      phoneticHint: 'osh YEZD-nee',
      translationUk: 'Осьова лінія / центр проїзної частини',
      translationEn: 'Center line / axis of the carriageway',
      translationDe: 'Fahrbahnmitte / Mittellinie',
      examContextPl:
          'Na drodze dwukierunkowej przy skręcie w lewo zbliżasz się właśnie do osi jezdni.',
      examContextUk:
          'На двосторонній дорозі перед поворотом ліворуч притискайтеся до осьової лінії.',
      examContextEn:
          'On a two-way road, move toward the center axis before turning left.',
      examContextDe:
          'Auf zweispurigen Straßen vor dem Linksabbiegen zur Fahrbahnmitte einordnen.',
    ),
    OskGlossaryTerm(
      id: 'code_22',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Ruch prawostronny',
      phoneticHint: 'rookh pra-vos-TRON-ni',
      translationUk: 'Правосторонній рух (триматися якомога ближче правого краю)',
      translationEn: 'Right-hand traffic (keep as close to the right edge as possible)',
      translationDe: 'Rechtsfahrgebot',
      examContextPl:
          'W Polsce obowiązuje jazda możliwie blisko prawej krawędzi jezdni — lewy pas służy do wyprzedzania.',
      examContextUk:
          'У Польщі потрібно їхати якомога ближче до правого краю — ліва смуга для обгону/повороту.',
      examContextEn:
          'Keep as close to the right edge as possible; left lanes are for overtaking or turning.',
      examContextDe:
          'Möglichst weit rechts fahren; linke Fahrstreifen dienen dem Überholen/Abbiegen.',
    ),
    OskGlossaryTerm(
      id: 'code_23',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Zasada ograniczonego zaufania',
      phoneticHint: 'za-SA-da o-gra-nee-CHO-ne-go za-oo-FA-nya',
      translationUk: 'Принцип обмеженої довіри до інших учасників руху',
      translationEn: 'Principle of limited trust',
      translationDe: 'Eingeschränkter Vertrauensgrundsatz',
      examContextPl:
          'Masz prawo liczyć, że inni przestrzegają przepisów, chyba że ich zachowanie wskazuje inaczej.',
      examContextUk:
          'Очікуйте дотримання правил іншими, але будьте готові до їх помилок.',
      examContextEn:
          'Expect others to obey rules unless their behavior indicates otherwise.',
      examContextDe:
          'Vertrauen auf Regelkonformität endet, sobald Fehlverhalten erkennbar ist.',
    ),
    OskGlossaryTerm(
      id: 'code_24',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Martwe pole widzenia',
      phoneticHint: 'MART-veh PO-leh vee-DZE-nya',
      translationUk: 'Сліпа (мертва) зона дзеркал',
      translationEn: 'Blind spot',
      translationDe: 'Toter Winkel',
      examContextPl:
          'Obszar niewidoczny w lusterkach — przed zmianą pasa i skrętem spójrz krótko przez ramię.',
      examContextUk:
          'Зона, не видна в дзеркалах — перед перестроюванням гляньте через плече.',
      examContextEn:
          'Area invisible in mirrors — perform a quick shoulder check before lane changes.',
      examContextDe:
          'Im Spiegel nicht sichtbarer Bereich — vor Spurwechsel immer Schulterblick machen.',
    ),
    OskGlossaryTerm(
      id: 'code_25',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Odstęp bezpieczny na autostradzie (połowa prędkości)',
      phoneticHint: 'OD-stemp bez-PYECH-ni',
      translationUk: 'Безпечна дистанція на автобані (половина швидкості в метрах)',
      translationEn: 'Safe motorway distance (half of speed in meters)',
      translationDe: 'Sicherheitsabstand auf Autobahn (halber Tacho in Metern)',
      examContextPl:
          'Na autostradzie i drodze ekspresowej minimalny odstęp to połowa prędkości (np. przy 120 km/h = 60 m).',
      examContextUk:
          'На автомагістралі та швидкісній дорозі мінімальна дистанція = 0,5 швидкості в метрах (120 км/год -> 60 м).',
      examContextEn:
          'On motorways and expressways, min distance in meters = half your speed (120 km/h -> 60 m).',
      examContextDe:
          'Auf Autobahnen/Schnellstraßen gilt: Mindestabstand in Metern = halbe Geschwindigkeit (120 km/h -> 60 m).',
    ),

    // =========================================================================
    // SEKCJA 4: NAZWY PŁYNÓW I ELEMENTÓW POD MASKĄ + ŚWIATŁA WORD — 25 POJĘĆ
    // =========================================================================
    OskGlossaryTerm(
      id: 'hood_01',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Zbiornik płynu chłodniczego',
      phoneticHint: 'ZBYOR-neek PWI-noo khwod-nee-CHE-go',
      translationUk: 'Бачок охолоджувальної рідини (антифризу)',
      translationEn: 'Engine coolant reservoir',
      translationDe: 'Kühlmittel-Ausgleichsbehälter',
      examContextPl:
          'Poziom płynu musi znajdować się pomiędzy kreskami MIN i MAX (sprawdzaj na zimnym silniku).',
      examContextUk:
          'Рівень рідини має бути між позначками MIN і MAX (перевіряти на холодному двигуні).',
      examContextEn:
          'Coolant level must be between MIN and MAX marks (check on a cold engine).',
      examContextDe:
          'Stand muss zwischen MIN und MAX liegen (bei kaltem Motor prüfen).',
    ),
    OskGlossaryTerm(
      id: 'hood_02',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Zbiornik płynu hamulcowego',
      phoneticHint: 'ZBYOR-neek PWI-noo kha-mool-tso-VE-go',
      translationUk: 'Бачок гальмівної рідини',
      translationEn: 'Brake fluid reservoir',
      translationDe: 'Bremsflüssigkeitsbehälter',
      examContextPl:
          'Mały zbiorniczek przy podszybiu z żółtym/czarnym korkiem — poziom między MIN i MAX.',
      examContextUk:
          'Невеликий бачок біля лобового скла — рівень має бути між MIN і MAX.',
      examContextEn:
          'Small reservoir near the windshield — level must be between MIN and MAX.',
      examContextDe:
          'Kleiner Behälter nahe der Windschutzscheibe — Stand zwischen MIN und MAX.',
    ),
    OskGlossaryTerm(
      id: 'hood_03',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Zbiornik płynu do spryskiwaczy',
      phoneticHint: 'ZBYOR-neek PWI-noo do spri-skee-VA-chi',
      translationUk: 'Бачок рідини для омивача скла',
      translationEn: 'Windshield washer fluid reservoir',
      translationDe: 'Scheibenwaschwasserbehälter',
      examContextPl:
          'Najczęściej ma niebieski korek z symbolem szyby i fontanny — nie ma miarki MIN/MAX.',
      examContextUk:
          'Зазвичай має синю кришку із символом скла — без мітки MIN/MAX, перевіряємо наявність.',
      examContextEn:
          'Usually has a blue cap with a windshield/spray icon — check that fluid is present.',
      examContextDe:
          'Meist blauer Deckel mit Scheibensymbol — auf ausreichende Füllung prüfen.',
    ),
    OskGlossaryTerm(
      id: 'hood_04',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Bagnet / miarka poziomu oleju silnikowego',
      phoneticHint: 'BAG-net / MYAR-ka po-ZYO-moo o-LE-yoo',
      translationUk: 'Щуп рівня моторної оливи',
      translationEn: 'Engine oil dipstick',
      translationDe: 'Ölmessstab',
      examContextPl:
          'Żółty lub pomarańczowy uchwyt w silniku. Na egzaminie wskaż lub wyjmij i sprawdź na płaskim.',
      examContextUk:
          'Жовта або помаранчева ручка на двигуні. На іспиті потрібно показати або витягнути та перевірити.',
      examContextEn:
          'Yellow or orange loop handle on the engine block — check oil between MIN and MAX.',
      examContextDe:
          'Gelber oder oranger Griff am Motor — Ölstand zwischen MIN und MAX prüfen.',
    ),
    OskGlossaryTerm(
      id: 'hood_05',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Korek wlewu oleju silnikowego',
      phoneticHint: 'KO-rek VLE-voo o-LE-yoo',
      translationUk: 'Кришка заливної горловини моторної оливи',
      translationEn: 'Engine oil filler cap',
      translationDe: 'Öleinfülldeckel',
      examContextPl:
          'Znajduje się na górze pokrywy silnika, posiada symbol oliwiarki.',
      examContextUk:
          'Розташована зверху на кришці двигуна, має символ маслянки.',
      examContextEn:
          'Located on top of the engine cover, marked with an oil can symbol.',
      examContextDe:
          'Oben auf dem Motorblock, gekennzeichnet durch ein Ölkannen-Symbol.',
    ),
    OskGlossaryTerm(
      id: 'hood_06',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Akumulator',
      phoneticHint: 'a-koo-moo-LA-tor',
      translationUk: 'Акумуляторна батарея',
      translationEn: 'Car battery',
      translationDe: 'Autobatterie',
      examContextPl:
          'Prostokątna skrzynka z dwoma biegunami (+ czerwony, - czarny).',
      examContextUk:
          'Прямокутний блок із двома клемами (+ червона, - чорна).',
      examContextEn:
          'Rectangular unit with two terminals (+ red, - black).',
      examContextDe:
          'Rechteckiger Block mit zwei Polen (+ rot, - schwarz).',
    ),
    OskGlossaryTerm(
      id: 'hood_07',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Dźwignia otwierania pokrywy silnika (maski)',
      phoneticHint: 'DZVEEG-nya ot-vye-RA-nya MAS-kee',
      translationUk: 'Важіль відкриття капота',
      translationEn: 'Hood / bonnet release lever',
      translationDe: 'Motorhaubenentriegelung',
      examContextPl:
          'Najpierw pociągasz dźwignię w kabinie po lewej stronie przy nogach kierowcy, potem zwalniasz zapadkę pod maską.',
      examContextUk:
          'Спочатку потягніть важіль у салоні зліва біля ніг водія, потім фіксатор під капотом.',
      examContextEn:
          'Pull the cabin lever near the driver’s left foot, then release the safety latch under the hood.',
      examContextDe:
          'Erst Hebel im Fußraum links ziehen, dann Sicherungshaken unter der Haube lösen.',
    ),
    OskGlossaryTerm(
      id: 'hood_08',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Podpórka (drążek) pokrywy silnika',
      phoneticHint: 'pod-POOR-ka pok-RI-vi',
      translationUk: 'Упор (стійка) капота',
      translationEn: 'Hood prop rod / support strut',
      translationDe: 'Motorhaubenstütze',
      examContextPl:
          'Po podniesieniu maski solidnie oprzyj ją na podpórce (jeśli nie ma siłowników gazowych).',
      examContextUk:
          'Піднявши капот, надійно зафіксуйте його упором (якщо немає газових амортизаторів).',
      examContextEn:
          'Secure the raised hood firmly with the prop rod before checking fluids.',
      examContextDe:
          'Geöffnete Haube sicher mit der Stütze arretieren.',
    ),
    OskGlossaryTerm(
      id: 'hood_09',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Światła pozycyjne',
      phoneticHint: 'SHFYA-twa po-zi-TSIY-neh',
      translationUk: 'Габаритні вогні',
      translationEn: 'Position / side lights (parking lights)',
      translationDe: 'Standlicht / Begrenzungsleuchten',
      examContextPl:
          'Świecą z przodu na biało i z tyłu na czerwono + podświetlenie tablicy rejestracyjnej.',
      examContextUk:
          'Світять спереду білим, ззаду червоним + підсвітка номерного знака.',
      examContextEn:
          'White at the front, red at the rear, plus rear license plate illumination.',
      examContextDe:
          'Vorne weiß, hinten rot plus Kennzeichenbeleuchtung.',
    ),
    OskGlossaryTerm(
      id: 'hood_10',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Światła mijania',
      phoneticHint: 'SHFYA-twa mee-YA-nya',
      translationUk: 'Ближнє світло фар',
      translationEn: 'Dipped-beam (low-beam) headlights',
      translationDe: 'Abblendlicht',
      examContextPl:
          'Obowiązkowe w Polsce przez całą dobę (lub światła do jazdy dziennej od świtu do zmierzchu w dobrych warunkach).',
      examContextUk:
          'Обов’язкові в Польщі цілодобово (вдень можна денні ходові вогні за доброї видимості).',
      examContextEn:
          'Mandatory 24/7 in Poland (daytime running lights allowed in good daylight visibility).',
      examContextDe:
          'In Polen rund um die Uhr Pflicht (tagsüber bei guter Sicht Tagfahrlicht erlaubt).',
    ),
    OskGlossaryTerm(
      id: 'hood_11',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Światła drogowe (długie)',
      phoneticHint: 'SHFYA-twa dro-GO-veh',
      translationUk: 'Дальнє світло фар',
      translationEn: 'High-beam (main-beam) headlights',
      translationDe: 'Fernlicht',
      examContextPl:
          'Niebieska kontrolka na desce rozdzielczej. Po sprawdzeniu na placu wyłącz je przed ruszeniem!',
      examContextUk:
          'Синій індикатор на панелі. Після перевірки на майданчику не забудьте вимкнути!',
      examContextEn:
          'Blue indicator on the dashboard. Remember to switch back to dipped beams after checking!',
      examContextDe:
          'Blaue Kontrollleuchte im Tacho. Nach der Prüfung wieder ausschalten!',
    ),
    OskGlossaryTerm(
      id: 'hood_12',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Światła kierunkowskazów (lewy / prawy)',
      phoneticHint: 'SHFYA-twa kye-roon-kof-SKA-zoof',
      translationUk: 'Покажчики поворотів (лівий / правий)',
      translationEn: 'Turn indicators (left / right)',
      translationDe: 'Blinker / Fahrtrichtungsanzeiger (links / rechts)',
      examContextPl:
          'Na placu sprawdzasz działanie przednich, bocznych i tylnych pomarańczowych lamp.',
      examContextUk:
          'На майданчику перевіряється робота передніх, бічних і задніх помаранчевих ліхтарів.',
      examContextEn:
          'Check that front, side, and rear amber indicators flash properly.',
      examContextDe:
          'Prüfen Sie, ob vordere, seitliche und hintere gelbe Blinker funktionieren.',
    ),
    OskGlossaryTerm(
      id: 'hood_13',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Światła hamowania (STOP)',
      phoneticHint: 'SHFYA-twa kha-mo-VA-nya',
      translationUk: 'Стоп-сигнали (сигнал гальмування)',
      translationEn: 'Brake lights (STOP)',
      translationDe: 'Bremsleuchten',
      examContextPl:
          'Wciśnij pedał hamulca i poproś egzaminatora o potwierdzenie lub spójrz w lustro na placu.',
      examContextUk:
          'Натисніть педаль гальма і подивіться в дзеркало на майданчику або попросіть екзаменатора.',
      examContextEn:
          'Press the brake pedal and verify via the yard mirror or ask the examiner to confirm.',
      examContextDe:
          'Bremspedal treten und im Platzspiegel prüfen bzw. Prüfer um Bestätigung bitten.',
    ),
    OskGlossaryTerm(
      id: 'hood_14',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Światło cofania',
      phoneticHint: 'SHFYA-two tso-FA-nya',
      translationUk: 'Ліхтар заднього ходу',
      translationEn: 'Reversing light',
      translationDe: 'Rückfahrscheinwerfer',
      examContextPl:
          'Włącz zapłon (bez uruchamiania silnika) i wrzuć bieg wsteczny — świeci białe światło z tyłu.',
      examContextUk:
          'Увімкніть запалювання (не заводячи мотор) і задню передачу — світиться білий ліхтар ззаду.',
      examContextEn:
          'Switch on ignition (engine off) and engage reverse gear — white rear lamp lights up.',
      examContextDe:
          'Zündung einschalten (Motor aus) und Rückwärtsgang einlegen — weißes Licht hinten.',
    ),
    OskGlossaryTerm(
      id: 'hood_15',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Światło przeciwmgłowe tylne',
      phoneticHint: 'SHFYA-two psheh-cheev-mgwo-VEH TIL-neh',
      translationUk: 'Задній протитуманний ліхтар',
      translationEn: 'Rear fog light',
      translationDe: 'Nebelschlussleuchte',
      examContextPl:
          'Świeci intensywnie na czerwono z tyłu; wymaga włączonych świateł mijania lub drogowych.',
      examContextUk:
          'Світить яскраво-червоним ззаду; вмикається лише разом із ближнім або дальнім світлом.',
      examContextEn:
          'Bright red rear light; requires dipped or high-beam headlights to be on.',
      examContextDe:
          'Starkes rotes Rücklicht; funktioniert nur bei eingeschaltetem Abblend- oder Fernlicht.',
    ),
    OskGlossaryTerm(
      id: 'hood_16',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Światła awaryjne',
      phoneticHint: 'SHFYA-twa a-va-RIY-neh',
      translationUk: 'Аварійна сигналізація',
      translationEn: 'Hazard warning lights',
      translationDe: 'Warnblinkanlage',
      examContextPl:
          'Działają nawet bez kluczyka w stacyjce — migają wszystkie kierunkowskazy jednocześnie.',
      examContextUk:
          'Працює навіть без ключа в замку запалювання — блимають усі поворотники одночасно.',
      examContextEn:
          'Works even without ignition — all turn indicators flash simultaneously.',
      examContextDe:
          'Funktioniert auch ohne Zündung — alle Blinker leuchten gleichzeitig.',
    ),
    OskGlossaryTerm(
      id: 'hood_17',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Oświetlenie tablicy rejestracyjnej',
      phoneticHint: 'osh-vyet-LE-nye ta-BLEE-tsi',
      translationUk: 'Підсвічування заднього номерного знака',
      translationEn: 'Rear license plate light',
      translationDe: 'Kennzeichenbeleuchtung',
      examContextPl:
          'Uruchamia się automatycznie razem ze światłami pozycyjnymi lub mijania.',
      examContextUk:
          'Вмикається автоматично разом із габаритними вогнями або ближнім світлом.',
      examContextEn:
          'Activates automatically together with position or dipped-beam lights.',
      examContextDe:
          'Schaltet sich automatisch mit dem Stand- oder Abblendlicht ein.',
    ),
    OskGlossaryTerm(
      id: 'hood_18',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Sygnał dźwiękowy (klakson)',
      phoneticHint: 'SIG-now dzvyen-KO-vi / KLAK-son',
      translationUk: 'Звуковий сигнал (клаксон)',
      translationEn: 'Horn',
      translationDe: 'Hupe / Signalhorn',
      examContextPl:
          'W większości aut egzaminacyjnych działa przy włączonym zapłonie — naciśnij krótko środek kierownicy.',
      examContextUk:
          'У більшості авто працює при увімкненому запалюванні — коротко натисніть на центр керма.',
      examContextEn:
          'Usually requires ignition on — briefly press the center pad of the steering wheel.',
      examContextDe:
          'Funktioniert meist bei eingeschalteter Zündung — kurz auf das Lenkrad drücken.',
    ),
    OskGlossaryTerm(
      id: 'hood_19',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Pedał sprzęgła / hamulca / przyspieszenia (gazu)',
      phoneticHint: 'PE-daw SPSHENG-wa / kha-MOOL-tsa',
      translationUk: 'Педаль зчеплення / гальма / газу',
      translationEn: 'Clutch / brake / accelerator pedal',
      translationDe: 'Kupplungs- / Brems- / Gaspedal',
      examContextPl:
          'Od lewej do prawej w autach manualnych: Sprzęgło (lewa noga) | Hamulec | Gaz (prawa noga).',
      examContextUk:
          'Зліва направо в механіці: Зчеплення (ліва нога) | Гальмо | Газ (права нога).',
      examContextEn:
          'Left to right in manual cars: Clutch (left foot) | Brake | Gas (right foot).',
      examContextDe:
          'Von links nach rechts beim Schaltgetriebe: Kupplung (links) | Bremse | Gas (rechts).',
    ),
    OskGlossaryTerm(
      id: 'hood_20',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Hamulec postojowy (ręczny)',
      phoneticHint: 'kha-MOO-lets pos-to-YO-vi',
      translationUk: 'Стоянкове (ручне) гальмо',
      translationEn: 'Parking brake / handbrake',
      translationDe: 'Feststellbremse / Handbremse',
      examContextPl:
          'Pamiętaj o całkowitym zwolnieniu przed ruszeniem na placu i po zakończeniu jazdy.',
      examContextUk:
          'Обов’язково зніміть з ручного гальма перед початком руху і затягніть після зупинки.',
      examContextEn:
          'Always fully release before driving off and engage when finishing the exam.',
      examContextDe:
          'Vor dem Anfahren vollständig lösen und am Ende der Fahrt anziehen.',
    ),
    OskGlossaryTerm(
      id: 'hood_21',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Zagłówek fotela kierowcy',
      phoneticHint: 'za-GWOO-vek fo-TE-la',
      translationUk: 'Підголівник сидіння водія',
      translationEn: 'Driver seat headrest',
      translationDe: 'Kopfstütze des Fahrersitzes',
      examContextPl:
          'Górna krawędź zagłówka powinna znajdować się na wysokości czubka głowy kierowcy.',
      examContextUk:
          'Верхній край підголівника має бути на рівні верхівки голови водія.',
      examContextEn:
          'Top edge of the headrest should align with the top of your head.',
      examContextDe:
          'Oberkante der Kopfstütze sollte auf Höhe des Oberkopfes liegen.',
    ),
    OskGlossaryTerm(
      id: 'hood_22',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Lusterko wsteczne i lusterka boczne',
      phoneticHint: 'loo-STER-ko fSTECH-neh',
      translationUk: 'Салонне дзеркало заднього виду та бокові дзеркала',
      translationEn: 'Rear-view mirror and side mirrors',
      translationDe: 'Innen- und Außenspiegel',
      examContextPl:
          'W bocznych lusterkach powinieneś widzieć tylko wąski pasek boku swojego auta i szeroko drogę.',
      examContextUk:
          'У бокових дзеркалах має бути видно лише вузьку смугу вашого авто і максимум дороги.',
      examContextEn:
          'Side mirrors should show just a narrow sliver of your car body and a wide view of the road.',
      examContextDe:
          'In den Außenspiegeln sollte nur ein schmaler Streifen des eigenen Fahrzeugs sichtbar sein.',
    ),
    OskGlossaryTerm(
      id: 'hood_23',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Wycieraczki i spryskiwacze szyby przedniej',
      phoneticHint: 'vi-chye-RACH-kee',
      translationUk: 'Склоочисники (двірники) та омивач лобового скла',
      translationEn: 'Windshield wipers and washers',
      translationDe: 'Scheibenwischer und Waschanlage',
      examContextPl:
          'Prawa dźwignia przy kierownicy — pociągnięcie do siebie uruchamia spryskiwacz.',
      examContextUk:
          'Правий важіль біля керма — потягнувши на себе, вмикаєте омивач скла.',
      examContextEn:
          'Right stalk behind the steering wheel — pull toward you to spray washer fluid.',
      examContextDe:
          'Rechter Lenkstockhebel — zu sich ziehen aktiviert die Scheibenwaschanlage.',
    ),
    OskGlossaryTerm(
      id: 'hood_24',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Ogrzewanie tylnej szyby',
      phoneticHint: 'og-zhe-VA-nye TIL-ney SHI-bi',
      translationUk: 'Обігрів заднього скла',
      translationEn: 'Rear window defroster / heater',
      translationDe: 'Heckscheibenheizung',
      examContextPl:
          'Przycisk z ikoną prostokąta i trzema falującymi strzałkami skierowanymi w górę.',
      examContextUk:
          'Кнопка із зображенням прямокутника та трьох хвилястих стрілок вгору.',
      examContextEn:
          'Button with a rectangle icon and three wavy arrows pointing upward.',
      examContextDe:
          'Schalter mit Rechteck-Symbol und drei nach oben zeigenden Wellenpfeilen.',
    ),
    OskGlossaryTerm(
      id: 'hood_25',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Nawiew na przednią szybę (odparowanie)',
      phoneticHint: 'NA-vyev na PSHED-nyon SHI-beh',
      translationUk: 'Обдув лобового скла',
      translationEn: 'Front windshield defroster / blower',
      translationDe: 'Frontscheibenbelüftung / Defroster',
      examContextPl:
          'Ikona zaokrąglonej szyby z trzema falami — kluczowe podczas jazdy w deszczu na egzaminie.',
      examContextUk:
          'Іконка заокругленого скла з трьома хвилями — важливо під час дощу на іспиті.',
      examContextEn:
          'Curved windshield icon with three wavy arrows — vital during rain on the exam.',
      examContextDe:
          'Symbol einer gewölbten Scheibe mit drei Wellenpfeilen — wichtig bei Regen.',
    ),
    // =========================================================================
    // ROZSZERZENIE DLA 22 MODUŁÓW OSK (44 NOWE POJĘCIA: ŁĄCZNIE 144 HASŁA)
    // =========================================================================
    OskGlossaryTerm(
      id: 'plate_26',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Strefa czystego transportu (D-54 / D-55)',
      phoneticHint: 'STRE-fa chis-TE-go trans-POR-tu',
      translationUk: 'Зона чистого транспорту (SCT)',
      translationEn: 'Clean Transport Zone (Low Emission Zone)',
      translationDe: 'Umweltzone / saubere Transportzone',
      relatedSignCode: 'D-54',
      examContextPl:
          'Znak D-54 wyznacza strefę miejską dostępną dla pojazdów spełniających normy emisji lub EV.',
      examContextUk:
          'Знак D-54 позначає міську зону, дозволену для еко-авто або електромобілів (EV).',
      examContextEn:
          'Sign D-54 marks an urban zone restricted to compliant low-emission or EV vehicles.',
      examContextDe:
          'Zeichen D-54 markiert eine städtische Umweltzone für schadstoffarme Fahrzeuge und EV.',
    ),
    OskGlossaryTerm(
      id: 'plate_27',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Stacja ładowania EV (D-23a)',
      phoneticHint: 'STA-tsya wa-do-VA-nya E-fau',
      translationUk: 'Станція зарядки електромобілів (EV)',
      translationEn: 'EV charging station (D-23a)',
      translationDe: 'E-Ladestation (EV, D-23a)',
      relatedSignCode: 'D-23a',
      examContextPl:
          'Na miejscu oznaczonym D-23a i kopertą EV parkować mogą wyłącznie pojazdy elektryczne na czas ładowania.',
      examContextUk:
          'На місці зі знаком D-23a паркуватися можуть лише електромобілі під час заряджання.',
      examContextEn:
          'Only electric vehicles actively charging may park at bays marked with D-23a.',
      examContextDe:
          'An Plätzen mit Zeichen D-23a dürfen nur Elektrofahrzeuge während des Ladevorgangs parken.',
    ),
    OskGlossaryTerm(
      id: 'plate_28',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Przebieg drogi z pierwszeństwem (T-6a)',
      phoneticHint: 'PSHE-byek DRO-gee z pyer-VSHEN-stvem',
      translationUk: 'Напрямок головної дороги (ламана лінія)',
      translationEn: 'Course of priority road (broken priority T-6a)',
      translationDe: 'Verlauf der Vorfahrtstraße (abknickende Vorfahrt)',
      relatedSignCode: 'T-6a',
      examContextPl:
          'Gruba linia oznacza drogę z pierwszeństwem — przy zmianie jej kierunku włączasz kierunkowskaz.',
      examContextUk:
          'Товста лінія показує головну дорогу — при зміні її напрямку обов’язковий поворотник.',
      examContextEn:
          'The thick line shows the priority road — you must still use your indicator when following a bend.',
      examContextDe:
          'Die dicke Linie zeigt die Vorfahrtstraße — beim Folgen des Knicks immer blinken.',
    ),
    OskGlossaryTerm(
      id: 'plate_29',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Tabliczka z nazwą miejscowości (E-17a vs D-42)',
      phoneticHint: 'tab-LICH-ka z NAZ-von myeys-tso-VOSH-chee',
      translationUk: 'Зелена табличка з назвою населеного пункту (не D-42!)',
      translationEn: 'Green locality name sign (E-17a — not built-up area)',
      translationDe: 'Grüne Ortstafel (E-17a — keine geschlossene Ortschaft)',
      relatedSignCode: 'E-17a',
      examContextPl:
          'Zielona tablica E-17a NIE wprowadza limitu 50 km/h — obowiązuje dopiero od znaku D-42.',
      examContextUk:
          'Зелена табличка E-17a НЕ вводить ліміт 50 км/год — він діє лише від знака D-42.',
      examContextEn:
          'Green sign E-17a does NOT trigger the 50 km/h urban limit — only white D-42 does.',
      examContextDe:
          'Die grüne Tafel E-17a löst kein Tempo 50 aus — dies gilt erst ab Zeichen D-42.',
    ),
    OskGlossaryTerm(
      id: 'plate_30',
      section: OskGlossarySection.signPlates,
      polishTerm: 'Stanowisko dla osoby niepełnosprawnej (T-29)',
      phoneticHint: 'sta-no-VEE-sko dla o-SO-bi nye-pew-no-SPRAV-ney',
      translationUk: 'Місце для особи з інвалідністю (синя «коперта»)',
      translationEn: 'Disabled parking bay plate (T-29)',
      translationDe: 'Behindertenparkplatz-Zusatzzeichen (T-29)',
      relatedSignCode: 'T-29',
      examContextPl:
          'Parkowanie bez karty parkingowej na miejscu T-29 grozi wysokim mandatem, 6 pkt i odholowaniem.',
      examContextUk:
          'Паркування без картки на місці T-29 загрожує високим штрафом, 6 балами та евакуацією.',
      examContextEn:
          'Parking without a valid disability badge in a T-29 bay brings a heavy fine, 6 points and towing.',
      examContextDe:
          'Parken ohne Behindertenausweis auf T-29 führt zu hohem Bußgeld, 6 Punkten und Abschleppen.',
    ),
    OskGlossaryTerm(
      id: 'cmd_26',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę zastosować jazdę na suwak przy zwężeniu',
      phoneticHint: 'PRO-sheh za-sto-SO-vach YAZ-deh na SU-vak',
      translationUk: 'Будь ласка, застосуйте рух за принципом «блискавки» на звуженні',
      translationEn: 'Please apply the zipper merge at the lane narrowing',
      translationDe: 'Bitte wenden Sie bei der Verengung das Reißverschlussverfahren an',
      examContextPl:
          'Dojedź do końca zanikającego pasa i wjedź naprzemiennie przed jedno auto na pasie kontynuowanym.',
      examContextUk:
          'Доїдьте до кінця смуги, що закінчується, і в’їдьте по черзі через одне авто.',
      examContextEn:
          'Drive to the end of the closing lane and merge alternately one vehicle at a time.',
      examContextDe:
          'Fahren Sie bis zum Ende der endenden Spur vor und fädeln Sie sich abwechselnd ein.',
    ),
    OskGlossaryTerm(
      id: 'cmd_27',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę utworzyć korytarz życia i przepuścić karetkę',
      phoneticHint: 'PRO-sheh u-TVO-zhich ko-RI-tazh ZHI-cha',
      translationUk: 'Будь ласка, утворіть «коридор життя» та пропустіть швидку допомогу',
      translationEn: 'Please form an emergency corridor and let the ambulance pass',
      translationDe: 'Bitte bilden Sie eine Rettungsgasse für den Rettungswagen',
      examContextPl:
          'Na lewym pasie zjedź maksymalnie w lewo, a na pozostałych pasach maksymalnie w prawo.',
      examContextUk:
          'На лівій смузі з’їдьте максимально вліво, а на інших смугах — максимально вправо.',
      examContextEn:
          'Leftmost lane pulls hard left; all other lanes pull hard right to clear the centre.',
      examContextDe:
          'Linke Spur ganz nach links, alle anderen Spuren ganz nach rechts ausweichen.',
    ),
    OskGlossaryTerm(
      id: 'cmd_28',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę włączyć tylne światło przeciwmgłowe',
      phoneticHint: 'PRO-sheh VWON-chich TIL-neh SHVYA-two',
      translationUk: 'Будь ласка, увімкніть задній протитуманний ліхтар',
      translationEn: 'Please switch on the rear fog light',
      translationDe: 'Bitte schalten Sie die Nebelschlussleuchte ein',
      examContextPl:
          'Dozwolone wyłącznie przy przejrzystości powietrza poniżej 50 metrów.',
      examContextUk:
          'Дозволено використовувати лише при видимості менше 50 метрів.',
      examContextEn:
          'Allowed only when visibility drops below 50 metres in fog or heavy rain.',
      examContextDe:
          'Darf nur bei einer Sichtweite unter 50 Metern eingeschaltet werden.',
    ),
    OskGlossaryTerm(
      id: 'cmd_29',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę zawrócić z wykorzystaniem infrastruktury (bramy)',
      phoneticHint: 'PRO-sheh za-VROO-cheech z vi-ko-zhis-TA-nyem BRA-mi',
      translationUk: 'Будь ласка, розверніться з використанням заїзду (брами)',
      translationEn: 'Please turn around using a driveway or entrance',
      translationDe: 'Bitte wenden Sie unter Nutzung einer Einfahrt',
      examContextPl:
          'Włącz kierunkowskaz, upewnij się w lusterkach i nie blokuj pieszych na chodniku.',
      examContextUk:
          'Увімкніть поворотник, перевірте дзеркала та не перекривайте шлях пішоходам.',
      examContextEn:
          'Signal early, check mirrors and blind spots, and do not obstruct pedestrians.',
      examContextDe:
          'Rechtzeitig blinken, Spiegel prüfen und Fußgänger nicht behindern.',
    ),
    OskGlossaryTerm(
      id: 'cmd_30',
      section: OskGlossarySection.examinerCommands,
      polishTerm: 'Proszę wskazać miejsce wlewu płynu AdBlue',
      phoneticHint: 'PRO-sheh VSKA-zach VLEV AD-bloo',
      translationUk: 'Будь ласка, покажіть горловину для заливки рідини AdBlue',
      translationEn: 'Please point out the AdBlue filler cap',
      translationDe: 'Bitte zeigen Sie den Einfüllstutzen für AdBlue',
      examContextPl:
          'Niebieski korek obok wlewu paliwa lub w bagażniku (w nowoczesnych autach z silnikiem Diesla).',
      examContextUk:
          'Синя кришка поруч із горловиною паливного баку або в багажнику дизельного авто.',
      examContextEn:
          'Blue cap next to the fuel filler or in the boot on modern diesel vehicles.',
      examContextDe:
          'Blauer Deckel neben dem Tankstutzen oder im Kofferraum moderner Dieselfahrzeuge.',
    ),
    OskGlossaryTerm(
      id: 'code_26',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Jazda na suwak (art. 22 ust. 4a PoRD)',
      phoneticHint: 'YAZ-da na SU-vak',
      translationUk: 'Рух за принципом «блискавки» (сувак)',
      translationEn: 'Zipper merge rule (mandatory in congestion)',
      translationDe: 'Reißverschlussverfahren (Pflicht bei Stau)',
      examContextPl:
          'Obowiązkowa w warunkach znacznego zmniejszenia prędkości przy zaniku pasa ruchu.',
      examContextUk:
          'Обов’язковий у заторі перед закінченням смуги руху — впускаємо по одному авто.',
      examContextEn:
          'Mandatory in heavy slow traffic where a lane ends — alternate one vehicle per lane.',
      examContextDe:
          'Bei stockendem Verkehr und Wegfall einer Spur zwingend abwechselnd einfädeln.',
    ),
    OskGlossaryTerm(
      id: 'code_27',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Korytarz życia (art. 9 ust. 2 PoRD)',
      phoneticHint: 'ko-RI-tazh ZHI-cha',
      translationUk: 'Коридор життя (рятувальний коридор)',
      translationEn: 'Emergency life corridor (rescue lane)',
      translationDe: 'Rettungsgasse (bei Stau auf Autobahnen)',
      examContextPl:
          'Tworzymy w korku zawczasu, zanim nadjedzie karetka: lewy pas w lewo, reszta w prawo.',
      examContextUk:
          'Формується у заторі завчасно: ліва смуга — ліворуч, усі інші смуги — праворуч.',
      examContextEn:
          'Must be formed proactively in traffic jams: left lane moves left, all others move right.',
      examContextDe:
          'Bereits bei Staubildung anlegen: linke Spur nach links, alle anderen nach rechts.',
    ),
    OskGlossaryTerm(
      id: 'code_28',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Recydywa drogowa (podwójny mandat)',
      phoneticHint: 're-tsi-DI-va dro-GO-va',
      translationUk: 'Дорожній рецидив (подвійний штраф протягом 2 років)',
      translationEn: 'Traffic recidivism (double fine within 2 years)',
      translationDe: 'Verkehrs-Wiederholungstat (doppeltes Bußgeld)',
      examContextPl:
          'Ponowne popełnienie najcięższych wykroczeń (np. >30 km/h, wyprzedzanie na przejściu) w 2 lata = 2× mandat.',
      examContextUk:
          'Повторне грубе порушення протягом 2 років означає подвоєння суми штрафу.',
      examContextEn:
          'Repeating major offences (e.g. >30 km/h speeding, overtaking on crosswalk) within 2 years doubles the fine.',
      examContextDe:
          'Wiederholung schwerer Verstöße innerhalb von 2 Jahren verdoppelt das Bußgeld.',
    ),
    OskGlossaryTerm(
      id: 'code_29',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Tachograf cyfrowy (WE 561/2006)',
      phoneticHint: 'ta-HO-graf tsi-FRO-vi',
      translationUk: 'Цифровий тахограф (режим праці та відпочинку)',
      translationEn: 'Digital tachograph (EU Reg. 561/2006)',
      translationDe: 'Digitaler Tachograph / Fahrtenschreiber',
      examContextPl:
          'Rejestruje czas jazdy (maks. 4,5 h bez przerwy 45 min, 9 h dziennie) w pojazdach kat. C/D.',
      examContextUk:
          'Фіксує час водіння (макс. 4,5 год без перерви 45 хв, 9 год на добу) для кат. C/D.',
      examContextEn:
          'Records driving/rest times (max 4.5h before 45m break, 9h daily) for cat. C/D.',
      examContextDe:
          'Zeichnet Lenk- und Ruhezeiten auf (max. 4,5 h vor 45 Min. Pause, 9 h täglich).',
    ),
    OskGlossaryTerm(
      id: 'code_30',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Okres próbny (2 lata / limit 20 pkt)',
      phoneticHint: 'O-kres PROOB-ni',
      translationUk: 'Випробувальний термін для нового водія (ліміт 20 балів)',
      translationEn: 'Probationary period (2 years / 20 penalty points max)',
      translationDe: 'Probezeit (2 Jahre / max. 20 Strafpunkte)',
      examContextPl:
          'W pierwszym roku od wydania prawa jazdy limit wynosi 20 punktów karnych (nie 24).',
      examContextUk:
          'У перший рік після отримання прав ліміт штрафних балів становить 20 (не 24).',
      examContextEn:
          'During the first year after passing, the penalty point limit is 20 (not 24).',
      examContextDe:
          'Im ersten Jahr nach Erwerb der Fahrerlaubnis liegt das Punktelimit bei 20 (statt 24).',
    ),
    OskGlossaryTerm(
      id: 'code_31',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Droga twarda vs gruntowa (granica 20 m)',
      phoneticHint: 'DRO-ga TVAR-da vs grun-TO-va',
      translationUk: 'Дорога з твердим покриттям проти ґрунтової (20 м)',
      translationEn: 'Hard-surfaced vs dirt road (20 m rule)',
      translationDe: 'Befestigte Straße vs. Feldweg (20-Meter-Regel)',
      examContextPl:
          'Droga o nawierzchni bitumicznej/betonowej/brukowej dłuższa niż 20 m jest drogą twardą.',
      examContextUk:
          'Дорога з асфальту, бетону чи бруківки довша за 20 м вважається дорогою з твердим покриттям.',
      examContextEn:
          'A paved surface longer than 20 metres counts as a hard-surfaced road; exiting a dirt road is entering traffic.',
      examContextDe:
          'Asphalt/Pflaster über 20 m gilt als befestigte Straße; Ausfahrt vom Feldweg ist Einfahren.',
    ),
    OskGlossaryTerm(
      id: 'code_32',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Strefa ruchu (D-52 / D-53)',
      phoneticHint: 'STRE-fa RU-hu',
      translationUk: 'Зона руху (на внутрішній території діють ПДР)',
      translationEn: 'Traffic zone (D-52 — full Highway Code applies)',
      translationDe: 'Verkehrszone (D-52 — volle StVO gilt)',
      relatedSignCode: 'D-52',
      examContextPl:
          'Na parkingach centrów handlowych ze znakiem D-52 obowiązują wszystkie zasady PoRD i znaki.',
      examContextUk:
          'На паркінгах ТЦ зі знаком D-52 діють усі правила ПДР та штрафи поліції.',
      examContextEn:
          'Inside shopping-centre car parks marked D-52, all Road Traffic Act rules and fines apply.',
      examContextDe:
          'Auf Parkplätzen mit Zeichen D-52 gelten alle Regeln der StVO einschließlich Bußgelder.',
    ),
    OskGlossaryTerm(
      id: 'code_33',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Sygnalizator kierunkowy (S-3)',
      phoneticHint: 'sig-na-li-ZA-tor kye-run-KO-vi',
      translationUk: 'Світлофор із контурними стрілками (безконфліктний S-3)',
      translationEn: 'Directional traffic light S-3 (conflict-free)',
      translationDe: 'Richtungspfeilampel S-3 (konfliktfrei)',
      relatedSignCode: 'S-3',
      examContextPl:
          'Zielone światło na S-3 gwarantuje brak kolizji z pieszymi i autami; zakaz zawracania przy strzałce w lewo.',
      examContextUk:
          'Зелена стрілка на S-3 гарантує відсутність конфлікту з пішоходами, але розворот зі стрілкою вліво заборонений.',
      examContextEn:
          'Green S-3 guarantees no crossing traffic or pedestrians; U-turn is forbidden with a left-only arrow.',
      examContextDe:
          'Grüner Pfeil S-3 garantiert konfliktfreies Abbiegen; Wenden bei reinem Linkspfeil verboten.',
    ),
    OskGlossaryTerm(
      id: 'code_34',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Skrzyżowanie o ruchu okrężnym (C-12)',
      phoneticHint: 'skshi-zho-VA-nye o RU-hu ok-RENZH-nim',
      translationUk: 'Перехрестя з круговим рухом (кільце)',
      translationEn: 'Roundabout intersection (C-12)',
      translationDe: 'Kreisverkehr (Zeichen C-12)',
      relatedSignCode: 'C-12',
      examContextPl:
          'Przy wjeździe na rondo bez znaku A-7 pierwszeństwo ma wjeżdżający z prawej (zasada równorzędna)!',
      examContextUk:
          'Без знака A-7 перед кільцем діє правило правої руки — перевагу має той, хто в’їжджає!',
      examContextEn:
          'Without an A-7 yield sign at the entry, vehicles entering from the right have priority!',
      examContextDe:
          'Ohne Zeichen A-7 an der Einfahrt gilt im Kreisverkehr Rechts-vor-Links!',
    ),
    OskGlossaryTerm(
      id: 'code_35',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Martwe pole widzenia (Blind Spot)',
      phoneticHint: 'MART-veh PO-leh',
      translationUk: 'Сліпа зона (мертва зона дзеркал)',
      translationEn: 'Blind spot (mirror coverage gap)',
      translationDe: 'Toter Winkel (Spiegellücke)',
      examContextPl:
          'Przed zmianą pasa ruchu zawsze wykonaj szybkie spojrzenie przez ramię (kontrola martwego pola).',
      examContextUk:
          'Перед зміною смуги завжди киньте швидкий погляд через плече (контроль сліпої зони).',
      examContextEn:
          'Always perform a quick shoulder check before changing lanes to cover the blind spot.',
      examContextDe:
          'Vor jedem Fahrstreifenwechsel immer den Schulterblick für den toten Winkel ausführen.',
    ),
    OskGlossaryTerm(
      id: 'code_36',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Akwaplanacja (poduszka wodna)',
      phoneticHint: 'ak-va-pla-NA-tsya',
      translationUk: 'Аквапланування (водяна подушка під шинами)',
      translationEn: 'Aquaplaning / hydroplaning',
      translationDe: 'Aquaplaning (Aufschwimmen auf Wasserfilm)',
      examContextPl:
          'Gdy auto traci kontakt z jezdnią na wodzie: zdejmij nogę z gazu i trzymaj kierownicę prosto — nie hamuj gwałtownie.',
      examContextUk:
          'При акваплануванні відпустіть газ і тримайте кермо прямо — не гальмуйте різко.',
      examContextEn:
          'If tyres hydroplane: ease off the throttle and hold the wheel straight — do not brake hard.',
      examContextDe:
          'Bei Aquaplaning Gas wegnehmen und Lenkrad gerade halten — nicht ruckartig bremsen.',
    ),
    OskGlossaryTerm(
      id: 'code_37',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Czas reakcji i droga zatrzymania',
      phoneticHint: 'chas re-AK-tsyi i DRO-ga za-tshi-MA-nya',
      translationUk: 'Час реакції (1 с) та повний зупинний шлях',
      translationEn: 'Reaction time and total stopping distance',
      translationDe: 'Reaktionszeit und Anhalteweg',
      examContextPl:
          'Droga zatrzymania = droga reakcji (ok. 1 s) + droga hamowania (rośnie z kwadratem prędkości).',
      examContextUk:
          'Зупинний шлях = шлях реакції (~1 с) + гальмівний шлях (зростає пропорційно квадрату швидкості).',
      examContextEn:
          'Stopping distance = reaction distance (~1 s) + braking distance (scales with speed squared).',
      examContextDe:
          'Anhalteweg = Reaktionsweg (~1 s) + Bremsweg (wächst quadratisch mit der Geschwindigkeit).',
    ),
    OskGlossaryTerm(
      id: 'code_38',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Pojazd uprzywilejowany (błysk + dźwięk)',
      phoneticHint: 'PO-yazd up-shi-vi-le-yo-VA-ni',
      translationUk: 'Транспортний засіб із перевагою (маячок + сирена)',
      translationEn: 'Emergency vehicle (blue lights AND siren)',
      translationDe: 'Einsatzfahrzeug (Blaulicht UND Einsatzhorn)',
      examContextPl:
          'Pojazd jest uprzywilejowany tylko wtedy, gdy wysyła jednocześnie sygnały świetlne (niebieskie) i dźwiękowe.',
      examContextUk:
          'Спецтранспорт має пріоритет лише за одночасного ввімкнення синіх маячків і сирени.',
      examContextEn:
          'A vehicle has emergency priority only when BOTH blue flashing lights and siren are active.',
      examContextDe:
          'Sonderrechte gelten nur bei gleichzeitig eingeschaltetem Blaulicht und Martinshorn.',
    ),
    OskGlossaryTerm(
      id: 'code_39',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Przejazd kolejowo-drogowy (kat. A–F)',
      phoneticHint: 'PSHE-yazd ko-le-YO-vo dro-GO-vi',
      translationUk: 'Залізничний переїзд (категорії A–F)',
      translationEn: 'Railway level crossing (categories A–F)',
      translationDe: 'Bahnübergang (Kategorien A–F)',
      relatedSignCode: 'G-1a',
      examContextPl:
          'Zakaz wjazdu na przejazd, jeśli po drugiej stronie nie ma miejsca na kontynuowanie jazdy.',
      examContextUk:
          'Заборонено виїжджати на переїзд, якщо за ним немає місця для продовження руху.',
      examContextEn:
          'Never enter a level crossing unless there is enough space on the other side to clear it.',
      examContextDe:
          'Befahren eines Bahnübergangs verboten, wenn dahinter kein Platz zum Weiterfahren ist.',
    ),
    OskGlossaryTerm(
      id: 'code_40',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Zakaz wyprzedzania na przejściu dla pieszych',
      phoneticHint: 'ZA-kaz vi-pshe-DZA-nya na PSHEY-shchyu',
      translationUk: 'Заборона обгону на пішохідному переході та перед ним',
      translationEn: 'Ban on overtaking at or immediately before a crosswalk',
      translationDe: 'Überholverbot am und unmittelbar vor dem Zebrastreifen',
      examContextPl:
          'Wyprzedzanie na przejściu (bez kierowanego ruchu) to jedno z najgroźniejszych naruszeń: 1500 zł (3000 zł recydywa) i 15 pkt.',
      examContextUk:
          'Обгін на переході чи перед ним — грубе порушення: 1500 злотих (3000 у рецидиві) та 15 балів.',
      examContextEn:
          'Overtaking at an uncontrolled pedestrian crossing carries 1500 PLN (3000 PLN repeat) and 15 points.',
      examContextDe:
          'Überholen am Zebrastreifen wird mit 1500 PLN (3000 PLN bei Wiederholung) und 15 Punkten geahndet.',
    ),
    OskGlossaryTerm(
      id: 'code_41',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Przewożenie dzieci i fotelik (150 cm)',
      phoneticHint: 'pshe-vo-ZHE-nye DYE-chee i fo-TE-lik',
      translationUk: 'Перевезення дітей та автокрісло (до 150 см)',
      translationEn: 'Child restraint seat requirement (under 150 cm)',
      translationDe: 'Kindersitzpflicht (unter 150 cm Körpergröße)',
      examContextPl:
          'Dziecko poniżej 150 cm wzrostu musi podróżować w foteliku lub innym urządzeniu podtrzymującym.',
      examContextUk:
          'Дитина зростом до 150 см має їхати в автокріслі або бустері.',
      examContextEn:
          'Children under 150 cm in height must travel in an approved child safety seat.',
      examContextDe:
          'Kinder unter 150 cm Körpergröße müssen in einem geeigneten Kindersitz gesichert sein.',
    ),
    OskGlossaryTerm(
      id: 'code_42',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Zatrzymanie prawa jazdy za >50 km/h (3 mies.)',
      phoneticHint: 'za-tshi-MA-nye PRA-va YAZ-di',
      translationUk: 'Позбавлення прав на 3 місяці за перевищення >50 км/год',
      translationEn: '3-month licence suspension for >50 km/h speeding',
      translationDe: '3 Monate Fahrverbot bei >50 km/h Überschreitung',
      examContextPl:
          'Przekroczenie prędkości o ponad 50 km/h w obszarze zabudowanym (lub na jednojezdniowej dwukierunkowej poza nim) = 3 mies. bez prawa jazdy.',
      examContextUk:
          'Перевищення швидкості понад 50 км/год у населеному пункті = вилучення прав на 3 місяці.',
      examContextEn:
          'Exceeding the speed limit by >50 km/h in a built-up area triggers an automatic 3-month suspension.',
      examContextDe:
          'Über 50 km/h zu schnell innerorts führt zu sofortigem 3-monatigem Führerscheinentzug.',
    ),
    OskGlossaryTerm(
      id: 'code_43',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Stan po użyciu alkoholu vs nietrzeźwość',
      phoneticHint: 'stan po u-ZHI-chyu al-ko-HO-lu',
      translationUk: 'Стан сп’яніння (0,2–0,5‰) проти нетверезості (>0,5‰)',
      translationEn: 'Impaired (0.2–0.5‰) vs intoxicated (>0.5‰)',
      translationDe: 'Alkoholeinfluss (0,2–0,5‰) vs. Trunkenheit (>0,5‰)',
      examContextPl:
          'Od 0,2‰ do 0,5‰ to wykroczenie; powyżej 0,5‰ (0,25 mg/l) to przestępstwo (utrata praw i konfiskata auta od 1,5‰).',
      examContextUk:
          '0,2–0,5‰ — правопорушення; понад 0,5‰ — кримінальний злочин і конфіскація авто від 1,5‰.',
      examContextEn:
          '0.2–0.5‰ is a traffic offence; above 0.5‰ is a criminal offence with mandatory driving ban.',
      examContextDe:
          '0,2–0,5‰ ist eine Ordnungswidrigkeit; über 0,5‰ eine Straftat mit Führerscheinentzug.',
    ),
    OskGlossaryTerm(
      id: 'code_44',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Zatrzymanie dowodu rejestracyjnego (CEP)',
      phoneticHint: 'za-tshi-MA-nye do-VO-du',
      translationUk: 'Електронне затримання техпаспорта (CEP)',
      translationEn: 'Electronic retention of registration certificate (CEP)',
      translationDe: 'Elektronische Einziehung der Zulassung (CEP)',
      examContextPl:
          'Brak ważnego badania technicznego, zagrożenie bezpieczeństwa lub nadmierny hałas/spaliny = wpis zatrzymania w CEP.',
      examContextUk:
          'Відсутність техогляду або загроза безпеці = електронне блокування техпаспорта в базі CEP.',
      examContextEn:
          'Expired MOT or safety defect results in an electronic registration retention entry in CEP.',
      examContextDe:
          'Abgelaufene HU oder Sicherheitsmangel führt zur elektronischen Einziehung im CEP-Register.',
    ),
    OskGlossaryTerm(
      id: 'code_45',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Trójkąt ostrzegawczy (autostrada 100 m)',
      phoneticHint: 'TROOY-kont os-tshe-GAV-chi',
      translationUk: 'Знак аварійної зупинки (на автомагістралі — 100 м)',
      translationEn: 'Warning triangle (100 m behind on motorway)',
      translationDe: 'Warndreieck (100 m Abstand auf der Autobahn)',
      examContextPl:
          'Ustawienie trójkąta: autostrada/ekspresowa = 100 m, poza zabudowanym = 30–50 m, w zabudowanym = za pojazdem (do 1 m).',
      examContextUk:
          'Автомагістраль — 100 м; поза населеним пунктом — 30–50 м; у місті — одразу за авто.',
      examContextEn:
          'Motorway/expressway: 100 m; outside built-up area: 30–50 m; built-up area: right behind the car.',
      examContextDe:
          'Autobahn/Schnellstraße: 100 m; außerorts: 30–50 m; innerorts: direkt hinter dem Fahrzeug.',
    ),
    OskGlossaryTerm(
      id: 'code_46',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Światła do jazdy dziennej vs mijania',
      phoneticHint: 'SHVYA-twa do YAZ-di DYEN-ney',
      translationUk: 'Денні ходові вогні проти ближнього світла',
      translationEn: 'Daytime running lights (DRL) vs dipped beams',
      translationDe: 'Tagfahrlicht vs. Abblendlicht',
      examContextPl:
          'Na światłach dziennych możesz jechać wyłącznie od świtu do zmierzchu w warunkach normalnej przejrzystości powietrza.',
      examContextUk:
          'На денних вогнях (DRL) можна їхати лише вдень за доброї видимості; у туман/дощ/тунель — тільки ближнє світло!',
      examContextEn:
          'DRL may be used only from dawn to dusk in clear weather; switch to dipped beams in rain, fog or tunnels.',
      examContextDe:
          'Tagfahrlicht nur bei Tageslicht und klarer Sicht; bei Regen, Nebel oder im Tunnel Abblendlicht einschalten.',
    ),
    OskGlossaryTerm(
      id: 'code_47',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Hulajnoga elektryczna i UTO (limit 20 km/h)',
      phoneticHint: 'hu-lay-NO-ga e-lek-TRICH-na',
      translationUk: 'Електросамокат і персональний електротранспорт (20 км/год)',
      translationEn: 'E-scooter and personal mobility device (20 km/h)',
      translationDe: 'E-Scooter und Elektrokleinstfahrzeuge (20 km/h)',
      examContextPl:
          'Na chodniku kierujący hulajnogą elektryczną porusza się z prędkością zbliżoną do pieszego i ustępuje mu miejsca.',
      examContextUk:
          'На тротуарі електросамокат їде зі швидкістю пішохода та завжди поступається пішоходам.',
      examContextEn:
          'When riding on a pavement, e-scooters must match walking speed and yield to pedestrians.',
      examContextDe:
          'Auf Gehwegen müssen E-Scooter Schrittgeschwindigkeit fahren und Fußgängern Vorrang geben.',
    ),
    OskGlossaryTerm(
      id: 'code_48',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Limity prędkości kat. B (50 / 90 / 100 / 120 / 140)',
      phoneticHint: 'li-MI-ti prend-KOSH-chee',
      translationUk: 'Обмеження швидкості для кат. B (50/90/100/120/140)',
      translationEn: 'Speed limits for cat. B (50 / 90 / 100 / 120 / 140 km/h)',
      translationDe: 'Tempolimits Klasse B (50 / 90 / 100 / 120 / 140 km/h)',
      examContextPl:
          'Autostrada 140, ekspresowa 2-jezdniowa 120, ekspresowa 1-jezdniowa lub dwujezdniowa zwykła 100, zwykła 90, zabudowany 50.',
      examContextUk:
          'Автомагістраль 140, швидкісна 120/100, поза містом 90, у місті 50 км/год.',
      examContextEn:
          'Motorway 140, dual expressway 120, single expressway 100, rural road 90, built-up 50 km/h.',
      examContextDe:
          'Autobahn 140, Schnellstraße 120/100, außerorts 90, innerorts 50 km/h.',
    ),
    OskGlossaryTerm(
      id: 'code_49',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Holowanie pojazdu (30 / 60 km/h)',
      phoneticHint: 'ho-lo-VA-nye po-YAZ-du',
      translationUk: 'Буксирування автомобіля (30 км/год у місті, 60 поза містом)',
      translationEn: 'Towing a vehicle (30 km/h urban / 60 km/h rural)',
      translationDe: 'Abschleppen (30 km/h innerorts / 60 km/h außerorts)',
      examContextPl:
          'Zakaz holowania na autostradzie (wyjątek: holowniki specjalistyczne do najbliższego zjazdu). Linka 4–6 m.',
      examContextUk:
          'Буксирування на автомагістралі заборонене (крім спецтехніки до найближчого з’їзду). Трос 4–6 м.',
      examContextEn:
          'Towing by regular cars is banned on motorways; tow rope length must be 4–6 m with red/white warning.',
      examContextDe:
          'Abschleppen durch Pkw auf Autobahnen verboten; Abschleppseil 4–6 m lang.',
    ),
    OskGlossaryTerm(
      id: 'code_50',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Przewóz ładunku i gabaryty (2,55 m / 4 m)',
      phoneticHint: 'PSHE-vooz wa-DUN-ku',
      translationUk: 'Перевезення вантажу та габарити авто',
      translationEn: 'Cargo loading and vehicle dimensions',
      translationDe: 'Ladungssicherung und Fahrzeugabmessungen',
      examContextPl:
          'Ładunek nie może wystawać z przodu o >0,5 m od pojazdu (>1,5 m od siedzenia kierowcy) ani z tyłu o >2 m.',
      examContextUk:
          'Вантаж не може виступати спереду понад 0,5 м і ззаду понад 2 м (понад 0,5 м — обов’язково позначити).',
      examContextEn:
          'Cargo may protrude max 0.5 m to the front and max 2 m to the rear (mark protrusions >0.5 m).',
      examContextDe:
          'Ladung darf vorn max. 0,5 m und hinten max. 2 m überstehen (ab 0,5 m kennzeichnen).',
    ),
    OskGlossaryTerm(
      id: 'code_51',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Kolizja drogowa vs wypadek drogowy',
      phoneticHint: 'ko-LEE-zya vs vi-PA-dek',
      translationUk: 'Дрібне зіткнення (колізія) проти ДТП з постраждалими',
      translationEn: 'Minor collision (property damage) vs injury accident',
      translationDe: 'Sachschadenunfall vs. Verkehrsunfall mit Personenschaden',
      examContextPl:
          'Przy samej kolizji bez rannych niezwłocznie usuń auta z jezdni; przy wypadku wezwij 112 i zabezpiecz miejsce.',
      examContextUk:
          'У разі зіткнення без травмованих приберіть авто з проїзної частини; якщо є поранені — викликайте 112.',
      examContextEn:
          'If no one is injured, clear vehicles off the road immediately; if injured, call 112 and leave vehicles in place.',
      examContextDe:
          'Bei reinem Sachschaden Fahrbahn sofort räumen; bei Verletzten 112 rufen und Unfallstelle sichern.',
    ),
    OskGlossaryTerm(
      id: 'code_52',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Obowiązkowe ubezpieczenie OC i UFG',
      phoneticHint: 'u-bez-pye-CHE-nye O-tseh',
      translationUk: 'Обов’язкове страхування цивільної відповідальності (OC)',
      translationEn: 'Mandatory third-party liability insurance (OC)',
      translationDe: 'Kfz-Haftpflichtversicherung (OC)',
      examContextPl:
          'Brak OC nawet przez 1 dzień grozi wysoką karą z Ubezpieczeniowego Funduszu Gwarancyjnego (UFG).',
      examContextUk:
          'Навіть 1 день без страховки OC загрожує високим штрафом від фонду UFG.',
      examContextEn:
          'Even a single day without valid OC insurance triggers severe statutory fines from UFG.',
      examContextDe:
          'Schon ein Tag ohne gültige Haftpflichtversicherung führt zu hohen Strafen durch den UFG-Fonds.',
    ),
    OskGlossaryTerm(
      id: 'code_53',
      section: OskGlossarySection.highwayCodeTerms,
      polishTerm: 'Zasada ograniczonego zaufania (art. 4 PoRD)',
      phoneticHint: 'za-SA-da og-ra-ni-CHO-ne-go za-u-FA-nya',
      translationUk: 'Принцип обмеженої довіри на дорозі',
      translationEn: 'Principle of limited trust on the road',
      translationDe: 'Grundsatz des eingeschränkten Vertrauens',
      examContextPl:
          'Masz prawo liczyć, że inni przestrzegają przepisów, chyba że ich zachowanie wskazuje na coś przeciwnego.',
      examContextUk:
          'Ви можете розраховувати на дотримання правил іншими, доки їхня поведінка не свідчить про зворотне.',
      examContextEn:
          'You may assume others obey traffic laws unless circumstances show they may act otherwise.',
      examContextDe:
          'Sie dürfen auf regelkonformes Verhalten vertrauen, außer Anzeichen sprechen dagegen.',
    ),
    OskGlossaryTerm(
      id: 'hood_26',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Systemy wspomagania kierowcy ADAS (AEB, LKA, ACC)',
      phoneticHint: 'sis-TE-mi A-das',
      translationUk: 'Системи допомоги водієві ADAS (AEB, LKA, ACC)',
      translationEn: 'ADAS Driver Assistance Systems (AEB, LKA, ACC)',
      translationDe: 'Fahrerassistenzsysteme ADAS (AEB, LKA, ACC)',
      examContextPl:
          'AEB (awaryjne hamowanie), LKA (utrzymanie pasa), ACC (aktywny tempomat) wspomagają, lecz nie zastępują kierowcy.',
      examContextUk:
          'AEB (екстрене гальмування), LKA (утримання смуги), ACC (адаптивний круїз) допомагають, але відповідає водій.',
      examContextEn:
          'AEB, LKA and ACC assist the driver, but full legal responsibility always remains with the driver.',
      examContextDe:
          'AEB, LKA und ACC unterstützen den Fahrer, ersetzen aber niemals seine volle Verantwortung.',
    ),
    OskGlossaryTerm(
      id: 'hood_27',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Pojazd elektryczny EV (bateria HV i rekuperacja)',
      phoneticHint: 'PO-yazd e-lek-TRICH-ni E-fau',
      translationUk: 'Електромобіль EV (високовольтна батарея та рекуперація)',
      translationEn: 'Electric Vehicle EV (HV battery & regenerative braking)',
      translationDe: 'Elektrofahrzeug EV (Hochvoltbatterie & Rekuperation)',
      examContextPl:
          'Pomarańczowe przewody pod maską EV to instalacja wysokiego napięcia (HV) — nie wolno ich dotykać przy awarii.',
      examContextUk:
          'Помаранчеві кабелі під капотом EV — це висока напруга (HV), не торкайтеся їх при аварії.',
      examContextEn:
          'Orange cables under an EV bonnet carry high voltage (HV) — never touch them after a crash.',
      examContextDe:
          'Orangefarbene Kabel im EV-Motorraum führen Hochspannung (HV) — nach Unfall niemals berühren.',
    ),
    OskGlossaryTerm(
      id: 'hood_28',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Defibrylator AED (automatyczna defibrylacja)',
      phoneticHint: 'de-fib-ri-LA-tor A-E-De',
      translationUk: 'Автоматичний зовнішній дефібрилятор AED',
      translationEn: 'Automated External Defibrillator (AED)',
      translationDe: 'Automatisierter Externer Defibrillator (AED)',
      examContextPl:
          'Włącz urządzenie AED i przyklej elektrody na odsłoniętą klatkę piersiową; urządzenie samo analizuje rytm.',
      examContextUk:
          'Увімкніть AED, наклейте електроди на оголену грудну клітку та виконуйте голосові команди.',
      examContextEn:
          'Turn on the AED, attach pads to bare chest and follow voice prompts; never touch patient during shock.',
      examContextDe:
          'AED einschalten, Elektroden auf den freien Brustkorb kleben und den Sprachanweisungen folgen.',
    ),
    OskGlossaryTerm(
      id: 'hood_29',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Resuscytacja krążeniowo-oddechowa RKO (30:2)',
      phoneticHint: 're-sus-tsi-TA-tsya er-ka-O',
      translationUk: 'Серцево-легенева реанімація RKO (30 натискань : 2 вдихи)',
      translationEn: 'Cardiopulmonary resuscitation CPR (30:2 at 100–120/min)',
      translationDe: 'Herz-Lungen-Wiederbelebung (30:2 bei 100–120/Min.)',
      examContextPl:
          'U dorosłego bez oddechu wykonuj 30 uciśnięć klatki piersiowej na głębokość 5–6 cm (100–120/min) i 2 oddechy.',
      examContextUk:
          'Дорослим без дихання: 30 натискань на глибину 5–6 см (100–120/хв) та 2 рятівні вдихи.',
      examContextEn:
          'For an unresponsive non-breathing adult: 30 chest compressions (5–6 cm, 100–120/min) to 2 rescue breaths.',
      examContextDe:
          'Bei Atemstillstand: 30 Herzdruckmassagen (5–6 cm tief, 100–120/Min.) im Wechsel mit 2 Beatmungen.',
    ),
    OskGlossaryTerm(
      id: 'hood_30',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'Płyn AdBlue (układ SCR w dieslu)',
      phoneticHint: 'pwin AD-bloo',
      translationUk: 'Рідина AdBlue (система очищення вихлопу SCR)',
      translationEn: 'AdBlue / DEF fluid (diesel SCR system)',
      translationDe: 'AdBlue-Flüssigkeit (SCR-Abgasnachbehandlung)',
      examContextPl:
          'Brak płynu AdBlue uniemożliwi ponowne uruchomienie silnika Diesla po zgaszeniu.',
      examContextUk:
          'Відсутність рідини AdBlue заблокує повторний запуск дизельного двигуна.',
      examContextEn:
          'Running out of AdBlue prevents a modern diesel engine from restarting once switched off.',
      examContextDe:
          'Ist der AdBlue-Tank leer, lässt sich ein moderner Dieselmotor nicht mehr neu starten.',
    ),
    OskGlossaryTerm(
      id: 'hood_31',
      section: OskGlossarySection.underHoodElements,
      polishTerm: 'System eCall (112) oraz ESP / ABS',
      phoneticHint: 'SIS-tem i-KOL o-raz E-ES-PE / A-BE-ES',
      translationUk: 'Система автоматичного виклику eCall (112) та ESP / ABS',
      translationEn: 'eCall emergency system (112) and ESP / ABS',
      translationDe: 'eCall-Notrufsystem (112) sowie ESP / ABS',
      examContextPl:
          'eCall automatycznie łączy z numerem 112 po otwarciu poduszek powietrznych; ABS zapobiega blokowaniu kół przy hamowaniu.',
      examContextUk:
          'eCall автоматично викликає 112 при спрацюванні подушок; ABS запобігає блокуванню коліс.',
      examContextEn:
          'eCall automatically dials 112 when airbags deploy; ABS prevents wheel lockup under hard braking.',
      examContextDe:
          'eCall wählt nach Airbag-Auslösung automatisch 112; ABS verhindert das Blockieren der Räder.',
    ),
  ];
}

class _BilingualPhraseReplacement {
  final String plPattern;
  final String uk;
  final String en;
  final String de;

  const _BilingualPhraseReplacement({
    required this.plPattern,
    required this.uk,
    required this.en,
    required this.de,
  });
}
