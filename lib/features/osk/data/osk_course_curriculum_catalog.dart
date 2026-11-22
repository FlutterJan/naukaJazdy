import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block1_rules_signs.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block2_priority_maneuvers.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block3_participants_conditions.dart';
import 'package:nauka_jazdy/features/osk/data/modules/osk_modules_block4_tech_firstaid_law.dart';
import 'package:nauka_jazdy/features/osk/models/osk_course_models.dart';

/// Pełny katalog 22 modułów wykładowych OSK (Moduły 01–22 = 30 godzin lekcyjnych / 1350 minut)
/// łączący 4 bloki tematyczne programu nauczania.
abstract final class OskCourseCurriculumCatalog {
  static const List<OskModule> allModules = <OskModule>[
    ...OskModulesBlock1RulesSigns.modules,
    ...OskModulesBlock2PriorityManeuvers.modules,
    ...OskModulesBlock3ParticipantsConditions.modules,
    ...OskModulesBlock4TechFirstAidLaw.modules,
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
