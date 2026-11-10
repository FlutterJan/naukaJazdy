import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/accessibility_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/ai_instructor_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/common_and_navigation_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/feedback_and_review_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/gamification_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/knowledge_and_practical_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/learning_and_exam_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/notifications_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/offline_media_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/paywall_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/share_and_legal_l10n.dart';
import 'package:nauka_jazdy/core/localization/dictionaries/statistics_l10n.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';

/// Główny system tłumaczeń aplikacji wspierający języki PL, EN, DE oraz UK.
class T {
  /// Indeks języka: `0 = PL`, `1 = EN`, `2 = DE`, `3 = UK`.
  static int aktualnyJezyk = 0;

  /// Aktualizuje statyczny indeks języka na podstawie [AppLanguage] z Riverpoda.
  static void syncFromLanguage(AppLanguage language) {
    aktualnyJezyk = language.legacyIndex;
  }

  /// Zwraca aktualny język jako [AppLanguage].
  static AppLanguage get currentLanguage => AppLanguage.fromIndex(aktualnyJezyk);

  static final Map<String, List<String>> _slownik = <String, List<String>>{
    ...commonAndNavigationL10n,
    ...learningAndExamL10n,
    ...knowledgeAndPracticalL10n,
    ...aiInstructorL10n,
    ...statisticsL10n,
    ...gamificationL10n,
    ...feedbackAndReviewL10n,
    ...notificationsL10n,
    ...offlineMediaL10n,
    ...paywallL10n,
    ...shareAndLegalL10n,
    ...accessibilityL10n,
  };

  /// Niemodyfikowalny słownik wszystkich zarejestrowanych fraz.
  static Map<String, List<String>> get dictionary =>
      Map<String, List<String>>.unmodifiable(_slownik);

  /// Reaktywnie pobiera przetłumaczony tekst z wykorzystaniem `appSettingsProvider`.
  static String watch(WidgetRef ref, String tekstPL) {
    final language = ref.watch(
      appSettingsProvider.select((state) => state.language),
    );
    syncFromLanguage(language);
    return t(tekstPL, language: language);
  }

  /// Reaktywnie pobiera przetłumaczony szablon `{klucz}` z wykorzystaniem `appSettingsProvider`.
  static String watchFormat(
    WidgetRef ref,
    String templatePL,
    Map<String, Object?> args,
  ) {
    final language = ref.watch(
      appSettingsProvider.select((state) => state.language),
    );
    syncFromLanguage(language);
    return tf(templatePL, args, language: language);
  }

  /// Zwraca tłumaczenie dla klucza [tekstPL] (PL, EN, DE, UK) z bezpiecznym fallbackiem do PL.
  static String t(String tekstPL, {AppLanguage? language}) {
    final int langIndex = language?.legacyIndex ?? aktualnyJezyk;
    final List<String>? variants = _slownik[tekstPL];
    if (variants != null && variants.isNotEmpty) {
      if (langIndex < 0 || langIndex >= variants.length) {
        return variants[0];
      }
      final String candidate = variants[langIndex];
      return candidate.isNotEmpty ? candidate : variants[0];
    }
    return tekstPL;
  }

  /// Tłumaczy szablon [templatePL] i podstawia parametry postaci `{nazwa}`.
  static String tf(
    String templatePL,
    Map<String, Object?> args, {
    AppLanguage? language,
  }) {
    String resolved = t(templatePL, language: language);
    for (final entry in args.entries) {
      resolved = resolved.replaceAll('{${entry.key}}', '${entry.value ?? ''}');
    }
    return resolved;
  }

  /// Zwraca odpowiedni wariant językowy bez konieczności rejestracji klucza w mapie.
  static String pick({
    required String pl,
    required String en,
    required String de,
    required String uk,
    AppLanguage? language,
  }) {
    final int langIndex = language?.legacyIndex ?? aktualnyJezyk;
    return switch (langIndex) {
      1 => en,
      2 => de,
      3 => uk,
      _ => pl,
    };
  }
}
