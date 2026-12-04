import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/providers/app_settings_provider.dart';
import 'package:nauka_jazdy/core/services/haptic_service.dart';
import 'package:nauka_jazdy/core/theme/adaptive_layout.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_voucher_service.dart';
import 'package:nauka_jazdy/features/paywall/services/subscription_service.dart';

/// Modalny arkusz / okno dialogowe aktywacji Kodu Szkoły Jazdy (Vouchera OSK).
class OskVoucherRedeemSheet extends ConsumerStatefulWidget {
  final String? initialCode;
  final OskVoucherService? voucherService;
  final SubscriptionService? subscriptionService;
  final OskCourseRepository? courseRepository;
  final ValueChanged<OskActiveVoucherRecord>? onRedeemed;

  const OskVoucherRedeemSheet({
    super.key,
    this.initialCode,
    this.voucherService,
    this.subscriptionService,
    this.courseRepository,
    this.onRedeemed,
  });

  /// Otwiera formularz aktywacji kodu OSK jako dialog na desktopie lub arkusz na telefonie.
  static Future<OskActiveVoucherRecord?> show(
    BuildContext context, {
    String? initialCode,
  }) {
    HapticService.lightImpact();
    final bool isWide =
        MediaQuery.sizeOf(context).width >= AdaptiveLayout.tabletShortestSide;
    if (isWide) {
      return showDialog<OskActiveVoucherRecord>(
        context: context,
        builder: (BuildContext dialogContext) {
          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560, maxHeight: 740),
              child: OskVoucherRedeemSheet(initialCode: initialCode),
            ),
          );
        },
      );
    }

    return showModalBottomSheet<OskActiveVoucherRecord>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: OskVoucherRedeemSheet(initialCode: initialCode),
        );
      },
    );
  }

  @override
  ConsumerState<OskVoucherRedeemSheet> createState() =>
      _OskVoucherRedeemSheetState();
}

class _OskVoucherRedeemSheetState extends ConsumerState<OskVoucherRedeemSheet>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _pkkController;
  late final AnimationController _confettiController;

  OskVoucherValidationResult? _liveValidation;
  OskActiveVoucherRecord? _redeemedRecord;
  String? _errorText;
  bool _isSubmitting = false;

  OskVoucherService get _service =>
      widget.voucherService ?? ref.read(oskVoucherServiceProvider);

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(
      text: widget.initialCode != null
          ? OskVoucherService.formatVoucherInput(widget.initialCode!)
          : '',
    );
    final courseProgress = OskCourseRepository.instance.progress;
    _nameController = TextEditingController(
      text: courseProgress.studentFullName,
    );
    _pkkController = TextEditingController(
      text: courseProgress.pkkNumber,
    );
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (_codeController.text.isNotEmpty) {
      _liveValidation = _service.validateCodeOffline(_codeController.text);
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _pkkController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  void _onCodeChanged(String value) {
    final String formatted = OskVoucherService.formatVoucherInput(value);
    setState(() {
      _errorText = null;
      _liveValidation = formatted.length >= 8
          ? _service.validateCodeOffline(formatted)
          : null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final settingsNotifier = ref.read(appSettingsProvider.notifier);
    final OskVoucherRedemptionResult result = await _service.redeemVoucher(
      rawCode: _codeController.text,
      studentFullName: _nameController.text,
      pkkNumber: _pkkController.text,
      settingsNotifier: settingsNotifier,
      subscriptionService:
          widget.subscriptionService ?? SubscriptionService.instance,
      courseRepository: widget.courseRepository ?? OskCourseRepository.instance,
    );

    if (!mounted) return;

    if (result.success && result.record != null) {
      await ref.read(subscriptionProvider.notifier).syncEntitlementsFromStore();
      if (!mounted) return;
      HapticService.heavyImpact();
      final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
      if (!reduceMotion) {
        _confettiController.forward(from: 0);
      }
      setState(() {
        _isSubmitting = false;
        _redeemedRecord = result.record;
        _errorText = null;
      });
      widget.onRedeemed?.call(result.record!);
    } else {
      HapticService.mediumImpact();
      setState(() {
        _isSubmitting = false;
        _errorText = result.errorMessagePl ??
            result.validation.errorMessagePl ??
            'Nie udało się aktywować kodu OSK.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Container(
      key: const Key('osk_voucher_redeem_sheet'),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: <Widget>[
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
              child: AnimatedSwitcher(
                duration: animDuration,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeOutCubic,
                child: _redeemedRecord != null
                    ? _buildSuccessWelcome(
                        context,
                        colors,
                        _redeemedRecord!,
                      )
                    : _buildForm(context, colors),
              ),
            ),
            if (_redeemedRecord != null && !reduceMotion)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _confettiController,
                    builder: (BuildContext context, _) {
                      return CustomPaint(
                        painter: _OskConfettiPainter(
                          progress: _confettiController.value,
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, AppColorExtension colors) {
    final OskVoucherPayload? preview =
        (_liveValidation != null && _liveValidation!.isValid)
            ? _liveValidation!.payload
            : null;

    return Column(
      key: const ValueKey<String>('osk_voucher_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.verified_user_rounded,
                color: colors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Aktywuj Kod Szkoły Jazdy (OSK)',
                    style: AppTypography.titleLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Odblokuj pełny dostęp PRO i 30h Kurs Teoretyczny OSK.',
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const Key('osk_voucher_close_button'),
              tooltip: 'Zamknij',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icon(Icons.close_rounded, color: colors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Kod dostępowy z OSK',
          style: AppTypography.labelLarge.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('osk_voucher_code_field'),
          controller: _codeController,
          onChanged: _onCodeChanged,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: const <TextInputFormatter>[
            OskVoucherCodeTextInputFormatter(),
          ],
          style: AppTypography.titleMedium.copyWith(
            color: colors.textPrimary,
            letterSpacing: 0.8,
          ),
          decoration: InputDecoration(
            hintText: 'np. OSK-AUTOSTART-B90-7K4M',
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: colors.textSecondary.withValues(alpha: 0.7),
            ),
            prefixIcon: Icon(Icons.qr_code_2_rounded, color: colors.primary),
            filled: true,
            fillColor: colors.surfaceElevated,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.primary, width: 1.8),
            ),
          ),
        ),
        if (preview != null) ...<Widget>[
          const SizedBox(height: 12),
          Container(
            key: const Key('osk_voucher_preview_banner'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.successSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colors.success.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              children: <Widget>[
                _SchoolLogoBadge(metadata: preview.schoolMetadata, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        preview.schoolName,
                        style: AppTypography.titleSmall.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                      Text(
                        'Kat. ${preview.licenseCategory.code} • ${preview.durationDays} dni PRO + Kurs OSK',
                        style: AppTypography.bodySmall.copyWith(
                          color: colors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.check_circle_rounded, color: colors.success),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'Imię i Nazwisko kursanta *',
          style: AppTypography.labelLarge.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('osk_voucher_name_field'),
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'np. Jan Kowalski',
            prefixIcon: Icon(Icons.person_outline_rounded, color: colors.primary),
            filled: true,
            fillColor: colors.surfaceElevated,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.primary, width: 1.8),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Numer PKK (opcjonalny — 20 cyfr)',
          style: AppTypography.labelLarge.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('osk_voucher_pkk_field'),
          controller: _pkkController,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: 'np. 12345678901234567890',
            prefixIcon: Icon(Icons.badge_outlined, color: colors.primary),
            filled: true,
            fillColor: colors.surfaceElevated,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: colors.primary, width: 1.8),
            ),
          ),
        ),
        if (_errorText != null) ...<Widget>[
          const SizedBox(height: 12),
          Container(
            key: const Key('osk_voucher_error_banner'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.errorSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.error_outline_rounded, color: colors.error, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorText!,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            key: const Key('osk_voucher_submit_button'),
            onPressed: _isSubmitting ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.lock_open_rounded),
            label: Text(
              _isSubmitting
                  ? 'Weryfikacja kodu OSK...'
                  : 'Aktywuj kod i odblokuj PRO',
              style: AppTypography.labelLarge.copyWith(color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessWelcome(
    BuildContext context,
    AppColorExtension colors,
    OskActiveVoucherRecord record,
  ) {
    final OskVoucherPayload payload = record.payload;
    return Column(
      key: const ValueKey<String>('osk_voucher_success_welcome'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: _SchoolLogoBadge(
            metadata: payload.schoolMetadata,
            size: 68,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Witaj w ${payload.schoolName}!',
          textAlign: TextAlign.center,
          style: AppTypography.headlineSmall.copyWith(
            color: colors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${record.studentFullName} — Twój pakiet PRO + Kurs OSK (Kat. ${payload.licenseCategory.code}) jest aktywny przez ${payload.durationDays} dni.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.successSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.success.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Odblokowane moduły:',
                style: AppTypography.labelLarge.copyWith(
                  color: colors.success,
                ),
              ),
              const SizedBox(height: 8),
              for (final OskVoucherFeature feature
                  in payload.unlockedFeatures)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: colors.success,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          feature.labelPl,
                          style: AppTypography.bodySmall.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: FilledButton(
            key: const Key('osk_voucher_done_button'),
            onPressed: () => Navigator.of(context).pop(record),
            style: FilledButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Przejdź do nauki',
              style: AppTypography.labelLarge.copyWith(color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _SchoolLogoBadge extends StatelessWidget {
  final OskSchoolMetadata metadata;
  final double size;

  const _SchoolLogoBadge({
    required this.metadata,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent = Color(metadata.accentColorHex);
    return Container(
      key: const Key('osk_voucher_school_logo'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[accent, accent.withValues(alpha: 0.72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: accent.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        metadata.badgeText,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _OskConfettiParticle {
  final double startXFactor;
  final double driftFactor;
  final double speedFactor;
  final int colorIndex;
  final double rotationSign;

  const _OskConfettiParticle({
    required this.startXFactor,
    required this.driftFactor,
    required this.speedFactor,
    required this.colorIndex,
    required this.rotationSign,
  });
}

class _OskConfettiPainter extends CustomPainter {
  final double progress;

  _OskConfettiPainter({required this.progress});

  static const List<Color> _palette = <Color>[
    Color(0xFF2563EB),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFF0EA5E9),
  ];

  static final List<_OskConfettiParticle> _particles = _generateParticles();

  static List<_OskConfettiParticle> _generateParticles() {
    final math.Random rng = math.Random.secure();
    return List<_OskConfettiParticle>.generate(36, (int i) {
      return _OskConfettiParticle(
        startXFactor: rng.nextDouble(),
        driftFactor: (rng.nextDouble() - 0.5) * 90,
        speedFactor: 0.65 + rng.nextDouble() * 0.55,
        colorIndex: i % _palette.length,
        rotationSign: i.isEven ? 3 : -3,
      );
    }, growable: false);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final double opacity = (1.0 - progress).clamp(0.0, 1.0);
    final Paint paint = Paint();
    for (final _OskConfettiParticle p in _particles) {
      final double startX = p.startXFactor * size.width;
      final double drift = p.driftFactor * progress;
      final double y = -12 + progress * (size.height + 40) * p.speedFactor;
      final double x = startX + drift;
      paint.color = _palette[p.colorIndex].withValues(alpha: opacity);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * math.pi * p.rotationSign);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -2.5, 8, 5),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _OskConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
