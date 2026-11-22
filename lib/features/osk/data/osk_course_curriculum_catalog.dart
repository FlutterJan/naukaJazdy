import 'package:nauka_jazdy/features/osk/data/osk_curriculum_part1_data.dart';
import 'package:nauka_jazdy/features/osk/data/osk_curriculum_part2_data.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Pełny katalog 15 modułów wykładowych OSK (Moduły 01–15 = 30 godzin lekcyjnych / 1350 minut)
/// łączący Część 1 (Moduły 01–08) oraz Część 2 (Moduły 09–15).
abstract final class OskCourseCurriculumCatalog {
  static const List<OskModule> allModules = <OskModule>[
    ...OskCurriculumPart1Data.modules,
    ...OskCurriculumPart2Data.modules,
  ];

  /// Pełny program 30-godzinnego Kursu Teoretycznego OSK (Kat. B) z kompletnymi slajdami.
  static const OskCourseCurriculumModel fullCategoryBCurriculum =
      OskCourseCurriculumModel(
    id: 'osk_curriculum_cat_b_2026_full',
    titlePl: '30-Godzinny Kurs Teoretyczny OSK (Kat. B)',
    legalBasisPl:
        'Rozporządzenie Ministra Infrastruktury i Budownictwa w sprawie szkolenia osób ubiegających się o uprawnienia do kierowania pojazdami, instruktorów i wykładowców (30 godz. lekcyjnych × 45 min = 1350 min)',
    modules: allModules,
  );
}
