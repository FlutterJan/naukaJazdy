import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_referral_service.dart';
import 'package:share_plus/share_plus.dart';

/// Karta gratulacyjna po zdanym egzaminie wewnętrznym (>= 68/74 pkt) lub po
/// ukończeniu 15 modułów kursu OSK, zbierająca opinie 5★ Google Maps i polecenia.
class OskSchoolReviewBoosterCard extends ConsumerStatefulWidget {
  final OskSchoolBrandingModel? branding;
  final String studentName;
  final String? pkkNumber;
  final int? internalExamScore;
  final int passedModulesCount;
  final bool hasPassedInternalExam;
  final OskSchoolReferralService? referralService;
  final Future<bool> Function(Uri uri)? onLaunchUrl;
  final Future<void> Function(String message)? onShareMessage;
  final EdgeInsetsGeometry margin;

  const OskSchoolReviewBoosterCard({
    super.key,
    this.branding,
    this.studentName = 'Kursant',
    this.pkkNumber,
    this.internalExamScore,
    this.passedModulesCount = 0,
    this.hasPassedInternalExam = false,
    this.referralService,
    this.onLaunchUrl,
    this.onShareMessage,
    this.margin = EdgeInsets.zero,
  });

  /// Określa moment maksymalnej satysfakcji kursanta do wyświetlenia karty:
  /// zdany Oficjalny Egzamin Wewnętrzny (>= 68/74 pkt) lub ukończone 15 modułów.
  static bool shouldDisplay({
    int? internalExamScore,
    int passedModulesCount = 0,
    bool hasPassedInternalExam = false,
  }) {
    if (hasPassedInternalExam) return true;
    if (internalExamScore != null && internalExamScore >= 68) return true;
    return passedModulesCount >= 15;
  }

  @override
  ConsumerState<OskSchoolReviewBoosterCard> createState() =>
      _OskSchoolReviewBoosterCardState();
}

class _OskSchoolReviewBoosterCardState
    extends ConsumerState<OskSchoolReviewBoosterCard> {
  String? _generatedReferralMessage;
  String? _generatedReferralCode;
  bool _isBusyReview = false;
  bool _isBusyReferral = false;

  OskSchoolBrandingModel _resolveBranding() {
    if (widget.branding != null) return widget.branding!;
    final List<OskSchoolBrandingModel> all =
        OskSchoolBrandingRegistry.instance.allProfiles;
    return all.isNotEmpty
        ? all.first
        : const OskSchoolBrandingModel(
            schoolId: 'OSK',
            schoolName: 'Szkoła Jazdy OSK',
          );
  }

  OskSchoolReferralService _resolveService() {
    if (widget.referralService != null) return widget.referralService!;
    return ref.read(oskSchoolReferralServiceProvider);
  }

  Future<void> _handleRateSchool(OskSchoolBrandingModel branding) async {
    if (_isBusyReview) return;
    setState(() => _isBusyReview = true);
    HapticService.lightImpact();
    final OskSchoolReferralService service = _resolveService();
    final bool opened = await service.recordReviewClick(
      branding: branding,
      urlLauncher: widget.onLaunchUrl,
    );
    if (!mounted) return;
    setState(() => _isBusyReview = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          opened
              ? 'Dziękujemy! Otwieramy wizytówkę Google Maps szkoły ${branding.schoolName}.'
              : 'Zapisano prośbę o opinię 5★ dla ${branding.schoolName}.',
        ),
      ),
    );
  }

  Future<void> _handleReferFriend(OskSchoolBrandingModel branding) async {
    if (_isBusyReferral) return;
    setState(() => _isBusyReferral = true);
    HapticService.lightImpact();
    final OskSchoolReferralService service = _resolveService();
    final String code = service.generateStudentReferralCode(
      schoolId: branding.schoolId,
      studentName: widget.studentName,
      pkkNumber: widget.pkkNumber,
    );
    final String message = await service.generateAndRecordReferral(
      branding: branding,
      studentName: widget.studentName,
      pkkNumber: widget.pkkNumber,
    );

    if (!mounted) return;
    setState(() {
      _generatedReferralCode = code;
      _generatedReferralMessage = message;
      _isBusyReferral = false;
    });

    if (widget.onShareMessage != null) {
      await widget.onShareMessage!(message);
    } else {
      try {
        await SharePlus.instance.share(
          ShareParams(
            text: message,
            subject: 'Zaproszenie na kurs w ${branding.schoolName}',
          ),
        );
      } catch (_) {
        // Środowiska testowe / brak natywnego arkusza udostępniania – treść jest w schowku.
      }
    }

    try {
      await Clipboard.setData(ClipboardData(text: message));
    } catch (_) {
      // Ignorujemy brak kanału schowka w środowisku headless.
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Skopiowano zaproszenie z kodem $code dla znajomego!',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool visible = OskSchoolReviewBoosterCard.shouldDisplay(
      internalExamScore: widget.internalExamScore,
      passedModulesCount: widget.passedModulesCount,
      hasPassedInternalExam: widget.hasPassedInternalExam,
    );
    if (!visible) return const SizedBox.shrink();

    final AppColorExtension colors = context.appColors;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);
    final OskSchoolBrandingModel branding = _resolveBranding();
    final bool examPassed = widget.hasPassedInternalExam ||
        (widget.internalExamScore != null && widget.internalExamScore! >= 68);
    final String achievementSubtitle = examPassed
        ? (widget.internalExamScore != null
            ? 'Świetny wynik ${widget.internalExamScore}/74 pkt na egzaminie wewnętrznym w ${branding.schoolName}!'
            : 'Oficjalny Egzamin Wewnętrzny w ${branding.schoolName} zaliczony!')
        : 'Ukończyłeś wszystkie 15 modułów (30h teorii) w ${branding.schoolName}!';

    return Padding(
      padding: widget.margin,
      child: AnimatedContainer(
        key: const Key('osk_school_review_booster_card'),
        duration: animDuration,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colors.warning.withValues(alpha: 0.45),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: colors.warning.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: colors.warningSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Icon(
                    Icons.star_rounded,
                    color: colors.warning,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Gratulacje! Poleć ${branding.schoolName}',
                        style: AppTypography.titleLarge.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        achievementSubtitle,
                        style: AppTypography.bodyMedium.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.card_giftcard_rounded,
                    color: colors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      branding.effectiveReferralBonusText,
                      key: const Key('osk_review_booster_bonus_text'),
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              button: true,
              label:
                  'Oceń swoją szkołę jazdy ${branding.schoolName} na 5 gwiazdek',
              child: SizedBox(
                height: 50,
                child: FilledButton.icon(
                  key: const Key('osk_review_booster_rate_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.warning,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed:
                      _isBusyReview ? null : () => _handleRateSchool(branding),
                  icon: const Icon(Icons.star_rate_rounded),
                  label: Text(
                    '⭐ Oceń swoją szkołę jazdy ${branding.schoolName} na 5 gwiazdek',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              button: true,
              label:
                  'Wyślij znajomemu zaproszenie na kurs w ${branding.schoolName}',
              child: SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  key: const Key('osk_review_booster_referral_button'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.primary,
                    side: BorderSide(color: colors.primary, width: 1.4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isBusyReferral
                      ? null
                      : () => _handleReferFriend(branding),
                  icon: const Icon(Icons.send_to_mobile_rounded),
                  label: Text(
                    '📲 Wyślij znajomemu zaproszenie na kurs w ${branding.schoolName}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            if (_generatedReferralMessage != null &&
                _generatedReferralCode != null) ...<Widget>[
              const SizedBox(height: 14),
              Container(
                key: const Key('osk_review_booster_referral_preview'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(
                          Icons.verified_rounded,
                          size: 18,
                          color: colors.success,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Twój kod polecający: $_generatedReferralCode',
                            style: AppTypography.labelLarge.copyWith(
                              color: colors.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Kopiuj wiadomość',
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: _generatedReferralMessage!),
                            );
                          },
                          icon: Icon(
                            Icons.copy_rounded,
                            size: 18,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _generatedReferralMessage!,
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
