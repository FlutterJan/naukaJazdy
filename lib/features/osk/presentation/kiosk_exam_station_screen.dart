import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/firebase_bootstrap.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/exam/exam_question_screen.dart';
import 'package:nauka_jazdy/features/exam/services/word_exam_generator.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _KioskStage { welcome, exam, result }

/// Stanowisko Egzaminacyjne w Biurze OSK (Tryb Kiosk) na laptopy i salę wykładową.
class KioskExamStationScreen extends ConsumerStatefulWidget {
  @visibleForTesting
  final Future<WordExamSheet> Function(LicenseCategory category)?
      examSheetLoader;
  @visibleForTesting
  final SharedPreferences? sharedPreferencesOverride;
  @visibleForTesting
  final DateTime Function()? nowProvider;
  @visibleForTesting
  final OskSchoolPinVerifier? pinVerifier;

  const KioskExamStationScreen({
    super.key,
    this.examSheetLoader,
    this.sharedPreferencesOverride,
    this.nowProvider,
    this.pinVerifier,
  });

  @override
  ConsumerState<KioskExamStationScreen> createState() =>
      _KioskExamStationScreenState();
}

class _KioskExamStationScreenState
    extends ConsumerState<KioskExamStationScreen> {
  final GlobalKey<FormState> _studentFormKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _pkkController = TextEditingController();

  KioskStationConfig _config = const KioskStationConfig();
  List<KioskExamRecord> _records = const <KioskExamRecord>[];
  LicenseCategory _selectedCategory = LicenseCategory.b;
  _KioskStage _stage = _KioskStage.welcome;

  bool _isLoading = true;
  bool _isStartingExam = false;
  bool _instructorPanelOpen = false;
  String? _startError;

  WordExamSheet? _activeSheet;
  KioskExamRecord? _lastCompletedRecord;
  int _examSessionCounter = 0;

  @override
  void initState() {
    super.initState();
    _loadInitialState();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pkkController.dispose();
    super.dispose();
  }

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  Future<SharedPreferences> _resolvePrefs() async {
    return widget.sharedPreferencesOverride ??
        ref.read(sharedPreferencesProvider) ??
        await SharedPreferences.getInstance();
  }

  Future<void> _loadInitialState() async {
    final SharedPreferences prefs = await _resolvePrefs();
    KioskStationConfig config =
        await KioskExamRegistryStore.loadConfig(prefs: prefs);
    if (config.schoolId.isEmpty) {
      final String? inferredSchoolId =
          OskVoucherService.instance.activeVoucher?.payload.schoolId ??
              OskSchoolBrandingRegistry.extractSchoolIdFromCode(
                OskCourseRepository.instance.progress.oskAccessCode,
              );
      if (inferredSchoolId != null && inferredSchoolId.trim().isNotEmpty) {
        config = config.copyWith(schoolId: inferredSchoolId.trim());
      }
    }
    final List<KioskExamRecord> records =
        await KioskExamRegistryStore.loadRecords(prefs: prefs);
    if (!mounted) return;
    setState(() {
      _config = config;
      _records = records;
      _isLoading = false;
    });
  }

  Future<void> _startOfficialExam() async {
    if (_isStartingExam) return;
    if (!(_studentFormKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _isStartingExam = true;
      _startError = null;
    });

    try {
      final WordExamSheet sheet = widget.examSheetLoader != null
          ? await widget.examSheetLoader!(_selectedCategory)
          : await WordExamGenerator.instance.generateExam(
              category: _selectedCategory,
            );
      if (!mounted) return;
      if (sheet.questions.isEmpty) {
        setState(() {
          _isStartingExam = false;
          _startError =
              'Nie udało się wylosować pytań dla kategorii ${_selectedCategory.code}.';
        });
        return;
      }
      setState(() {
        _activeSheet = sheet;
        _examSessionCounter++;
        _stage = _KioskStage.exam;
        _isStartingExam = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isStartingExam = false;
        _startError = 'Błąd uruchamiania egzaminu: $e';
      });
    }
  }

  Future<void> _handleExamCompleted(
    int score,
    int maxPoints,
    Duration elapsed,
    List<Map<String, dynamic>> results,
  ) async {
    final DateTime completedAt = _now();
    final bool passed = WordExamGenerator.isPassingScore(score);
    final String protocolNumber = KioskExamRegistryStore.generateProtocolNumber(
      completedAt,
      _records.length,
    );
    final KioskExamRecord record = KioskExamRecord(
      id: 'kiosk_${completedAt.microsecondsSinceEpoch}',
      studentName: _nameController.text.trim(),
      studentPkkOrCode: _pkkController.text.trim(),
      licenseCategoryCode: _selectedCategory.code,
      score: score,
      maxPoints: maxPoints,
      passed: passed,
      durationSeconds: elapsed.inSeconds < 0 ? 0 : elapsed.inSeconds,
      completedAt: completedAt,
      protocolNumber: protocolNumber,
      oskName: _config.oskName,
    );

    final SharedPreferences prefs = await _resolvePrefs();
    final List<KioskExamRecord> updated =
        await KioskExamRegistryStore.appendRecord(record, prefs: prefs);
    if (!mounted) return;
    setState(() {
      _records = updated;
      _lastCompletedRecord = record;
      _activeSheet = null;
      _stage = _KioskStage.result;
    });
  }

  void _prepareForNextStudent() {
    _nameController.clear();
    _pkkController.clear();
    setState(() {
      _lastCompletedRecord = null;
      _activeSheet = null;
      _startError = null;
      _stage = _KioskStage.welcome;
    });
  }

  Future<void> _openInstructorPanelOrUnlock() async {
    if (!_config.isLocked) {
      setState(() {
        _instructorPanelOpen = true;
      });
      return;
    }

    final bool unlocked = await _showPinPromptDialog(
      title: 'Odblokuj Panel Instruktora OSK',
      subtitle:
          'Wpisz 4-cyfrowy PIN instruktora, aby uzyskać dostęp do rejestru i ustawień stanowiska.',
    );
    if (!unlocked || !mounted) return;
    final KioskStationConfig nextConfig = _config.copyWith(isLocked: false);
    final SharedPreferences prefs = await _resolvePrefs();
    await KioskExamRegistryStore.saveConfig(nextConfig, prefs: prefs);
    if (!mounted) return;
    setState(() {
      _config = nextConfig;
      _instructorPanelOpen = true;
    });
  }

  Future<void> _abortExamWithInstructorPin() async {
    final bool authorized = await _showPinPromptDialog(
      title: 'Przerwij egzamin (PIN Instruktora)',
      subtitle:
          'Wymagane potwierdzenie instruktora OSK. Wynik nie zostanie zapisany w rejestrze.',
    );
    if (!authorized || !mounted) return;
    setState(() {
      _activeSheet = null;
      _stage = _KioskStage.welcome;
    });
  }

  Future<OskSchoolPinVerificationResult> _verifyInstructorPin(
    String pin,
  ) async {
    final String cleanPin = pin.trim();
    if (!KioskStationConfig.isValidPin(cleanPin)) {
      return const OskSchoolPinVerificationResult(
        isValid: false,
        errorMessagePl: 'PIN instruktora musi składać się z dokładnie 4 cyfr.',
      );
    }

    if (widget.pinVerifier != null) {
      return widget.pinVerifier!(
        schoolId: _config.schoolId,
        pin: cleanPin,
      );
    }

    if (FirebaseBootstrap.isAvailable) {
      if (_config.schoolId.trim().isEmpty) {
        return const OskSchoolPinVerificationResult(
          isValid: false,
          pinNotConfigured: true,
          errorMessagePl:
              'PIN szkoły nie został jeszcze ustawiony. Właściciel OSK musi '
              'skonfigurować szkołę i 4-cyfrowy PIN w kreatorze Panelu OSK.',
        );
      }
      return OskSchoolCloudService.instance.verifySchoolPin(
        schoolId: _config.schoolId,
        pin: cleanPin,
      );
    }

    if (!_config.hasConfiguredLocalPin) {
      return const OskSchoolPinVerificationResult(
        isValid: false,
        pinNotConfigured: true,
        errorMessagePl:
            'PIN szkoły nie został jeszcze ustawiony. Właściciel OSK musi '
            'ustawić własny 4-cyfrowy PIN w Panelu OSK.',
      );
    }

    if (cleanPin == _config.instructorPin) {
      return const OskSchoolPinVerificationResult(isValid: true);
    }
    return const OskSchoolPinVerificationResult(
      isValid: false,
      errorMessagePl: 'Nieprawidłowy PIN instruktora.',
    );
  }

  Future<bool> _showPinPromptDialog({
    required String title,
    required String subtitle,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) => _PinPromptDialog(
        title: title,
        subtitle: subtitle,
        onVerifyPin: _verifyInstructorPin,
      ),
    );
    return result == true;
  }

  Future<void> _lockStation() async {
    final KioskStationConfig nextConfig = _config.copyWith(isLocked: true);
    final SharedPreferences prefs = await _resolvePrefs();
    await KioskExamRegistryStore.saveConfig(nextConfig, prefs: prefs);
    if (!mounted) return;
    setState(() {
      _config = nextConfig;
      _instructorPanelOpen = false;
    });
  }

  Future<void> _exitKioskMode() async {
    if (_config.isLocked) {
      await _openInstructorPanelOrUnlock();
      return;
    }
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (router != null) {
      router.go('/profile');
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _showProtocolModal(KioskExamRecord record) {
    final String protocolText = record.formatPrintableProtocol();
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          key: const Key('kiosk_protocol_dialog'),
          title: const Row(
            children: [
              Icon(CupertinoIcons.doc_text_fill, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Protokół Egzaminu Wewnętrznego',
                  style: AppTypography.titleMedium,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 580,
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.appColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.appColors.border),
                ),
                child: SelectableText(
                  protocolText,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Zamknij'),
            ),
            FilledButton.icon(
              key: const Key('kiosk_copy_protocol_button'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: protocolText));
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Skopiowano protokół A4 do schowka (gotowy do wydruku).',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(CupertinoIcons.printer_fill, size: 18),
              label: const Text('Kopiuj / Drukuj protokół'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final colors = context.appColors;

    return PopScope(
      canPop: !_config.isLocked && _stage != _KioskStage.exam,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        if (_stage == _KioskStage.exam) {
          _abortExamWithInstructorPin();
        } else if (_config.isLocked) {
          _openInstructorPanelOrUnlock();
        }
      },
      child: Scaffold(
        backgroundColor: colors.background,
        body: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    _buildTopStationBar(context),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeOutCubic,
                        child: _instructorPanelOpen && !_config.isLocked
                            ? _InstructorDashboardView(
                                key: const ValueKey('kiosk_instructor_view'),
                                config: _config,
                                records: _records,
                                onSaveConfig: (KioskStationConfig next) async {
                                  final prefs = await _resolvePrefs();
                                  await KioskExamRegistryStore.saveConfig(
                                    next,
                                    prefs: prefs,
                                  );
                                  if (!mounted) return;
                                  setState(() {
                                    _config = next;
                                  });
                                },
                                onClearRecords: () async {
                                  final prefs = await _resolvePrefs();
                                  await KioskExamRegistryStore.clearRecords(
                                    prefs: prefs,
                                  );
                                  if (!mounted) return;
                                  setState(() {
                                    _records = const <KioskExamRecord>[];
                                  });
                                },
                                onOpenProtocol: _showProtocolModal,
                                onLockAndReturn: _lockStation,
                                onExitKiosk: _exitKioskMode,
                              )
                            : _buildStageBody(context),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildTopStationBar(BuildContext context) {
    final colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 28 : 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              CupertinoIcons.desktopcomputer,
              color: colors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _config.oskName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  'Stanowisko Egzaminacyjne OSK • Tryb Kiosk',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _config.isLocked
                  ? colors.warningSurface
                  : colors.successSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _config.isLocked
                    ? colors.warning.withValues(alpha: 0.4)
                    : colors.success.withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _config.isLocked
                      ? CupertinoIcons.lock_fill
                      : CupertinoIcons.lock_open_fill,
                  size: 14,
                  color: _config.isLocked ? colors.warning : colors.success,
                ),
                const SizedBox(width: 6),
                Text(
                  _config.isLocked ? 'ZABLOKOWANE' : 'ODBLOKOWANE',
                  style: AppTypography.labelSmall.copyWith(
                    color: _config.isLocked ? colors.warning : colors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (_stage == _KioskStage.exam)
            OutlinedButton.icon(
              key: const Key('kiosk_abort_exam_button'),
              onPressed: _abortExamWithInstructorPin,
              icon: const Icon(CupertinoIcons.xmark_circle, size: 18),
              label: const Text('Przerwij (PIN)'),
            )
          else ...[
            OutlinedButton.icon(
              key: const Key('kiosk_instructor_panel_button'),
              onPressed: _openInstructorPanelOrUnlock,
              icon: Icon(
                _config.isLocked
                    ? CupertinoIcons.lock_shield
                    : CupertinoIcons.slider_horizontal_3,
                size: 18,
              ),
              label: Text(
                _config.isLocked ? 'Panel Instruktora (PIN)' : 'Panel Instruktora',
              ),
            ),
            if (!_config.isLocked) ...[
              const SizedBox(width: 8),
              IconButton(
                key: const Key('kiosk_exit_button'),
                tooltip: 'Wyjdź ze stanowiska Kiosk',
                onPressed: _exitKioskMode,
                icon: const Icon(CupertinoIcons.xmark),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildStageBody(BuildContext context) {
    switch (_stage) {
      case _KioskStage.welcome:
        return _buildWelcomeStage(context);
      case _KioskStage.exam:
        return _buildExamStage(context);
      case _KioskStage.result:
        return _buildResultStage(context);
    }
  }

  Widget _buildWelcomeStage(BuildContext context) {
    final colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isDesktop ? 32 : 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Container(
            padding: EdgeInsets.all(isDesktop ? 32 : 20),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Form(
              key: _studentFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'OFICJALNY EGZAMIN WEWNĘTRZNY OSK',
                          style: AppTypography.labelMedium.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Standard WORD 1:1 • Próg 68 / 74 pkt',
                        style: AppTypography.labelMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Witamy na Stanowisku Egzaminacyjnym',
                    style: AppTypography.displaySmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Wpisz swoje dane, wybierz kategorię prawa jazdy i rozpocznij pełny egzamin teoretyczny (20 pytań podstawowych + 12 specjalistycznych).',
                    style: AppTypography.bodyLarge.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: _buildNameField(),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: _buildPkkField(),
                        ),
                      ],
                    )
                  else ...[
                    _buildNameField(),
                    const SizedBox(height: 14),
                    _buildPkkField(),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Wybierz kategorię prawa jazdy',
                    style: AppTypography.titleSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: LicenseCategory.values.map((LicenseCategory cat) {
                      final bool selected = cat == _selectedCategory;
                      return ChoiceChip(
                        key: Key('kiosk_category_${cat.code}'),
                        label: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            'Kat. ${cat.code}',
                            style: AppTypography.titleSmall.copyWith(
                              color:
                                  selected ? Colors.white : colors.textPrimary,
                            ),
                          ),
                        ),
                        selected: selected,
                        selectedColor: colors.primary,
                        backgroundColor: colors.surfaceElevated,
                        side: BorderSide(
                          color: selected ? colors.primary : colors.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onSelected: (_) {
                          setState(() {
                            _selectedCategory = cat;
                          });
                        },
                      );
                    }).toList(growable: false),
                  ),
                  if (_startError != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.errorSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colors.error.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        _startError!,
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 56,
                    child: FilledButton.icon(
                      key: const Key('kiosk_start_exam_button'),
                      onPressed: _isStartingExam ? null : _startOfficialExam,
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: _isStartingExam
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(CupertinoIcons.play_arrow_solid),
                      label: Text(
                        'Rozpocznij Oficjalny Egzamin Wewnętrzny (32 pytania)',
                        style: AppTypography.titleMedium.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return TextFormField(
      key: const Key('kiosk_student_name_field'),
      controller: _nameController,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'Imię i Nazwisko kursanta *',
        hintText: 'np. Jan Kowalski',
        prefixIcon: const Icon(CupertinoIcons.person_fill),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      validator: (String? value) {
        final String trimmed = value?.trim() ?? '';
        if (trimmed.length < 3) {
          return 'Wpisz imię i nazwisko kursanta (min. 3 znaki).';
        }
        return null;
      },
    );
  }

  Widget _buildPkkField() {
    return TextFormField(
      key: const Key('kiosk_student_pkk_field'),
      controller: _pkkController,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        labelText: 'Numer PKK / Kod Kursanta (opcjonalnie)',
        hintText: 'np. 12345678901234567890',
        prefixIcon: const Icon(CupertinoIcons.barcode),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Widget _buildExamStage(BuildContext context) {
    final WordExamSheet? sheet = _activeSheet;
    if (sheet == null || sheet.questions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final int categoryIndex = UserProgressModelCategoryHelper.indexForCode(
      _selectedCategory.code,
    );

    return Navigator(
      key: ValueKey('kiosk_exam_nav_$_examSessionCounter'),
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (_) => ExamQuestionScreen(
          key: ValueKey('kiosk_exam_q0_$_examSessionCounter'),
          kategoriaPrawaJazdy: categoryIndex,
          index: sheet.questionIds,
          akutlanyIndexPyt: 0,
          indexTestu: 9000 + _examSessionCounter,
          currentScore: 0,
          examMode: ExamSimulationMode.officialWord,
          examFormat: ExamFormat.fullWord,
          examStartedAt: _now(),
          onExamCompleted: _handleExamCompleted,
        ),
      ),
    );
  }

  Widget _buildResultStage(BuildContext context) {
    final KioskExamRecord? record = _lastCompletedRecord;
    if (record == null) {
      return const SizedBox.shrink();
    }
    final colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final Color statusColor = record.passed ? colors.success : colors.error;
    final Color statusSurface =
        record.passed ? colors.successSurface : colors.errorSurface;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isDesktop ? 32 : 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Container(
            padding: EdgeInsets.all(isDesktop ? 32 : 20),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: statusSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        record.passed
                            ? CupertinoIcons.checkmark_seal_fill
                            : CupertinoIcons.xmark_octagon_fill,
                        color: statusColor,
                        size: 36,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WYNIK EGZAMINU: ${record.resultLabel}',
                              key: const Key('kiosk_result_status_text'),
                              style: AppTypography.headlineSmall.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${record.score} / ${record.maxPoints} pkt  (próg WORD: ${WordExamGenerator.passingScore} pkt)',
                              key: const Key('kiosk_result_score_text'),
                              style: AppTypography.titleMedium.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _ResultDetailRow(
                  label: 'Kursant',
                  value: record.studentName,
                ),
                _ResultDetailRow(
                  label: 'PKK / Kod Kursanta',
                  value: record.studentPkkOrCode.isEmpty
                      ? 'Nie podano'
                      : record.studentPkkOrCode,
                ),
                _ResultDetailRow(
                  label: 'Kategoria',
                  value: 'Kat. ${record.licenseCategoryCode}',
                ),
                _ResultDetailRow(
                  label: 'Nr protokołu OSK',
                  value: record.protocolNumber,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.checkmark_alt_circle_fill,
                        color: colors.success,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Wynik został zapisany w Rejestrze Egzaminów Wewnętrznych Biura OSK.',
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('kiosk_generate_protocol_button'),
                      onPressed: () => _showProtocolModal(record),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(240, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(CupertinoIcons.doc_text_fill),
                      label: const Text(
                        'Generuj Protokół Egzaminu Wewnętrznego',
                      ),
                    ),
                    FilledButton.icon(
                      key: const Key('kiosk_next_student_button'),
                      onPressed: _prepareForNextStudent,
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        minimumSize: const Size(260, 52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(CupertinoIcons.arrow_clockwise),
                      label: const Text(
                        'Zakończ i przygotuj stanowisko dla kolejnego kursanta',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _ResultDetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.titleSmall.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InstructorDashboardView extends StatefulWidget {
  final KioskStationConfig config;
  final List<KioskExamRecord> records;
  final Future<void> Function(KioskStationConfig next) onSaveConfig;
  final Future<void> Function() onClearRecords;
  final void Function(KioskExamRecord record) onOpenProtocol;
  final VoidCallback onLockAndReturn;
  final VoidCallback onExitKiosk;

  const _InstructorDashboardView({
    super.key,
    required this.config,
    required this.records,
    required this.onSaveConfig,
    required this.onClearRecords,
    required this.onOpenProtocol,
    required this.onLockAndReturn,
    required this.onExitKiosk,
  });

  @override
  State<_InstructorDashboardView> createState() =>
      _InstructorDashboardViewState();
}

class _InstructorDashboardViewState extends State<_InstructorDashboardView> {
  late final TextEditingController _oskNameController;
  late final TextEditingController _pinController;
  String? _pinError;

  @override
  void initState() {
    super.initState();
    _oskNameController = TextEditingController(text: widget.config.oskName);
    _pinController = TextEditingController(text: widget.config.instructorPin);
  }

  @override
  void dispose() {
    _oskNameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final String pin = _pinController.text.trim();
    if (pin.isNotEmpty && !KioskStationConfig.isValidPin(pin)) {
      setState(() {
        _pinError = 'PIN musi składać się z dokładnie 4 cyfr.';
      });
      return;
    }
    if (pin.isEmpty && widget.config.schoolId.trim().isEmpty) {
      setState(() {
        _pinError = 'Ustaw 4-cyfrowy PIN stanowiska (brak połączenia ze szkołą w chmurze).';
      });
      return;
    }
    setState(() {
      _pinError = null;
    });
    await widget.onSaveConfig(
      widget.config.copyWith(
        instructorPin: pin,
        oskName: _oskNameController.text.trim(),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Zapisano ustawienia stanowiska OSK.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bool isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isDesktop ? 28 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Panel Instruktora i Rejestr Egzaminów Biura OSK',
                    style: AppTypography.headlineSmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('kiosk_lock_station_button'),
                        onPressed: widget.onLockAndReturn,
                        icon: const Icon(CupertinoIcons.lock_fill, size: 18),
                        label: const Text('Zablokuj stanowisko dla kursantów'),
                      ),
                      OutlinedButton.icon(
                        onPressed: widget.onExitKiosk,
                        icon: const Icon(CupertinoIcons.arrow_left_square, size: 18),
                        label: const Text('Wyjdź z Trybu Kiosk'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ustawienia Stanowiska',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            key: const Key('kiosk_osk_name_field'),
                            controller: _oskNameController,
                            decoration: InputDecoration(
                              labelText: 'Nazwa Ośrodka Szkolenia Kierowców',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            key: const Key('kiosk_new_pin_field'),
                            controller: _pinController,
                            maxLength: 4,
                            keyboardType: TextInputType.number,
                            inputFormatters: <TextInputFormatter>[
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText: 'PIN instruktora (4 cyfry)',
                              errorText: _pinError,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            key: const Key('kiosk_save_config_button'),
                            onPressed: _saveSettings,
                            child: const Text('Zapisz'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Rejestr Egzaminów Wewnętrznych (${widget.records.length})',
                          style: AppTypography.titleMedium.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        if (widget.records.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final csv =
                                      KioskExamRegistryStore.exportRecordsCsv(
                                    widget.records,
                                  );
                                  await Clipboard.setData(
                                    ClipboardData(text: csv),
                                  );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Skopiowano rejestr CSV do schowka.',
                                      ),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  CupertinoIcons.doc_on_clipboard,
                                  size: 16,
                                ),
                                label: const Text('Eksportuj CSV'),
                              ),
                              TextButton.icon(
                                key: const Key('kiosk_clear_registry_button'),
                                onPressed: widget.onClearRecords,
                                icon: Icon(
                                  CupertinoIcons.trash,
                                  size: 16,
                                  color: colors.error,
                                ),
                                label: Text(
                                  'Wyczyść rejestr',
                                  style: TextStyle(color: colors.error),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (widget.records.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Text(
                          'Brak zarejestrowanych egzaminów na tym stanowisku.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        key: const Key('kiosk_registry_list'),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: widget.records.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (BuildContext context, int index) {
                          final KioskExamRecord r = widget.records[index];
                          final Color statusColor =
                              r.passed ? colors.success : colors.error;
                          final String dateStr =
                              '${r.completedAt.day.toString().padLeft(2, '0')}.${r.completedAt.month.toString().padLeft(2, '0')}.${r.completedAt.year} '
                              '${r.completedAt.hour.toString().padLeft(2, '0')}:${r.completedAt.minute.toString().padLeft(2, '0')}';

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 6,
                              horizontal: 4,
                            ),
                            leading: CircleAvatar(
                              backgroundColor:
                                  statusColor.withValues(alpha: 0.14),
                              child: Text(
                                r.licenseCategoryCode,
                                style: AppTypography.labelLarge.copyWith(
                                  color: statusColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(
                              r.studentName,
                              style: AppTypography.titleSmall.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              '${r.protocolNumber} • $dateStr${r.studentPkkOrCode.isNotEmpty ? ' • PKK: ${r.studentPkkOrCode}' : ''}',
                              style: AppTypography.bodySmall.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      r.resultLabel,
                                      style: AppTypography.labelMedium.copyWith(
                                        color: statusColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${r.score} / ${r.maxPoints} pkt',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  tooltip: 'Protokół egzaminu',
                                  onPressed: () => widget.onOpenProtocol(r),
                                  icon: const Icon(CupertinoIcons.doc_text),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinPromptDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final Future<OskSchoolPinVerificationResult> Function(String pin) onVerifyPin;

  const _PinPromptDialog({
    required this.title,
    required this.subtitle,
    required this.onVerifyPin,
  });

  @override
  State<_PinPromptDialog> createState() => _PinPromptDialogState();
}

class _PinPromptDialogState extends State<_PinPromptDialog> {
  final TextEditingController _pinController = TextEditingController();
  String? _errorText;
  bool _isVerifying = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isVerifying) return;
    setState(() {
      _isVerifying = true;
      _errorText = null;
    });
    final OskSchoolPinVerificationResult result =
        await widget.onVerifyPin(_pinController.text);
    if (!mounted) return;
    if (result.isValid) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _isVerifying = false;
      _errorText = result.errorMessagePl ?? 'Nieprawidłowy PIN instruktora.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('kiosk_pin_dialog'),
      title: Row(
        children: [
          const Icon(CupertinoIcons.lock_shield_fill, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.title,
              style: AppTypography.titleMedium,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.subtitle,
              style: AppTypography.bodyMedium.copyWith(
                color: context.appColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('kiosk_pin_input_field'),
              controller: _pinController,
              enabled: !_isVerifying,
              obscureText: true,
              autofocus: true,
              maxLength: 4,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: '4-cyfrowy PIN instruktora',
                hintText: '••••',
                errorText: _errorText,
                errorMaxLines: 3,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isVerifying ? null : () => Navigator.of(context).pop(false),
          child: const Text('Anuluj'),
        ),
        FilledButton(
          key: const Key('kiosk_pin_submit_button'),
          onPressed: _isVerifying ? null : _submit,
          child: _isVerifying
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Odblokuj'),
        ),
      ],
    );
  }
}

/// Pomocnicza konwersja kodu kategorii na indeks tablicowy używany przez `ExamQuestionScreen`.
class UserProgressModelCategoryHelper {
  const UserProgressModelCategoryHelper._();

  static int indexForCode(String code) {
    return switch (code.toUpperCase()) {
      'A' => 0,
      'B' => 1,
      'C' => 2,
      'D' => 3,
      'T' => 4,
      _ => 1,
    };
  }
}
