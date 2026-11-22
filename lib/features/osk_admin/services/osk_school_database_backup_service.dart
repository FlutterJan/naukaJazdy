import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nauka_jazdy/core/platform/platform_env.dart';
import 'package:nauka_jazdy/core/platform/platform_io.dart';
import 'package:nauka_jazdy/core/services/app_logger.dart';
import 'package:nauka_jazdy/core/services/backup_service.dart';
import 'package:nauka_jazdy/features/osk/data/kiosk_exam_registry_store.dart';
import 'package:nauka_jazdy/features/osk/models/osk_school_branding_model.dart';
import 'package:nauka_jazdy/features/osk/services/osk_driving_schedule_booking_service.dart';
import 'package:nauka_jazdy/features/osk/services/osk_school_announcements_service.dart';
import 'package:nauka_jazdy/features/osk_admin/presentation/views/osk_admin_course_groups_view.dart';
import 'package:nauka_jazdy/features/osk_admin/services/osk_admin_state_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider udostępniający singleton [OskSchoolDatabaseBackupService].
final oskSchoolDatabaseBackupServiceProvider =
    Provider<OskSchoolDatabaseBackupService>(
  (Ref ref) => OskSchoolDatabaseBackupService.instance,
);

/// Tryb odtwarzania pełnej bazy danych szkoły jazdy z pliku `.oskbackup`.
enum OskBackupRestoreMode {
  /// Pełne zastąpienie obecnej bazy szkoły danymi z kopii zapasowej.
  replace,

  /// Bezstratne scalenie obecnej bazy z kopią zapasową (np. przenoszenie między laptopami OSK).
  merge,
}

/// Kody błędów walidacji pliku kopii zapasowej szkoły jazdy (`.oskbackup`).
enum OskSchoolBackupValidationErrorCode {
  invalidJson,
  invalidStructure,
  unsupportedVersion,
  invalidChecksum,
}

/// Wyjątek zgłaszany przy nieudanej weryfikacji struktury lub sumy kontrolnej SHA-256.
class OskSchoolBackupValidationException implements Exception {
  final OskSchoolBackupValidationErrorCode code;
  final String message;
  final int? foundVersion;

  const OskSchoolBackupValidationException({
    required this.code,
    required this.message,
    this.foundVersion,
  });

  @override
  String toString() => message;
}

/// Zdekodowany i zweryfikowany pakiet kompletnej bazy szkoły jazdy OSK.
@immutable
class OskSchoolDatabaseBackupPackage {
  static const String currentFormat = 'OSK_SCHOOL_DATABASE_BACKUP';
  static const int currentVersion = 1;

  final String format;
  final int version;
  final DateTime exportedAt;
  final String checksumSha256;
  final OskSchoolBrandingModel schoolBranding;
  final OskAdminSchoolProfile schoolProfile;
  final List<OskAdminStudentRecord> students;
  final List<String> generatedVoucherCodes;
  final List<OskAdminVoucherRecord> voucherRecords;
  final List<OskCourseGroupModel> courseGroups;
  final List<OskInstructorScheduleSlot> scheduleSlots;
  final List<OskSchoolAnnouncement> announcements;
  final List<KioskExamRecord> internalExamProtocols;

  const OskSchoolDatabaseBackupPackage({
    this.format = currentFormat,
    this.version = currentVersion,
    required this.exportedAt,
    required this.checksumSha256,
    required this.schoolBranding,
    required this.schoolProfile,
    required this.students,
    required this.generatedVoucherCodes,
    required this.voucherRecords,
    required this.courseGroups,
    required this.scheduleSlots,
    required this.announcements,
    required this.internalExamProtocols,
  });
}

/// Wynik eksportu kopii zapasowej bazy szkoły jazdy (`.oskbackup`).
@immutable
class OskSchoolDatabaseBackupExportResult {
  final String fileName;
  final String? filePath;
  final String jsonContent;
  final String checksumSha256;
  final DateTime exportedAt;
  final ShareResultStatus shareStatus;
  final int studentsCount;
  final int vouchersCount;
  final int groupsCount;
  final int scheduleSlotsCount;
  final int announcementsCount;
  final int protocolsCount;

  const OskSchoolDatabaseBackupExportResult({
    required this.fileName,
    required this.filePath,
    required this.jsonContent,
    required this.checksumSha256,
    required this.exportedAt,
    required this.shareStatus,
    required this.studentsCount,
    required this.vouchersCount,
    required this.groupsCount,
    required this.scheduleSlotsCount,
    required this.announcementsCount,
    required this.protocolsCount,
  });
}

/// Podsumowanie przywrócenia lub scalenia bazy szkoły jazdy z kopii zapasowej.
@immutable
class OskSchoolDatabaseBackupRestoreResult {
  final OskBackupRestoreMode mode;
  final String schoolName;
  final String schoolCode;
  final DateTime exportedAt;
  final String checksumSha256;
  final int studentsCount;
  final int vouchersCount;
  final int groupsCount;
  final int scheduleSlotsCount;
  final int announcementsCount;
  final int protocolsCount;

  const OskSchoolDatabaseBackupRestoreResult({
    required this.mode,
    required this.schoolName,
    required this.schoolCode,
    required this.exportedAt,
    required this.checksumSha256,
    required this.studentsCount,
    required this.vouchersCount,
    required this.groupsCount,
    required this.scheduleSlotsCount,
    required this.announcementsCount,
    required this.protocolsCount,
  });
}

/// Abstrakcja operacji systemowych (zapis/udostępnianie pliku `.oskbackup`, wybór pliku, schowek),
/// umożliwiająca w pełni deterministyczne testy jednostkowe i wieloplatformowe działanie (Web + IO).
abstract class OskBackupPlatformGateway {
  Future<String> writeBackupFile({
    required String fileName,
    required String jsonContent,
  });

  Future<ShareResultStatus> shareBackupFile({
    required String filePath,
    required String fileName,
    required String subject,
    Rect? sharePositionOrigin,
  });

  Future<String?> pickBackupFileContent();

  Future<void> writeClipboardText(String text);

  Future<String?> readClipboardText();
}

/// Produkcyjna implementacja [OskBackupPlatformGateway] działająca na Flutter Web,
/// iOS, Android oraz desktopach (macOS / Windows / Linux).
class PluginOskBackupPlatformGateway implements OskBackupPlatformGateway {
  const PluginOskBackupPlatformGateway();

  static final Map<String, Uint8List> _webMemoryBackups = <String, Uint8List>{};

  @override
  Future<String> writeBackupFile({
    required String fileName,
    required String jsonContent,
  }) async {
    if (PlatformEnv.isWeb) {
      _webMemoryBackups[fileName] = Uint8List.fromList(utf8.encode(jsonContent));
      return 'web-memory://$fileName';
    }
    final Directory tempDir = await getApplicationCacheOrTempDirectory();
    final File outFile = File('${tempDir.path}/$fileName');
    await outFile.writeAsString(jsonContent, flush: true);
    return outFile.path;
  }

  @override
  Future<ShareResultStatus> shareBackupFile({
    required String filePath,
    required String fileName,
    required String subject,
    Rect? sharePositionOrigin,
  }) async {
    final XFile xFile;
    if (PlatformEnv.isWeb || filePath.startsWith('web-memory://')) {
      final Uint8List bytes =
          _webMemoryBackups.remove(fileName) ?? Uint8List(0);
      xFile = XFile.fromData(
        bytes,
        mimeType: 'application/json',
        name: fileName,
      );
    } else {
      xFile = XFile(
        filePath,
        mimeType: 'application/json',
        name: fileName,
      );
    }

    final ShareResult result = await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[xFile],
        subject: subject,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status;
  }

  @override
  Future<String?> pickBackupFileContent() async {
    final FilePickerResult? picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['oskbackup', 'json'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) {
      return null;
    }

    final PlatformFile file = picked.files.first;
    final Uint8List? bytes = file.bytes;
    if (bytes != null && bytes.isNotEmpty) {
      try {
        return utf8.decode(bytes);
      } on FormatException {
        throw const OskSchoolBackupValidationException(
          code: OskSchoolBackupValidationErrorCode.invalidJson,
          message:
              'Nieprawidłowy format pliku kopii zapasowej OSK (.oskbackup / JSON).',
        );
      }
    }

    final String? path = file.path;
    if (!PlatformEnv.isWeb && path != null && path.isNotEmpty) {
      try {
        return await File(path).readAsString();
      } on FormatException {
        throw const OskSchoolBackupValidationException(
          code: OskSchoolBackupValidationErrorCode.invalidJson,
          message:
              'Nieprawidłowy format pliku kopii zapasowej OSK (.oskbackup / JSON).',
        );
      }
    }

    return null;
  }

  @override
  Future<void> writeClipboardText(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Future<String?> readClipboardText() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    return data?.text;
  }
}

/// Serwis tworzenia, weryfikacji integralności SHA-256 i odtwarzania kompletnej
/// bazy danych Szkoły Jazdy (`.oskbackup`) w trybie offline.
class OskSchoolDatabaseBackupService {
  static const String prefsGroupsKey = 'osk_admin_course_groups_v1';

  static final OskSchoolDatabaseBackupService instance =
      OskSchoolDatabaseBackupService._();

  OskSchoolDatabaseBackupService._();

  /// Konstruktor do izolowanych testów jednostkowych z własnym gatewayem i prefs.
  @visibleForTesting
  OskSchoolDatabaseBackupService.forTesting({
    OskBackupPlatformGateway? platformGateway,
  }) : _platformGateway = platformGateway ?? const PluginOskBackupPlatformGateway();

  OskBackupPlatformGateway _platformGateway =
      const PluginOskBackupPlatformGateway();

  @visibleForTesting
  set platformGateway(OskBackupPlatformGateway gateway) {
    _platformGateway = gateway;
  }

  /// Wylicza deterministyczną sumę kontrolną SHA-256 z kanonicznej reprezentacji ładunku `payload`.
  static String computePayloadChecksum(Map<String, Object?> payload) {
    final String canonical = jsonEncode(payload);
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  /// Konwertuje profil szkoły z Panelu OSK do modelu brandingu White-Label.
  static OskSchoolBrandingModel brandingFromSchoolProfile(
    OskAdminSchoolProfile profile, {
    OskSchoolBrandingModel? existingBranding,
  }) {
    final String cleanCode = profile.schoolCode.trim().isEmpty
        ? 'OSK'
        : profile.schoolCode.trim();
    return OskSchoolBrandingModel(
      schoolId: cleanCode,
      schoolName: profile.schoolName,
      city: profile.city,
      oskRegistryNumber: profile.registryNumber,
      phoneNumber: existingBranding?.phoneNumber ?? '',
      email: existingBranding?.email ?? '',
      websiteUrl: existingBranding?.websiteUrl ?? '',
      address: profile.address,
      leadInstructorName: profile.leadInstructorName,
      accentColorHex: profile.accentColorHex,
      logoInitials: existingBranding?.logoInitials ?? '',
      logoUrl: existingBranding?.logoUrl,
      googleMapsReviewUrl: existingBranding?.googleMapsReviewUrl ?? '',
      referralBonusText: existingBranding?.referralBonusText ?? '',
    );
  }

  /// Buduje kompletny obiekt kopii zapasowej szkoły jazdy z wyliczoną sumą SHA-256.
  Future<OskSchoolDatabaseBackupPackage> buildBackupPackage({
    required OskAdminState adminState,
    List<OskCourseGroupModel>? courseGroups,
    List<OskSchoolAnnouncement>? announcements,
    List<KioskExamRecord>? internalExamProtocols,
    OskSchoolBrandingModel? schoolBranding,
    SharedPreferences? prefs,
    DateTime? exportedAt,
  }) async {
    final SharedPreferences resolvedPrefs =
        prefs ?? await SharedPreferences.getInstance();
    final DateTime timestamp = (exportedAt ?? DateTime.now()).toUtc();

    final OskSchoolBrandingModel resolvedBranding = schoolBranding ??
        brandingFromSchoolProfile(
          adminState.school,
          existingBranding: OskSchoolBrandingRegistry.instance.resolveBranding(
            schoolId: adminState.school.schoolCode,
          ),
        );

    final List<OskCourseGroupModel> resolvedGroups = courseGroups ??
        _loadPersistedGroups(resolvedPrefs) ??
        OskCourseGroupScheduleGenerator.buildDefaultGroupsFromStudents(
          students: adminState.students,
          school: adminState.school,
        );

    final List<OskSchoolAnnouncement> resolvedAnnouncements = announcements ??
        OskSchoolAnnouncementsService.instance.announcements;

    final List<KioskExamRecord> resolvedProtocols = internalExamProtocols ??
        await KioskExamRegistryStore.loadRecords(prefs: resolvedPrefs);

    final Map<String, Object?> payload = _buildPayloadMap(
      schoolBranding: resolvedBranding,
      schoolProfile: adminState.school,
      students: adminState.students,
      generatedVoucherCodes: adminState.generatedVoucherCodes,
      voucherRecords: adminState.voucherRecords,
      courseGroups: resolvedGroups,
      scheduleSlots: adminState.scheduleSlots,
      announcements: resolvedAnnouncements,
      internalExamProtocols: resolvedProtocols,
    );

    final String checksum = computePayloadChecksum(payload);

    return OskSchoolDatabaseBackupPackage(
      exportedAt: timestamp,
      checksumSha256: checksum,
      schoolBranding: resolvedBranding,
      schoolProfile: adminState.school,
      students: List<OskAdminStudentRecord>.unmodifiable(adminState.students),
      generatedVoucherCodes:
          List<String>.unmodifiable(adminState.generatedVoucherCodes),
      voucherRecords:
          List<OskAdminVoucherRecord>.unmodifiable(adminState.voucherRecords),
      courseGroups: List<OskCourseGroupModel>.unmodifiable(resolvedGroups),
      scheduleSlots:
          List<OskInstructorScheduleSlot>.unmodifiable(adminState.scheduleSlots),
      announcements:
          List<OskSchoolAnnouncement>.unmodifiable(resolvedAnnouncements),
      internalExamProtocols:
          List<KioskExamRecord>.unmodifiable(resolvedProtocols),
    );
  }

  /// Koduje pakiet kopii zapasowej do sformatowanego ciągu JSON z sumą SHA-256.
  String encodeBackupPackage(OskSchoolDatabaseBackupPackage package) {
    final Map<String, Object?> payload = _buildPayloadMap(
      schoolBranding: package.schoolBranding,
      schoolProfile: package.schoolProfile,
      students: package.students,
      generatedVoucherCodes: package.generatedVoucherCodes,
      voucherRecords: package.voucherRecords,
      courseGroups: package.courseGroups,
      scheduleSlots: package.scheduleSlots,
      announcements: package.announcements,
      internalExamProtocols: package.internalExamProtocols,
    );
    final String checksum = computePayloadChecksum(payload);
    final Map<String, Object?> root = <String, Object?>{
      'format': package.format,
      'version': package.version,
      'exportedAt': package.exportedAt.toUtc().toIso8601String(),
      'checksumSha256': checksum,
      'payload': payload,
    };
    return const JsonEncoder.withIndent('  ').convert(root);
  }

  /// Parsuje i kryptograficznie weryfikuje plik JSON kopii zapasowej szkoły jazdy.
  /// Rzuca [OskSchoolBackupValidationException], jeśli struktura lub suma SHA-256 się nie zgadza.
  OskSchoolDatabaseBackupPackage parseAndVerifyBackupJson(String rawJson) {
    final String trimmed = rawJson.trim();
    if (trimmed.isEmpty) {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidJson,
        message: 'Plik kopii zapasowej szkoły jazdy jest pusty.',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidJson,
        message: 'Nieprawidłowy format JSON w pliku kopii zapasowej OSK.',
      );
    }

    if (decoded is! Map<Object?, Object?>) {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidStructure,
        message: 'Główny element kopii zapasowej musi być obiektem JSON.',
      );
    }

    final Map<String, Object?> root = _castStringMap(decoded);
    final Object? formatRaw = root['format'];
    if (formatRaw != OskSchoolDatabaseBackupPackage.currentFormat) {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidStructure,
        message:
            'Wybrany plik nie jest prawidłową kopią zapasową bazy szkoły OSK (.oskbackup).',
      );
    }

    final Object? versionRaw = root['version'];
    if (versionRaw is! num) {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidStructure,
        message: 'Brak numeru wersji schematu w kopii zapasowej OSK.',
      );
    }
    final int version = versionRaw.toInt();
    if (version != OskSchoolDatabaseBackupPackage.currentVersion) {
      throw OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.unsupportedVersion,
        foundVersion: version,
        message: 'Nieobsługiwana wersja kopii zapasowej OSK: v$version.',
      );
    }

    final String checksum = (root['checksumSha256'] as String?)?.trim() ?? '';
    final Object? payloadRaw = root['payload'];
    if (checksum.isEmpty || payloadRaw is! Map<Object?, Object?>) {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidStructure,
        message: 'Brak sekcji danych lub sumy kontrolnej SHA-256 w archiwum.',
      );
    }

    final Map<String, Object?> payload = _castStringMap(payloadRaw);
    final String expectedChecksum = computePayloadChecksum(payload);
    if (checksum.toLowerCase() != expectedChecksum.toLowerCase()) {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidChecksum,
        message:
            'Błąd integralności SHA-256: plik kopii zapasowej został zmodyfikowany lub uszkodzony.',
      );
    }

    final DateTime exportedAt =
        DateTime.tryParse((root['exportedAt'] as String?) ?? '') ??
            DateTime.now().toUtc();

    final Object? brandingRaw = payload['schoolBranding'];
    final Object? profileRaw = payload['schoolProfile'];
    if (brandingRaw is! Map<Object?, Object?> ||
        profileRaw is! Map<Object?, Object?>) {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidStructure,
        message: 'Brak danych identyfikacyjnych szkoły w kopii zapasowej.',
      );
    }

    final OskSchoolBrandingModel schoolBranding =
        OskSchoolBrandingModel.fromJson(_castStringMap(brandingRaw));
    final OskAdminSchoolProfile schoolProfile =
        _schoolProfileFromJson(_castStringMap(profileRaw));

    final List<OskAdminStudentRecord> students = _parseList(
      payload['students'],
      (Map<String, Object?> m) => _studentFromJson(m),
    );
    final List<String> generatedCodes = _parseStringList(
      payload['generatedVoucherCodes'],
    );
    final List<OskAdminVoucherRecord> voucherRecords = _parseList(
      payload['voucherRecords'],
      (Map<String, Object?> m) => _voucherRecordFromJson(m),
    );
    final List<OskCourseGroupModel> courseGroups = _parseList(
      payload['courseGroups'],
      (Map<String, Object?> m) => _courseGroupFromJson(m),
    );
    final List<OskInstructorScheduleSlot> scheduleSlots = _parseList(
      payload['scheduleSlots'],
      (Map<String, Object?> m) => _scheduleSlotFromJson(m),
    );
    final List<OskSchoolAnnouncement> announcements = _parseList(
      payload['announcements'],
      (Map<String, Object?> m) => OskSchoolAnnouncement.fromJson(m),
    );
    final List<KioskExamRecord> internalExamProtocols = _parseList(
      payload['internalExamProtocols'],
      (Map<String, Object?> m) => KioskExamRecord.fromJson(m),
    );

    return OskSchoolDatabaseBackupPackage(
      format: OskSchoolDatabaseBackupPackage.currentFormat,
      version: version,
      exportedAt: exportedAt,
      checksumSha256: checksum,
      schoolBranding: schoolBranding,
      schoolProfile: schoolProfile,
      students: students,
      generatedVoucherCodes: generatedCodes,
      voucherRecords: voucherRecords,
      courseGroups: courseGroups,
      scheduleSlots: scheduleSlots,
      announcements: announcements,
      internalExamProtocols: internalExamProtocols,
    );
  }

  /// Eksportuje kompletną bazę szkoły jazdy do pliku `.oskbackup` (Web + Mobile + Desktop)
  /// i opcjonalnie kopiuje JSON do schowka.
  Future<OskSchoolDatabaseBackupExportResult> exportAndShareSchoolBackup({
    required OskAdminState adminState,
    List<OskCourseGroupModel>? courseGroups,
    List<OskSchoolAnnouncement>? announcements,
    List<KioskExamRecord>? internalExamProtocols,
    OskSchoolBrandingModel? schoolBranding,
    SharedPreferences? prefs,
    bool copyToClipboard = true,
    bool triggerShare = true,
    Rect? sharePositionOrigin,
  }) async {
    final OskSchoolDatabaseBackupPackage package = await buildBackupPackage(
      adminState: adminState,
      courseGroups: courseGroups,
      announcements: announcements,
      internalExamProtocols: internalExamProtocols,
      schoolBranding: schoolBranding,
      prefs: prefs,
    );
    final String jsonContent = encodeBackupPackage(package);
    final String sanitizedSchool = adminState.school.schoolCode
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_-]'), '_');
    final String dateTag =
        package.exportedAt.toIso8601String().split('T').first;
    final String fileName = 'baza_${sanitizedSchool}_$dateTag.oskbackup';

    if (copyToClipboard) {
      await _platformGateway.writeClipboardText(jsonContent);
    }

    String? filePath;
    ShareResultStatus shareStatus = ShareResultStatus.unavailable;
    if (triggerShare) {
      filePath = await _platformGateway.writeBackupFile(
        fileName: fileName,
        jsonContent: jsonContent,
      );
      shareStatus = await _platformGateway.shareBackupFile(
        filePath: filePath,
        fileName: fileName,
        subject: 'Kopia zapasowa OSK (${adminState.school.schoolName})',
        sharePositionOrigin: sharePositionOrigin,
      );
    }

    AppLogger.instance.info(
      'OskSchoolDatabaseBackupService',
      'Wyeksportowano kopię zapasową bazy OSK: $fileName '
      '(kursanci=${package.students.length}, kody=${package.voucherRecords.length}, '
      'protokoły=${package.internalExamProtocols.length}, sha256=${package.checksumSha256.substring(0, 8)})',
    );

    return OskSchoolDatabaseBackupExportResult(
      fileName: fileName,
      filePath: filePath,
      jsonContent: jsonContent,
      checksumSha256: package.checksumSha256,
      exportedAt: package.exportedAt,
      shareStatus: shareStatus,
      studentsCount: package.students.length,
      vouchersCount: package.voucherRecords.length,
      groupsCount: package.courseGroups.length,
      scheduleSlotsCount: package.scheduleSlots.length,
      announcementsCount: package.announcements.length,
      protocolsCount: package.internalExamProtocols.length,
    );
  }

  /// Weryfikuje JSON z ciągu tekstowego i odtwarza lub scala bazę szkoły jazdy.
  Future<OskSchoolDatabaseBackupRestoreResult> importFromJsonString({
    required String rawJson,
    required OskAdminState currentAdminState,
    required OskBackupRestoreMode mode,
    OskInstructorAuthController? adminController,
    OskSchoolAnnouncementsService? announcementsService,
    OskSchoolBrandingRegistry? brandingRegistry,
    SharedPreferences? prefs,
  }) async {
    final OskSchoolDatabaseBackupPackage package =
        parseAndVerifyBackupJson(rawJson);

    return restoreVerifiedPackage(
      package: package,
      currentAdminState: currentAdminState,
      mode: mode,
      adminController: adminController,
      announcementsService: announcementsService,
      brandingRegistry: brandingRegistry,
      prefs: prefs,
    );
  }

  /// Wybiera plik `.oskbackup` / `.json` z urządzenia lub przeglądarki i odtwarza bazę.
  /// Zwraca `null`, jeśli użytkownik anulował wybór pliku.
  Future<OskSchoolDatabaseBackupRestoreResult?> importFromPickedFile({
    required OskAdminState currentAdminState,
    required OskBackupRestoreMode mode,
    OskInstructorAuthController? adminController,
    OskSchoolAnnouncementsService? announcementsService,
    OskSchoolBrandingRegistry? brandingRegistry,
    SharedPreferences? prefs,
  }) async {
    final String? content = await _platformGateway.pickBackupFileContent();
    if (content == null || content.trim().isEmpty) {
      return null;
    }
    return importFromJsonString(
      rawJson: content,
      currentAdminState: currentAdminState,
      mode: mode,
      adminController: adminController,
      announcementsService: announcementsService,
      brandingRegistry: brandingRegistry,
      prefs: prefs,
    );
  }

  /// Odczytuje JSON kopii zapasowej ze schowka systemowego i odtwarza bazę.
  Future<OskSchoolDatabaseBackupRestoreResult?> importFromClipboard({
    required OskAdminState currentAdminState,
    required OskBackupRestoreMode mode,
    OskInstructorAuthController? adminController,
    OskSchoolAnnouncementsService? announcementsService,
    OskSchoolBrandingRegistry? brandingRegistry,
    SharedPreferences? prefs,
  }) async {
    final String? content = await _platformGateway.readClipboardText();
    if (content == null || content.trim().isEmpty) {
      throw const OskSchoolBackupValidationException(
        code: OskSchoolBackupValidationErrorCode.invalidJson,
        message: 'Schowek jest pusty — skopiuj zawartość pliku .oskbackup.',
      );
    }
    return importFromJsonString(
      rawJson: content,
      currentAdminState: currentAdminState,
      mode: mode,
      adminController: adminController,
      announcementsService: announcementsService,
      brandingRegistry: brandingRegistry,
      prefs: prefs,
    );
  }

  /// Stosuje zweryfikowany pakiet kopii zapasowej w trybie [OskBackupRestoreMode.replace]
  /// lub [OskBackupRestoreMode.merge] do wszystkich podsystemów szkoły jazdy.
  Future<OskSchoolDatabaseBackupRestoreResult> restoreVerifiedPackage({
    required OskSchoolDatabaseBackupPackage package,
    required OskAdminState currentAdminState,
    required OskBackupRestoreMode mode,
    OskInstructorAuthController? adminController,
    OskSchoolAnnouncementsService? announcementsService,
    OskSchoolBrandingRegistry? brandingRegistry,
    SharedPreferences? prefs,
  }) async {
    final SharedPreferences resolvedPrefs =
        prefs ?? await SharedPreferences.getInstance();
    final OskSchoolAnnouncementsService resolvedAnnouncementsService =
        announcementsService ?? OskSchoolAnnouncementsService.instance;
    final OskSchoolBrandingRegistry resolvedBrandingRegistry =
        brandingRegistry ?? OskSchoolBrandingRegistry.instance;

    final List<OskAdminStudentRecord> finalStudents;
    final List<OskAdminVoucherRecord> finalVoucherRecords;
    final List<String> finalGeneratedCodes;
    final List<OskCourseGroupModel> finalGroups;
    final List<OskInstructorScheduleSlot> finalScheduleSlots;
    final List<OskSchoolAnnouncement> finalAnnouncements;
    final List<KioskExamRecord> finalProtocols;
    final OskAdminSchoolProfile finalProfile;
    final OskSchoolBrandingModel finalBranding;

    if (mode == OskBackupRestoreMode.replace) {
      finalProfile = package.schoolProfile;
      finalBranding = package.schoolBranding;
      finalStudents = package.students;
      finalVoucherRecords = package.voucherRecords;
      finalGeneratedCodes = package.generatedVoucherCodes;
      finalGroups = package.courseGroups;
      finalScheduleSlots = package.scheduleSlots;
      finalAnnouncements = package.announcements;
      finalProtocols = package.internalExamProtocols;
    } else {
      finalProfile = package.schoolProfile;
      finalBranding = package.schoolBranding;
      finalStudents = _mergeStudents(
        currentAdminState.students,
        package.students,
      );
      finalVoucherRecords = _mergeVouchers(
        currentAdminState.voucherRecords,
        package.voucherRecords,
      );
      finalGeneratedCodes = <String>{
        ...currentAdminState.generatedVoucherCodes,
        ...package.generatedVoucherCodes,
        ...finalVoucherRecords.map((OskAdminVoucherRecord v) => v.code),
      }.toList(growable: false);

      final List<OskCourseGroupModel> currentGroups =
          _loadPersistedGroups(resolvedPrefs) ?? const <OskCourseGroupModel>[];
      finalGroups = _mergeCourseGroups(currentGroups, package.courseGroups);

      finalScheduleSlots = _mergeScheduleSlots(
        currentAdminState.scheduleSlots,
        package.scheduleSlots,
      );

      finalAnnouncements = _mergeAnnouncements(
        resolvedAnnouncementsService.announcements,
        package.announcements,
      );

      final List<KioskExamRecord> currentProtocols =
          await KioskExamRegistryStore.loadRecords(prefs: resolvedPrefs);
      finalProtocols = _mergeProtocols(
        currentProtocols,
        package.internalExamProtocols,
      );
    }

    // 1. Zapisz branding White-Label do rejestru szkoły
    await resolvedBrandingRegistry.saveCustomBranding(
      finalBranding,
      prefs: resolvedPrefs,
    );

    // 2. Zapisz grupy kursowe do SharedPreferences
    await resolvedPrefs.setString(
      prefsGroupsKey,
      jsonEncode(
        finalGroups.map(_courseGroupToJson).toList(growable: false),
      ),
    );

    // 3. Zapisz ogłoszenia szkoły
    await resolvedAnnouncementsService.replaceAnnouncements(finalAnnouncements);

    // 4. Zapisz kompletne archiwum protokołów egzaminów wewnętrznych
    await KioskExamRegistryStore.saveRecords(
      finalProtocols,
      prefs: resolvedPrefs,
    );

    // 5. Zaktualizuj stan Panelu Administracyjnego OSK (jeśli przekazano kontroler)
    final String modeLabel =
        mode == OskBackupRestoreMode.merge ? 'Scalono' : 'Przywrócono';
    adminController?.applyRestoredBackupState(
      school: finalProfile,
      students: finalStudents,
      generatedVoucherCodes: finalGeneratedCodes,
      voucherRecords: finalVoucherRecords,
      scheduleSlots: finalScheduleSlots,
      statusFeedback:
          '$modeLabel bazę ${finalProfile.schoolName}: ${finalStudents.length} kursantów, '
          '${finalVoucherRecords.length} kodów, ${finalProtocols.length} protokołów.',
    );

    return OskSchoolDatabaseBackupRestoreResult(
      mode: mode,
      schoolName: finalProfile.schoolName,
      schoolCode: finalProfile.schoolCode,
      exportedAt: package.exportedAt,
      checksumSha256: package.checksumSha256,
      studentsCount: finalStudents.length,
      vouchersCount: finalVoucherRecords.length,
      groupsCount: finalGroups.length,
      scheduleSlotsCount: finalScheduleSlots.length,
      announcementsCount: finalAnnouncements.length,
      protocolsCount: finalProtocols.length,
    );
  }

  // ---------------------------------------------------------------------------
  // Bezstratne scalanie (Merge) przy przenoszeniu między laptopami biura OSK
  // ---------------------------------------------------------------------------

  List<OskAdminStudentRecord> _mergeStudents(
    List<OskAdminStudentRecord> current,
    List<OskAdminStudentRecord> incoming,
  ) {
    final Map<String, OskAdminStudentRecord> byKey =
        <String, OskAdminStudentRecord>{};
    String keyOf(OskAdminStudentRecord s) {
      final String pkk = s.pkkNumber.trim();
      return pkk.isNotEmpty ? 'pkk:$pkk' : 'id:${s.id}';
    }

    for (final OskAdminStudentRecord s in current) {
      byKey[keyOf(s)] = s;
    }

    for (final OskAdminStudentRecord s in incoming) {
      final String key = keyOf(s);
      final OskAdminStudentRecord? existing = byKey[key];
      if (existing == null) {
        byKey[key] = s;
      } else {
        final int? mergedScore;
        if (existing.internalExamScore != null && s.internalExamScore != null) {
          mergedScore = existing.internalExamScore! >= s.internalExamScore!
              ? existing.internalExamScore
              : s.internalExamScore;
        } else {
          mergedScore = existing.internalExamScore ?? s.internalExamScore;
        }
        byKey[key] = existing.copyWith(
          completedModules: existing.completedModules >= s.completedModules
              ? existing.completedModules
              : s.completedModules,
          studyHoursCompleted:
              existing.studyHoursCompleted >= s.studyHoursCompleted
                  ? existing.studyHoursCompleted
                  : s.studyHoursCompleted,
          internalExamScore: mergedScore,
          internalExamAttempts:
              existing.internalExamAttempts >= s.internalExamAttempts
                  ? existing.internalExamAttempts
                  : s.internalExamAttempts,
          practicalDrivesApproved:
              existing.practicalDrivesApproved || s.practicalDrivesApproved,
          practicalHoursCompleted:
              existing.practicalHoursCompleted >= s.practicalHoursCompleted
                  ? existing.practicalHoursCompleted
                  : s.practicalHoursCompleted,
          internalExamUnlocked:
              existing.internalExamUnlocked || s.internalExamUnlocked,
        );
      }
    }
    return byKey.values.toList(growable: false);
  }

  List<OskAdminVoucherRecord> _mergeVouchers(
    List<OskAdminVoucherRecord> current,
    List<OskAdminVoucherRecord> incoming,
  ) {
    final Map<String, OskAdminVoucherRecord> byCode =
        <String, OskAdminVoucherRecord>{};
    for (final OskAdminVoucherRecord v in current) {
      byCode[v.code] = v;
    }
    for (final OskAdminVoucherRecord v in incoming) {
      final OskAdminVoucherRecord? existing = byCode[v.code];
      if (existing == null) {
        byCode[v.code] = v;
      } else if (existing.status == OskAdminVoucherStatus.free &&
          v.status != OskAdminVoucherStatus.free) {
        byCode[v.code] = v;
      }
    }
    return byCode.values.toList(growable: false);
  }

  List<OskCourseGroupModel> _mergeCourseGroups(
    List<OskCourseGroupModel> current,
    List<OskCourseGroupModel> incoming,
  ) {
    final Map<String, OskCourseGroupModel> byId =
        <String, OskCourseGroupModel>{};
    for (final OskCourseGroupModel g in current) {
      byId[g.groupId] = g;
    }
    for (final OskCourseGroupModel g in incoming) {
      final OskCourseGroupModel? existing = byId[g.groupId];
      if (existing == null) {
        byId[g.groupId] = g;
      } else {
        final Set<String> mergedStudents = <String>{
          ...existing.studentIds,
          ...g.studentIds,
        };
        byId[g.groupId] = existing.copyWith(
          studentIds: mergedStudents.toList(growable: false),
          scheduleSessions: g.scheduleSessions.length >=
                  existing.scheduleSessions.length
              ? g.scheduleSessions
              : existing.scheduleSessions,
        );
      }
    }
    return byId.values.toList(growable: false);
  }

  List<OskInstructorScheduleSlot> _mergeScheduleSlots(
    List<OskInstructorScheduleSlot> current,
    List<OskInstructorScheduleSlot> incoming,
  ) {
    final Map<String, OskInstructorScheduleSlot> byKey =
        <String, OskInstructorScheduleSlot>{};
    for (final OskInstructorScheduleSlot slot in current) {
      byKey[slot.uniqueSlotKey] = slot;
    }
    for (final OskInstructorScheduleSlot slot in incoming) {
      final OskInstructorScheduleSlot? existing = byKey[slot.uniqueSlotKey];
      if (existing == null) {
        byKey[slot.uniqueSlotKey] = slot;
      } else if (slot.status.index > existing.status.index) {
        byKey[slot.uniqueSlotKey] = slot;
      }
    }
    final List<OskInstructorScheduleSlot> result = byKey.values.toList()
      ..sort(
        (OskInstructorScheduleSlot a, OskInstructorScheduleSlot b) =>
            a.startDateTime.compareTo(b.startDateTime),
      );
    return result;
  }

  List<OskSchoolAnnouncement> _mergeAnnouncements(
    List<OskSchoolAnnouncement> current,
    List<OskSchoolAnnouncement> incoming,
  ) {
    final Map<String, OskSchoolAnnouncement> byId =
        <String, OskSchoolAnnouncement>{};
    for (final OskSchoolAnnouncement a in current) {
      byId[a.id] = a;
    }
    for (final OskSchoolAnnouncement a in incoming) {
      final OskSchoolAnnouncement? existing = byId[a.id];
      if (existing == null) {
        byId[a.id] = a;
      } else {
        final List<String> mergedAck = <String>{
          ...existing.acknowledgedByStudentIds,
          ...a.acknowledgedByStudentIds,
        }.toList(growable: false);
        byId[a.id] = existing.copyWith(acknowledgedByStudentIds: mergedAck);
      }
    }
    final List<OskSchoolAnnouncement> result = byId.values.toList()
      ..sort(
        (OskSchoolAnnouncement a, OskSchoolAnnouncement b) =>
            b.createdAt.compareTo(a.createdAt),
      );
    return result;
  }

  List<KioskExamRecord> _mergeProtocols(
    List<KioskExamRecord> current,
    List<KioskExamRecord> incoming,
  ) {
    final Map<String, KioskExamRecord> byId = <String, KioskExamRecord>{};
    for (final KioskExamRecord p in current) {
      byId[p.id] = p;
    }
    for (final KioskExamRecord p in incoming) {
      byId.putIfAbsent(p.id, () => p);
    }
    final List<KioskExamRecord> result = byId.values.toList()
      ..sort(
        (KioskExamRecord a, KioskExamRecord b) =>
            b.completedAt.compareTo(a.completedAt),
      );
    return result;
  }

  // ---------------------------------------------------------------------------
  // Serializacja / Deserializacja JSON modeli OSK
  // ---------------------------------------------------------------------------

  List<OskCourseGroupModel>? _loadPersistedGroups(SharedPreferences prefs) {
    final String? raw = prefs.getString(prefsGroupsKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      return _parseList(decoded, _courseGroupFromJson);
    } catch (_) {
      return null;
    }
  }

  Map<String, Object?> _buildPayloadMap({
    required OskSchoolBrandingModel schoolBranding,
    required OskAdminSchoolProfile schoolProfile,
    required List<OskAdminStudentRecord> students,
    required List<String> generatedVoucherCodes,
    required List<OskAdminVoucherRecord> voucherRecords,
    required List<OskCourseGroupModel> courseGroups,
    required List<OskInstructorScheduleSlot> scheduleSlots,
    required List<OskSchoolAnnouncement> announcements,
    required List<KioskExamRecord> internalExamProtocols,
  }) {
    return <String, Object?>{
      'schoolBranding': schoolBranding.toJson(),
      'schoolProfile': _schoolProfileToJson(schoolProfile),
      'students': students.map(_studentToJson).toList(growable: false),
      'generatedVoucherCodes': generatedVoucherCodes,
      'voucherRecords':
          voucherRecords.map(_voucherRecordToJson).toList(growable: false),
      'courseGroups':
          courseGroups.map(_courseGroupToJson).toList(growable: false),
      'scheduleSlots':
          scheduleSlots.map(_scheduleSlotToJson).toList(growable: false),
      'announcements': announcements
          .map((OskSchoolAnnouncement a) => a.toJson())
          .toList(growable: false),
      'internalExamProtocols': internalExamProtocols
          .map((KioskExamRecord r) => r.toJson())
          .toList(growable: false),
    };
  }

  static Map<String, Object?> _schoolProfileToJson(OskAdminSchoolProfile p) {
    return <String, Object?>{
      'schoolCode': p.schoolCode,
      'schoolName': p.schoolName,
      'registryNumber': p.registryNumber,
      'city': p.city,
      'address': p.address,
      'leadInstructorName': p.leadInstructorName,
      'wordCenterName': p.wordCenterName,
      'accentColorHex': p.accentColorHex,
      'availableVouchersCount': p.availableVouchersCount,
      'totalVouchersPool': p.totalVouchersPool,
    };
  }

  static OskAdminSchoolProfile _schoolProfileFromJson(Map<String, Object?> m) {
    return OskAdminSchoolProfile(
      schoolCode: (m['schoolCode'] as String?) ?? 'OSK',
      schoolName: (m['schoolName'] as String?) ?? 'Szkoła Jazdy OSK',
      registryNumber: (m['registryNumber'] as String?) ?? '',
      city: (m['city'] as String?) ?? 'Polska',
      address: (m['address'] as String?) ?? '',
      leadInstructorName: (m['leadInstructorName'] as String?) ?? '',
      wordCenterName: (m['wordCenterName'] as String?) ?? '',
      accentColorHex: (m['accentColorHex'] as num?)?.toInt() ?? 0xFF2563EB,
      availableVouchersCount:
          (m['availableVouchersCount'] as num?)?.toInt() ?? 0,
      totalVouchersPool: (m['totalVouchersPool'] as num?)?.toInt() ?? 0,
    );
  }

  static Map<String, Object?> _studentToJson(OskAdminStudentRecord s) {
    return <String, Object?>{
      'id': s.id,
      'fullName': s.fullName,
      'pkkNumber': s.pkkNumber,
      'phone': s.phone,
      'email': s.email,
      'languageCode': s.languageCode,
      'category': s.category,
      'groupName': s.groupName,
      'completedModules': s.completedModules,
      'totalModules': s.totalModules,
      'studyHoursCompleted': s.studyHoursCompleted,
      'internalExamScore': s.internalExamScore,
      'internalExamAttempts': s.internalExamAttempts,
      'lastActivityDaysAgo': s.lastActivityDaysAgo,
      'firstDriveTomorrow': s.firstDriveTomorrow,
      'weakestTopic': s.weakestTopic,
      'assignedInstructor': s.assignedInstructor,
      'enrolledAt': s.enrolledAt.toIso8601String(),
      'accessCode': s.accessCode,
      'topTrapsMastered': s.topTrapsMastered,
      'internalExamUnlocked': s.internalExamUnlocked,
      'internalExamMode': s.internalExamMode,
      'practicalDrivesApproved': s.practicalDrivesApproved,
      'practicalHoursCompleted': s.practicalHoursCompleted,
    };
  }

  static OskAdminStudentRecord _studentFromJson(Map<String, Object?> m) {
    return OskAdminStudentRecord(
      id: (m['id'] as String?) ?? '',
      fullName: (m['fullName'] as String?) ?? '',
      pkkNumber: (m['pkkNumber'] as String?) ?? '',
      phone: (m['phone'] as String?) ?? '',
      email: (m['email'] as String?) ?? '',
      languageCode: (m['languageCode'] as String?) ?? 'PL',
      category: (m['category'] as String?) ?? 'B',
      groupName: (m['groupName'] as String?) ?? '',
      completedModules: (m['completedModules'] as num?)?.toInt() ?? 0,
      totalModules: (m['totalModules'] as num?)?.toInt() ?? 15,
      studyHoursCompleted:
          (m['studyHoursCompleted'] as num?)?.toDouble() ?? 0.0,
      internalExamScore: (m['internalExamScore'] as num?)?.toInt(),
      internalExamAttempts: (m['internalExamAttempts'] as num?)?.toInt() ?? 0,
      lastActivityDaysAgo: (m['lastActivityDaysAgo'] as num?)?.toInt() ?? 0,
      firstDriveTomorrow: (m['firstDriveTomorrow'] as bool?) ?? false,
      weakestTopic: (m['weakestTopic'] as String?) ?? '',
      assignedInstructor: (m['assignedInstructor'] as String?) ?? '',
      enrolledAt: DateTime.tryParse((m['enrolledAt'] as String?) ?? '') ??
          DateTime.now(),
      accessCode: m['accessCode'] as String?,
      topTrapsMastered: (m['topTrapsMastered'] as num?)?.toInt(),
      internalExamUnlocked: (m['internalExamUnlocked'] as bool?) ?? false,
      internalExamMode: m['internalExamMode'] as String?,
      practicalDrivesApproved:
          (m['practicalDrivesApproved'] as bool?) ?? false,
      practicalHoursCompleted:
          (m['practicalHoursCompleted'] as num?)?.toDouble() ?? 0.0,
    );
  }

  static Map<String, Object?> _voucherRecordToJson(OskAdminVoucherRecord v) {
    return <String, Object?>{
      'code': v.code,
      'category': v.category,
      'durationDays': v.durationDays,
      'groupName': v.groupName,
      'status': v.status.name,
      'createdAt': v.createdAt.toIso8601String(),
      'activatedAt': v.activatedAt?.toIso8601String(),
      'expiresAt': v.expiresAt?.toIso8601String(),
      'assignedStudentName': v.assignedStudentName,
      'assignedStudentPkk': v.assignedStudentPkk,
    };
  }

  static OskAdminVoucherRecord _voucherRecordFromJson(Map<String, Object?> m) {
    final String statusName = (m['status'] as String?) ?? 'free';
    final OskAdminVoucherStatus status = OskAdminVoucherStatus.values.firstWhere(
      (OskAdminVoucherStatus s) => s.name == statusName,
      orElse: () => OskAdminVoucherStatus.free,
    );
    return OskAdminVoucherRecord(
      code: (m['code'] as String?) ?? '',
      category: (m['category'] as String?) ?? 'B',
      durationDays: (m['durationDays'] as num?)?.toInt() ?? 180,
      groupName: m['groupName'] as String?,
      status: status,
      createdAt: DateTime.tryParse((m['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      activatedAt: m['activatedAt'] != null
          ? DateTime.tryParse(m['activatedAt'] as String)
          : null,
      expiresAt: m['expiresAt'] != null
          ? DateTime.tryParse(m['expiresAt'] as String)
          : null,
      assignedStudentName: m['assignedStudentName'] as String?,
      assignedStudentPkk: m['assignedStudentPkk'] as String?,
    );
  }

  static Map<String, Object?> _courseGroupToJson(OskCourseGroupModel g) {
    return <String, Object?>{
      'groupId': g.groupId,
      'groupName': g.groupName,
      'licenseCategory': g.licenseCategory,
      'trainingMode': g.trainingMode.name,
      'lecturerName': g.lecturerName,
      'startDate': g.startDate.toIso8601String(),
      'plannedEndDate': g.plannedEndDate.toIso8601String(),
      'studentIds': g.studentIds,
      'weekdays': g.weekdays.toList(growable: false),
      'scheduleSessions': g.scheduleSessions
          .map(_groupSessionToJson)
          .toList(growable: false),
    };
  }

  static OskCourseGroupModel _courseGroupFromJson(Map<String, Object?> m) {
    final String modeName = (m['trainingMode'] as String?) ?? 'hybrid';
    final OskCourseTrainingMode mode = OskCourseTrainingMode.values.firstWhere(
      (OskCourseTrainingMode t) => t.name == modeName,
      orElse: () => OskCourseTrainingMode.hybrid,
    );
    final List<int> rawWeekdays = m['weekdays'] is List<Object?>
        ? (m['weekdays'] as List<Object?>)
            .whereType<num>()
            .map((num n) => n.toInt())
            .toList(growable: false)
        : const <int>[DateTime.monday, DateTime.wednesday, DateTime.friday];

    return OskCourseGroupModel(
      groupId: (m['groupId'] as String?) ?? '',
      groupName: (m['groupName'] as String?) ?? '',
      licenseCategory: (m['licenseCategory'] as String?) ?? 'B',
      trainingMode: mode,
      lecturerName: (m['lecturerName'] as String?) ?? '',
      startDate: DateTime.tryParse((m['startDate'] as String?) ?? '') ??
          DateTime.now(),
      plannedEndDate:
          DateTime.tryParse((m['plannedEndDate'] as String?) ?? '') ??
              DateTime.now(),
      studentIds: _parseStringList(m['studentIds']),
      weekdays: rawWeekdays.toSet(),
      scheduleSessions: _parseList(
        m['scheduleSessions'],
        _groupSessionFromJson,
      ),
    );
  }

  static Map<String, Object?> _groupSessionToJson(OskGroupScheduleSession s) {
    return <String, Object?>{
      'sessionNumber': s.sessionNumber,
      'moduleNumber': s.moduleNumber,
      'moduleTitle': s.moduleTitle,
      'date': s.date.toIso8601String(),
      'startTime': s.startTime,
      'endTime': s.endTime,
      'teachingHours': s.teachingHours,
      'roomOrLink': s.roomOrLink,
      'isCompleted': s.isCompleted,
    };
  }

  static OskGroupScheduleSession _groupSessionFromJson(Map<String, Object?> m) {
    return OskGroupScheduleSession(
      sessionNumber: (m['sessionNumber'] as num?)?.toInt() ?? 1,
      moduleNumber: (m['moduleNumber'] as num?)?.toInt() ?? 1,
      moduleTitle: (m['moduleTitle'] as String?) ?? '',
      date: DateTime.tryParse((m['date'] as String?) ?? '') ?? DateTime.now(),
      startTime: (m['startTime'] as String?) ?? '17:00',
      endTime: (m['endTime'] as String?) ?? '18:30',
      teachingHours: (m['teachingHours'] as num?)?.toInt() ?? 2,
      roomOrLink: (m['roomOrLink'] as String?) ?? '',
      isCompleted: (m['isCompleted'] as bool?) ?? false,
    );
  }

  static Map<String, Object?> _scheduleSlotToJson(
    OskInstructorScheduleSlot s,
  ) {
    return <String, Object?>{
      'id': s.id,
      'instructorId': s.instructorId,
      'instructorName': s.instructorName,
      'vehicleModel': s.vehicleModel,
      'plateNumber': s.plateNumber,
      'date': s.date.toIso8601String(),
      'windowId': s.window.id,
      'status': s.status.name,
      'studentId': s.studentId,
      'studentName': s.studentName,
      'studentPhone': s.studentPhone,
      'aiDiagnosticNote': s.aiDiagnosticNote,
      'drivenKm': s.drivenKm,
      'progressRating': s.progressRating,
      'practicedSkillIds': s.practicedSkillIds,
      'instructorNextDriveNote': s.instructorNextDriveNote,
      'completedAt': s.completedAt?.toIso8601String(),
    };
  }

  static OskInstructorScheduleSlot _scheduleSlotFromJson(
    Map<String, Object?> m,
  ) {
    final String statusName = (m['status'] as String?) ?? 'free';
    final OskInstructorSlotStatus status =
        OskInstructorSlotStatus.values.firstWhere(
      (OskInstructorSlotStatus s) => s.name == statusName,
      orElse: () => OskInstructorSlotStatus.free,
    );
    return OskInstructorScheduleSlot(
      id: (m['id'] as String?) ?? '',
      instructorId: (m['instructorId'] as String?) ?? '',
      instructorName: (m['instructorName'] as String?) ?? '',
      vehicleModel: (m['vehicleModel'] as String?) ?? '',
      plateNumber: (m['plateNumber'] as String?) ?? '',
      date: DateTime.tryParse((m['date'] as String?) ?? '') ?? DateTime.now(),
      window: OskBookingTimeWindow.fromId((m['windowId'] as String?) ?? ''),
      status: status,
      studentId: m['studentId'] as String?,
      studentName: m['studentName'] as String?,
      studentPhone: m['studentPhone'] as String?,
      aiDiagnosticNote: m['aiDiagnosticNote'] as String?,
      drivenKm: (m['drivenKm'] as num?)?.toInt(),
      progressRating: (m['progressRating'] as num?)?.toInt(),
      practicedSkillIds: _parseStringList(m['practicedSkillIds']),
      instructorNextDriveNote: m['instructorNextDriveNote'] as String?,
      completedAt: m['completedAt'] != null
          ? DateTime.tryParse(m['completedAt'] as String)
          : null,
    );
  }

  static Map<String, Object?> _castStringMap(Map<Object?, Object?> raw) {
    final Map<String, Object?> result = <String, Object?>{};
    raw.forEach((Object? key, Object? value) {
      if (key != null) {
        result[key.toString()] = value;
      }
    });
    return result;
  }

  static List<T> _parseList<T>(
    Object? raw,
    T Function(Map<String, Object?>) mapper,
  ) {
    if (raw is! List<Object?>) return <T>[];
    final List<T> items = <T>[];
    for (final Object? entry in raw) {
      if (entry is Map<Object?, Object?>) {
        items.add(mapper(_castStringMap(entry)));
      }
    }
    return items;
  }

  static List<String> _parseStringList(Object? raw) {
    if (raw is! List<Object?>) return const <String>[];
    return raw.whereType<String>().toList(growable: false);
  }
}
