import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/theme/app_colors.dart';
import 'package:nauka_jazdy/core/theme/app_typography.dart';
import 'package:nauka_jazdy/features/osk/repositories/osk_course_repository.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_auth_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cloud_sync_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_cross_device_pairing_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_qr_matrix.dart';
import 'package:share_plus/share_plus.dart';

/// Ekran Błyskawicznego Parowania i Przenoszenia Postępów Telefon ↔ Laptop.
///
/// Oferuje dwa komplementarne tryby synchronizacji:
/// 1. Szybki Kod Parowania / Token Synchronizacji (`OSK-SYNC-...`) + wektorowy Kod QR.
/// 2. Synchronizacja w Chmurze po Kodzie Kursanta OSK (`OskCloudSyncService`).
class OskDeviceSyncScreen extends ConsumerStatefulWidget {
  final OskCrossDevicePairingService? pairingServiceOverride;
  final OskCloudSyncService? cloudSyncServiceOverride;
  final OskCloudAuthService? authServiceOverride;

  const OskDeviceSyncScreen({
    super.key,
    this.pairingServiceOverride,
    this.cloudSyncServiceOverride,
    this.authServiceOverride,
  });

  @override
  ConsumerState<OskDeviceSyncScreen> createState() =>
      _OskDeviceSyncScreenState();
}

class _OskDeviceSyncScreenState extends ConsumerState<OskDeviceSyncScreen> {
  final TextEditingController _importController = TextEditingController();
  final TextEditingController _pairingCodeController = TextEditingController();
  OskCrossDeviceExportResult? _exportResult;
  OskCrossDeviceImportResult? _lastImportResult;
  OskCloudPairingTicket? _cloudPairingTicket;
  String? _importError;
  String? _pairingError;
  String? _pairingSuccessMessage;
  bool _isImporting = false;
  bool _isCreatingTicket = false;
  bool _isRedeemingPairing = false;
  bool _showQrCode = true;

  OskCrossDevicePairingService get _pairingService =>
      widget.pairingServiceOverride ??
      ref.read(oskCrossDevicePairingServiceProvider);

  OskCloudSyncService get _cloudSyncService =>
      widget.cloudSyncServiceOverride ??
      ref.read(oskCloudSyncServiceProvider);

  OskCloudAuthService get _authService =>
      widget.authServiceOverride ?? ref.read(oskCloudAuthServiceProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _regenerateExportPackage();
      }
    });
  }

  @override
  void dispose() {
    _importController.dispose();
    _pairingCodeController.dispose();
    super.dispose();
  }

  void _regenerateExportPackage() {
    setState(() {
      _exportResult = _pairingService.exportSyncPackage();
    });
  }

  Future<void> _copySyncToken() async {
    final OskCrossDeviceExportResult exportResult =
        _exportResult ?? _pairingService.exportSyncPackage();
    if (_exportResult == null) {
      setState(() => _exportResult = exportResult);
    }
    await Clipboard.setData(ClipboardData(text: exportResult.token));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Skopiowano kod synchronizacji OSK-SYNC-... do schowka.',
        ),
      ),
    );
  }

  Future<void> _shareStateFile() async {
    final String content = _pairingService.buildExportJsonFileContent();
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: content,
          subject: 'Stan nauki OSK (OSK-SYNC)',
        ),
      );
    } on MissingPluginException {
      await Clipboard.setData(ClipboardData(text: content));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Skopiowano plik stanu OSK (JSON) do schowka.'),
        ),
      );
    }
  }

  Future<void> _pasteFromClipboard() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final String text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      setState(() {
        _importError = 'Schowek jest pusty.';
      });
      return;
    }
    setState(() {
      _importController.text = text;
      _importError = null;
    });
  }

  Future<void> _importAndMerge() async {
    final String rawInput = _importController.text.trim();
    if (rawInput.isEmpty) {
      setState(() {
        _importError = 'Wklej kod synchronizacji OSK-SYNC-... z drugiego urządzenia.';
      });
      return;
    }

    setState(() {
      _isImporting = true;
      _importError = null;
    });

    try {
      final OskCrossDeviceImportResult result =
          await _pairingService.importSyncPackage(rawInput);
      if (!mounted) return;
      setState(() {
        _lastImportResult = result;
        _exportResult = _pairingService.exportSyncPackage();
        _isImporting = false;
        _importController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Scalono postępy z drugiego urządzenia bez utraty danych (CRDT).',
          ),
        ),
      );
    } on OskCrossDevicePairingException catch (e) {
      if (!mounted) return;
      setState(() {
        _importError = e.message;
        _isImporting = false;
      });
    }
  }

  Future<void> _triggerCloudSync() async {
    await _cloudSyncService.syncNow();
    if (!mounted) return;
    _regenerateExportPackage();
  }

  Future<void> _createCloudPairingTicket() async {
    if (_isCreatingTicket) return;
    setState(() {
      _isCreatingTicket = true;
      _pairingError = null;
      _pairingSuccessMessage = null;
    });
    try {
      final OskCloudPairingTicket ticket =
          await _pairingService.createCloudPairingTicket();
      if (!mounted) return;
      setState(() {
        _cloudPairingTicket = ticket;
        _isCreatingTicket = false;
      });
    } on OskCrossDevicePairingException catch (e) {
      if (!mounted) return;
      setState(() {
        _pairingError = e.message;
        _isCreatingTicket = false;
      });
    }
  }

  Future<void> _redeemCloudPairingCode() async {
    if (_isRedeemingPairing) return;
    final String code = _pairingCodeController.text.trim();
    if (code.isEmpty) {
      setState(() {
        _pairingError = 'Wpisz jednorazowy kod parowania z drugiego urządzenia.';
      });
      return;
    }
    setState(() {
      _isRedeemingPairing = true;
      _pairingError = null;
      _pairingSuccessMessage = null;
    });
    try {
      final OskCloudPairingRedeemResult result =
          await _pairingService.redeemCloudPairingTicket(code);
      if (!mounted) return;
      setState(() {
        _isRedeemingPairing = false;
        _pairingCodeController.clear();
        _pairingSuccessMessage =
            'Połączono urządzenie z kontem (${result.signedInUid ?? result.targetUid}).';
        _exportResult = _pairingService.exportSyncPackage();
      });
    } on OskCrossDevicePairingException catch (e) {
      if (!mounted) return;
      setState(() {
        _pairingError = e.message;
        _isRedeemingPairing = false;
      });
    }
  }

  void _openEnlargedQrDialog(OskQrMatrix matrix) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final AppColorExtension colors = dialogContext.appColors;
        return Dialog(
          key: const Key('osk_qr_enlarged_dialog'),
          backgroundColor: colors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Kod QR Synchronizacji OSK',
                  style: AppTypography.titleLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Zeskanuj aparatem telefonu lub czytnikiem, aby przenieść postępy w 3 sekundy.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                OskQrCodeView(
                  key: const Key('osk_qr_enlarged_view'),
                  matrix: matrix,
                  size: 280,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('osk_qr_dialog_close_button'),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Zamknij'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatLastSync(DateTime? lastSyncedAt) {
    if (lastSyncedAt == null) {
      return 'jeszcze nie synchronizowano';
    }
    final Duration diff = DateTime.now().difference(lastSyncedAt);
    if (diff.inSeconds < 60) {
      return 'przed chwilą';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min temu';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} godz. temu';
    }
    return '${diff.inDays} dni temu';
  }

  @override
  Widget build(BuildContext context) {
    final AppColorExtension colors = context.appColors;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    ref.watch(oskCourseProgressProvider);

    final OskPairingLocalSummary summary = _pairingService.getLocalSummary();
    final Duration animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 200);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Parowanie Telefon ↔ Laptop'),
        backgroundColor: colors.card,
        foregroundColor: colors.textPrimary,
        elevation: 0,
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool isDesktop = constraints.maxWidth >= 1024.0;
          final double maxWidth = isDesktop ? 1240 : 760;

          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 32 : 16,
              vertical: 20,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildHeaderSummaryCard(colors, summary),
                    const SizedBox(height: 20),
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            flex: 6,
                            child: _buildMode1TokenCard(colors, animDuration),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 5,
                            child: _buildMode2CloudCard(colors),
                          ),
                        ],
                      )
                    else ...<Widget>[
                      _buildMode1TokenCard(colors, animDuration),
                      const SizedBox(height: 16),
                      _buildMode2CloudCard(colors),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderSummaryCard(
    AppColorExtension colors,
    OskPairingLocalSummary summary,
  ) {
    return Container(
      key: const Key('osk_device_sync_summary_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  Icons.devices_rounded,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Przenieś cały stan nauki w 3 sekundy',
                      style: AppTypography.titleLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rozwiązuj pytania na telefonie, przerabiaj wykłady 16:9 na laptopie i zdaj egzamin w biurze OSK bez utraty ani jednego punktu.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _SummaryPill(
                icon: Icons.school_rounded,
                label: summary.oskAccessCode.isNotEmpty
                    ? 'OSK: ${summary.oskAccessCode}'
                    : 'Kurs indywidualny',
                colors: colors,
              ),
              _SummaryPill(
                icon: Icons.view_module_rounded,
                label:
                    'Moduły: ${summary.passedModulesCount}/${summary.totalModulesCount}',
                colors: colors,
              ),
              _SummaryPill(
                icon: Icons.timer_rounded,
                label: 'Czas nauki: ${summary.totalStudyMinutes} min',
                colors: colors,
              ),
              _SummaryPill(
                icon: Icons.assignment_turned_in_rounded,
                label: 'Egzaminy: ${summary.internalExamAttemptsCount}',
                colors: colors,
              ),
              _SummaryPill(
                icon: Icons.star_rounded,
                label:
                    'Opanowane: ${summary.masteredQuestionsCount} • Błędy: ${summary.mistakesCount} • Ulubione: ${summary.favoritesCount}',
                colors: colors,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMode1TokenCard(AppColorExtension colors, Duration animDuration) {
    final OskCrossDeviceExportResult? exportResult = _exportResult;
    final String token = exportResult?.token ?? '';
    final OskQrMatrix? qrMatrix = exportResult?.qrMatrix;

    return Container(
      key: const Key('osk_sync_mode1_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.qr_code_2_rounded, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tryb 1: Szybki Kod Parowania / Kod QR (OSK-SYNC)',
                  style: AppTypography.titleMedium.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Skompresowany pakiet GZIP + Base64Url z podpisem integralności SHA-256 i bezstratnym scalaniem CRDT.',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          if (exportResult != null) ...<Widget>[
            Container(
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Twój Kod Synchronizacji',
                          style: AppTypography.labelLarge.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${exportResult.compressedBytes} B (SHA-256 ✓)',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.success,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    token,
                    key: const Key('osk_sync_token_text'),
                    maxLines: 3,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                FilledButton.icon(
                  key: const Key('osk_copy_sync_token_button'),
                  onPressed: _copySyncToken,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Kopiuj kod synchronizacji'),
                ),
                OutlinedButton.icon(
                  key: const Key('osk_share_state_file_button'),
                  onPressed: _shareStateFile,
                  icon: const Icon(Icons.file_download_outlined, size: 18),
                  label: const Text('Plik Stanu (JSON)'),
                ),
                if (qrMatrix != null)
                  OutlinedButton.icon(
                    key: const Key('osk_toggle_qr_button'),
                    onPressed: () {
                      setState(() => _showQrCode = !_showQrCode);
                    },
                    icon: const Icon(Icons.qr_code_rounded, size: 18),
                    label: Text(_showQrCode ? 'Ukryj QR' : 'Pokaż Kod QR'),
                  ),
              ],
            ),
            AnimatedSize(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              child: _showQrCode && qrMatrix != null
                  ? Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Center(
                        child: Column(
                          children: <Widget>[
                            InkWell(
                              key: const Key('osk_qr_preview_tap'),
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _openEnlargedQrDialog(qrMatrix),
                              child: OskQrCodeView(
                                key: const Key('osk_qr_code_view'),
                                matrix: qrMatrix,
                                size: 204,
                              ),
                            ),
                            const SizedBox(height: 6),
                            TextButton.icon(
                              key: const Key('osk_qr_enlarge_button'),
                              onPressed: () => _openEnlargedQrDialog(qrMatrix),
                              icon: const Icon(Icons.zoom_in_rounded, size: 18),
                              label: const Text('Powiększ Kod QR'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
          const Divider(height: 28),
          Text(
            'Odbierz stan z drugiego urządzenia',
            style: AppTypography.titleSmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('osk_sync_import_field'),
            controller: _importController,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Wklej kod OSK-SYNC-... lub zawartość pliku stanu',
              errorText: _importError,
              filled: true,
              fillColor: colors.surfaceElevated,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: colors.border),
              ),
            ),
            onChanged: (_) {
              if (_importError != null) {
                setState(() => _importError = null);
              }
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('osk_paste_sync_token_button'),
                onPressed: _isImporting ? null : _pasteFromClipboard,
                icon: const Icon(Icons.content_paste_rounded, size: 18),
                label: const Text('Wklej ze schowka'),
              ),
              FilledButton.icon(
                key: const Key('osk_merge_sync_token_button'),
                onPressed: _isImporting ? null : _importAndMerge,
                icon: _isImporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.merge_type_rounded, size: 18),
                label: const Text('Scal postępy (CRDT)'),
              ),
            ],
          ),
          if (_lastImportResult != null) ...<Widget>[
            const SizedBox(height: 14),
            _buildImportSuccessBanner(colors, _lastImportResult!),
          ],
        ],
      ),
    );
  }

  Widget _buildImportSuccessBanner(
    AppColorExtension colors,
    OskCrossDeviceImportResult result,
  ) {
    return Container(
      key: const Key('osk_sync_import_success_banner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.successSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.success.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.check_circle_rounded, color: colors.success, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Scalono bezstratnie (CRDT Merge-by-Max-Progress)',
                  style: AppTypography.labelLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Moduły: ${result.passedModulesCount}/15 • Slajdy: ${result.completedSlidesCount} • Czas: ${result.totalStudyMinutes} min • Egzaminy: ${result.internalExamAttemptsCount} • Pytania: ${result.answeredQuestionsCount} (Opanowane: ${result.masteredQuestionsCount}, Błędy: ${result.mistakesCount}, Ulubione: ${result.favoritesCount})',
            style: AppTypography.bodySmall.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMode2CloudCard(AppColorExtension colors) {
    return Container(
      key: const Key('osk_sync_mode2_card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: ValueListenableBuilder<OskSyncStatusState>(
        valueListenable: _cloudSyncService.statusNotifier,
        builder: (
          BuildContext context,
          OskSyncStatusState syncState,
          Widget? _,
        ) {
          final OskAuthSession session = _authService.currentSession;
          final String lastSyncText = _formatLastSync(syncState.lastSyncedAt);
          final bool isSyncing = syncState.phase == OskSyncPhase.syncing;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.cloud_sync_rounded, color: colors.secondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tryb 2: Synchronizacja w Chmurze po Kodzie Kursanta OSK',
                      style: AppTypography.titleMedium.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      session.isAuthenticatedB2b2c
                          ? 'Aktywna sesja OSK: ${session.schoolCode ?? session.displayName}'
                          : 'Tryb lokalny B2C (bez logowania)',
                      style: AppTypography.labelLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      syncState.message ??
                          'Automatyczna synchronizacja działa w tle przy starcie aplikacji, po ukończeniu modułu oraz po egzaminie wewnętrznym.',
                      style: AppTypography.bodySmall.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    if (syncState.pendingQueueCount > 0) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        'Kolejka offline do wysłania: ${syncState.pendingQueueCount}',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('osk_cloud_sync_now_button'),
                  onPressed: isSyncing ? null : _triggerCloudSync,
                  icon: isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.sync_rounded),
                  label: Text(
                    '🔄 Synchronizuj teraz (Ostatnia synchronizacja: $lastSyncText)',
                  ),
                ),
              ),
              const Divider(height: 28),
              Text(
                'Bezpieczne parowanie konta kodem jednorazowym (TTL 5 min)',
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Wygeneruj jednorazowy bilet parowania na tym urządzeniu albo wpisz kod z drugiego urządzenia, aby połączyć sesję Firebase.',
                style: AppTypography.bodySmall.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('osk_generate_pairing_ticket_button'),
                  onPressed:
                      _isCreatingTicket ? null : _createCloudPairingTicket,
                  icon: _isCreatingTicket
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.qr_code_rounded, size: 18),
                  label: Text(
                    _isCreatingTicket
                        ? 'Tworzenie biletu parowania...'
                        : 'Wygeneruj jednorazowy kod parowania (5 min)',
                  ),
                ),
              ),
              if (_cloudPairingTicket != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.primary),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Kod parowania (ważny ${_cloudPairingTicket!.ttlSeconds ~/ 60} min):',
                        style: AppTypography.labelSmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        _cloudPairingTicket!.pairingCode,
                        key: const Key('osk_cloud_pairing_code_text'),
                        style: AppTypography.titleMedium.copyWith(
                          color: colors.primary,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                key: const Key('osk_redeem_pairing_code_field'),
                controller: _pairingCodeController,
                decoration: InputDecoration(
                  hintText: 'Wpisz kod parowania z drugiego urządzenia',
                  errorText: _pairingError,
                  filled: true,
                  fillColor: colors.surfaceElevated,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  isDense: true,
                ),
                onChanged: (_) {
                  if (_pairingError != null) {
                    setState(() => _pairingError = null);
                  }
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  key: const Key('osk_redeem_pairing_code_button'),
                  onPressed:
                      _isRedeemingPairing ? null : _redeemCloudPairingCode,
                  icon: _isRedeemingPairing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.link_rounded, size: 18),
                  label: Text(
                    _isRedeemingPairing
                        ? 'Łączenie konta...'
                        : 'Połącz urządzenie kodem',
                  ),
                ),
              ),
              if (_pairingSuccessMessage != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  key: const Key('osk_cloud_pairing_success_banner'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.successSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colors.success.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    _pairingSuccessMessage!,
                    style: AppTypography.bodySmall.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Kiedy działa automatyczna synchronizacja?',
                style: AppTypography.titleSmall.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              _AutoSyncTriggerRow(
                icon: Icons.play_circle_outline_rounded,
                text: 'Przy każdym starcie aplikacji na telefonie i laptopie',
                colors: colors,
              ),
              const SizedBox(height: 6),
              _AutoSyncTriggerRow(
                icon: Icons.check_circle_outline_rounded,
                text: 'Natychmiast po zaliczeniu modułu wykładowego (1–15)',
                colors: colors,
              ),
              const SizedBox(height: 6),
              _AutoSyncTriggerRow(
                icon: Icons.verified_outlined,
                text: 'Po zakończeniu oficjalnego egzaminu wewnętrznego OSK',
                colors: colors,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppColorExtension colors;

  const _SummaryPill({
    required this.icon,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: colors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AutoSyncTriggerRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final AppColorExtension colors;

  const _AutoSyncTriggerRow({
    required this.icon,
    required this.text,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: colors.success),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
