import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_cloud_service.dart';

/// Wybrany plik logo szkoły OSK gotowy do wysłania do Firebase Storage.
typedef PickedOskLogoFile = ({
  Uint8List bytes,
  String contentType,
  String fileName,
});

/// Kreator pierwszego uruchomienia dla właściciela szkoły OSK („Skonfiguruj swoją szkołę OSK”).
///
/// Zbiera dane rejestrowe (nazwa, NIP, nr ewidencyjny, miasto, adres, telefon,
/// link Google Maps, kolor akcentu), opcjonalny plik logo do `Firebase Storage`
/// (`schools/{schoolId}/branding/logo.png`) oraz obowiązkowy 4-cyfrowy PIN Kiosku,
/// po czym wywołuje Cloud Function `registerOskSchoolOwner`.
class OskSchoolOnboardingWizardDialog extends StatefulWidget {
  final String initialEmail;
  final String initialLeadInstructorName;
  final Future<OskSchoolOnboardingResult> Function(
    OskSchoolOnboardingRequest request,
  ) onSubmit;

  @visibleForTesting
  final Future<PickedOskLogoFile?> Function()? pickLogoOverride;

  const OskSchoolOnboardingWizardDialog({
    super.key,
    this.initialEmail = '',
    this.initialLeadInstructorName = '',
    required this.onSubmit,
    this.pickLogoOverride,
  });

  static Future<OskSchoolOnboardingResult?> show(
    BuildContext context, {
    String initialEmail = '',
    String initialLeadInstructorName = '',
    required Future<OskSchoolOnboardingResult> Function(
      OskSchoolOnboardingRequest request,
    ) onSubmit,
    Future<PickedOskLogoFile?> Function()? pickLogoOverride,
  }) {
    return showDialog<OskSchoolOnboardingResult>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => OskSchoolOnboardingWizardDialog(
        initialEmail: initialEmail,
        initialLeadInstructorName: initialLeadInstructorName,
        onSubmit: onSubmit,
        pickLogoOverride: pickLogoOverride,
      ),
    );
  }

  @override
  State<OskSchoolOnboardingWizardDialog> createState() =>
      _OskSchoolOnboardingWizardDialogState();
}

class _OskSchoolOnboardingWizardDialogState
    extends State<OskSchoolOnboardingWizardDialog> {
  static const List<int> _paletteHex = <int>[
    0xFF2563EB,
    0xFF0EA5E9,
    0xFF10B981,
    0xFF8B5CF6,
    0xFFF59E0B,
    0xFFEF4444,
  ];

  final TextEditingController _schoolNameCtrl = TextEditingController();
  final TextEditingController _nipCtrl = TextEditingController();
  final TextEditingController _registryCtrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _googleMapsCtrl = TextEditingController();
  final TextEditingController _kioskPinCtrl = TextEditingController();

  int _selectedAccentHex = _paletteHex.first;
  PickedOskLogoFile? _pickedLogo;
  bool _obscurePin = true;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _schoolNameCtrl.dispose();
    _nipCtrl.dispose();
    _registryCtrl.dispose();
    _cityCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _googleMapsCtrl.dispose();
    _kioskPinCtrl.dispose();
    super.dispose();
  }

  String _inferImageMimeType(String? ext) {
    final String lower = (ext ?? '').trim().toLowerCase();
    return switch (lower) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/png',
    };
  }

  Future<void> _pickLogo() async {
    if (_isSubmitting) return;
    setState(() => _errorText = null);

    try {
      PickedOskLogoFile? picked;
      if (widget.pickLogoOverride != null) {
        picked = await widget.pickLogoOverride!();
      } else {
        final FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.image,
          withData: true,
        );
        final PlatformFile? file =
            result != null && result.files.isNotEmpty ? result.files.first : null;
        if (file != null && file.bytes != null && file.bytes!.isNotEmpty) {
          picked = (
            bytes: file.bytes!,
            contentType: _inferImageMimeType(file.extension),
            fileName: file.name,
          );
        }
      }

      if (!mounted || picked == null) return;
      if (picked.bytes.length > FirebaseOskSchoolCloudGateway.maxLogoSizeBytes) {
        setState(() {
          _errorText = 'Wybrany plik logo przekracza limit 2 MB.';
        });
        return;
      }
      setState(() {
        _pickedLogo = picked;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Nie udało się wczytać pliku logo: $error';
      });
    }
  }

  String? _validateInputs() {
    if (_schoolNameCtrl.text.trim().length < 2) {
      return 'Podaj pełną nazwę szkoły OSK (min. 2 znaki).';
    }
    if (!FirebaseOskSchoolCloudGateway.isValidPolishNip(_nipCtrl.text)) {
      return 'Podaj poprawny 10-cyfrowy numer NIP (z prawidłową sumą kontrolną).';
    }
    if (_registryCtrl.text.trim().length < 2) {
      return 'Podaj numer ewidencyjny OSK ze Starostwa.';
    }
    if (_cityCtrl.text.trim().length < 2) {
      return 'Podaj miasto siedziby szkoły OSK.';
    }
    if (_addressCtrl.text.trim().length < 3) {
      return 'Podaj pełny adres siedziby szkoły OSK.';
    }
    final String rawMaps = _googleMapsCtrl.text.trim();
    if (rawMaps.isNotEmpty) {
      final Uri? parsed = Uri.tryParse(rawMaps);
      if (parsed == null ||
          (parsed.scheme != 'https' && parsed.scheme != 'http') ||
          parsed.host.isEmpty) {
        return 'Link Google Maps musi zaczynać się od https:// lub http://.';
      }
    }
    if (!FirebaseOskSchoolCloudGateway.isValidFourDigitPin(_kioskPinCtrl.text)) {
      return 'Ustaw obowiązkowy 4-cyfrowy PIN stanowiska Kiosk.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final String? validationError = _validateInputs();
    if (validationError != null) {
      setState(() => _errorText = validationError);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final OskSchoolOnboardingRequest request = OskSchoolOnboardingRequest(
      schoolName: _schoolNameCtrl.text.trim(),
      nip: FirebaseOskSchoolCloudGateway.normalizeNip(_nipCtrl.text),
      registryNumber: _registryCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      email: widget.initialEmail.trim(),
      leadInstructorName: widget.initialLeadInstructorName.trim(),
      googleMapsReviewUrl: _googleMapsCtrl.text.trim(),
      accentColorHex: _selectedAccentHex,
      kioskPin: _kioskPinCtrl.text.trim(),
      logoBytes: _pickedLogo?.bytes,
      logoContentType: _pickedLogo?.contentType,
    );

    final OskSchoolOnboardingResult result = await widget.onSubmit(request);
    if (!mounted) return;
    if (result.success) {
      Navigator.of(context).pop(result);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _errorText = result.errorMessagePl ??
          'Nie udało się zarejestrować szkoły OSK. Spróbuj ponownie.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final Color accent = Color(_selectedAccentHex);

    return AlertDialog(
      key: const Key('osk_school_onboarding_wizard_dialog'),
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.border),
      ),
      title: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.domain_add_rounded, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Skonfiguruj swoją szkołę OSK',
              style: AppTypography.titleLarge.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'Wypełnij dane swojej szkoły jazdy, aby utworzyć profil OSK w chmurze Firebase, skonfigurować Co-Branding i ustawić własny 4-cyfrowy PIN Kiosku.',
                style: AppTypography.bodyMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('osk_wizard_school_name_field'),
                controller: _schoolNameCtrl,
                enabled: !_isSubmitting,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Pełna nazwa szkoły OSK *',
                  hintText: 'np. OSK Alfa Centrum Szkolenia',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      key: const Key('osk_wizard_nip_field'),
                      controller: _nipCtrl,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.number,
                      maxLength: 13,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'NIP (10 cyfr) *',
                        hintText: 'np. 6762451234',
                        counterText: '',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('osk_wizard_registry_field'),
                      controller: _registryCtrl,
                      enabled: !_isSubmitting,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Nr ewidencyjny OSK *',
                        hintText: 'np. 00511234K',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: TextField(
                      key: const Key('osk_wizard_city_field'),
                      controller: _cityCtrl,
                      enabled: !_isSubmitting,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Miasto *',
                        hintText: 'np. Kraków',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: TextField(
                      key: const Key('osk_wizard_phone_field'),
                      controller: _phoneCtrl,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Telefon do biura OSK',
                        hintText: 'np. +48 600 100 200',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_wizard_address_field'),
                controller: _addressCtrl,
                enabled: !_isSubmitting,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Adres siedziby szkoły *',
                  hintText: 'np. ul. Karmelicka 12, 31-128 Kraków',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_wizard_google_maps_field'),
                controller: _googleMapsCtrl,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Link do wizytówki Google Maps (opcjonalnie)',
                  hintText: 'https://g.page/r/.../review',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Kolor akcentu Co-Brandingu szkoły',
                style: AppTypography.labelLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: _paletteHex.map((int hex) {
                  final bool selected = hex == _selectedAccentHex;
                  return InkWell(
                    key: Key('osk_wizard_color_${hex.toRadixString(16)}'),
                    onTap: _isSubmitting
                        ? null
                        : () => setState(() => _selectedAccentHex = hex),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Color(hex),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? colors.textPrimary
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: selected
                          ? const Icon(Icons.check, color: Colors.white, size: 18)
                          : null,
                    ),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: accent.withValues(alpha: 0.35)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.center,
                      child: _pickedLogo != null
                          ? Image.memory(
                              _pickedLogo!.bytes,
                              fit: BoxFit.cover,
                              width: 52,
                              height: 52,
                            )
                          : Icon(
                              Icons.image_outlined,
                              color: accent,
                              size: 24,
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _pickedLogo != null
                                ? _pickedLogo!.fileName
                                : 'Logo szkoły OSK (opcjonalnie, maks. 2 MB)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Zapisywane w Firebase Storage: schools/{schoolId}/branding/logo.png',
                            style: AppTypography.bodySmall.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_pickedLogo != null)
                      IconButton(
                        key: const Key('osk_wizard_clear_logo_button'),
                        tooltip: 'Usuń wybrane logo',
                        onPressed: _isSubmitting
                            ? null
                            : () => setState(() => _pickedLogo = null),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    OutlinedButton.icon(
                      key: const Key('osk_wizard_pick_logo_button'),
                      onPressed: _isSubmitting ? null : _pickLogo,
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(_pickedLogo != null ? 'Zmień' : 'Wybierz logo'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.warningSurface.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Bezpieczeństwo Stanowiska Kiosk i Egzaminu Wewnętrznego *',
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ustaw własny 4-cyfrowy PIN (brak domyślnego PIN-u). Będzie wymagany do odblokowania trybu instruktora w Kiosku oraz egzaminu wewnętrznego.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('osk_wizard_kiosk_pin_field'),
                      controller: _kioskPinCtrl,
                      enabled: !_isSubmitting,
                      obscureText: _obscurePin,
                      maxLength: 4,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Własny 4-cyfrowy PIN Kiosku *',
                        hintText: '••••',
                        counterText: '',
                        filled: true,
                        fillColor: colors.card,
                        prefixIcon: const Icon(Icons.pin_outlined),
                        suffixIcon: IconButton(
                          tooltip: _obscurePin ? 'Pokaż PIN' : 'Ukryj PIN',
                          onPressed: () =>
                              setState(() => _obscurePin = !_obscurePin),
                          icon: Icon(
                            _obscurePin
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorText != null) ...<Widget>[
                const SizedBox(height: 14),
                Container(
                  key: const Key('osk_wizard_error_text'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.errorSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        color: colors.error,
                        size: 18,
                      ),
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
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed:
              _isSubmitting ? null : () => Navigator.of(context).pop(null),
          child: const Text('Później'),
        ),
        FilledButton.icon(
          key: const Key('osk_wizard_submit_button'),
          onPressed: _isSubmitting ? null : _submit,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.verified_rounded, size: 18),
          label: Text(
            _isSubmitting
                ? 'Tworzenie szkoły OSK...'
                : 'Zapisz szkołę OSK i PIN',
          ),
        ),
      ],
    );
  }
}
