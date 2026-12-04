import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:nauka_jazdy/core/services/platform_legal_config_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Serwis generujący profesjonalne szablony dokumentacji prawnej B2B dla OSK
/// w formacie HTML A4 (Umowa Powierzenia Przetwarzania Danych Osobowych
/// zgodnie z art. 28 RODO oraz Regulamin Szkolenia E-learningowego OSK).
class OskB2bLegalTemplatesService {
  const OskB2bLegalTemplatesService._();

  static const HtmlEscape _htmlEscape = HtmlEscape(HtmlEscapeMode.element);
  static const String _manualFillPlaceholder = '........................';

  static String _resolveField(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      return _manualFillPlaceholder;
    }
    return _htmlEscape.convert(trimmed);
  }

  /// Buduje kompletny wzór Umowy Powierzenia Przetwarzania Danych Osobowych
  /// zgodny z art. 28 Rozporządzenia Parlamentu Europejskiego i Rady (UE) 2016/679 (RODO).
  static String buildRodoDpaHtml({
    required String schoolName,
    required String nip,
    required String address,
    PlatformLegalEntityConfig? processorConfig,
  }) {
    final String safeSchoolName = _resolveField(schoolName);
    final String safeNip = _resolveField(nip);
    final String safeAddress = _resolveField(address);
    final PlatformLegalEntityConfig legal =
        processorConfig ?? PlatformLegalConfigService.instance.current;
    final String safeProcessorName = legal.publisherName.trim().isNotEmpty
        ? _htmlEscape.convert(legal.publisherName.trim())
        : 'Wydawca Platformy Nauka Jazdy (dane z konfiguracji platform_config/legal_entity)';
    final String safeProcessorForm = legal.legalForm.trim().isNotEmpty
        ? ' (${_htmlEscape.convert(legal.legalForm.trim())})'
        : '';
    final String safeProcessorAddress = legal.address.trim().isNotEmpty
        ? _htmlEscape.convert(legal.address.trim())
        : 'Adres korespondencyjny dostępny w platform_config/legal_entity';
    final String safeProcessorNip = legal.nip.trim().isNotEmpty
        ? _htmlEscape.convert(legal.nip.trim())
        : 'Zgodnie z wpisem w platform_config/legal_entity';
    final String safeProcessorEmail = legal.effectiveRodoEmail.isNotEmpty
        ? _htmlEscape.convert(legal.effectiveRodoEmail)
        : 'Kontakt RODO zgodnie z platform_config/legal_entity';

    return '''<!DOCTYPE html>
<html lang="pl">
<head>
  <meta charset="UTF-8" />
  <title>Umowa Powierzenia Przetwarzania Danych Osobowych (art. 28 RODO) — $safeSchoolName</title>
  <style>
    @page { size: A4; margin: 18mm; }
    body {
      font-family: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      color: #0F172A;
      font-size: 11pt;
      line-height: 1.5;
      margin: 0;
      padding: 24px;
    }
    h1 {
      font-size: 15pt;
      text-align: center;
      text-transform: uppercase;
      margin-bottom: 4px;
      letter-spacing: 0.4px;
    }
    .subtitle {
      text-align: center;
      color: #475569;
      font-size: 10pt;
      margin-bottom: 20px;
    }
    h2 {
      font-size: 11.5pt;
      margin-top: 16px;
      margin-bottom: 6px;
      border-bottom: 1px solid #CBD5E1;
      padding-bottom: 3px;
    }
    p, li {
      text-align: justify;
      margin: 6px 0;
    }
    ul, ol {
      padding-left: 20px;
    }
    .parties {
      background: #F8FAFC;
      border: 1px solid #CBD5E1;
      border-radius: 6px;
      padding: 12px 16px;
      margin-bottom: 16px;
    }
    .signatures {
      display: flex;
      justify-content: space-between;
      margin-top: 40px;
      gap: 32px;
    }
    .sig-box {
      width: 45%;
      border-top: 1px solid #475569;
      padding-top: 8px;
      text-align: center;
      font-size: 9.5pt;
      color: #334155;
    }
  </style>
</head>
<body>
  <h1>Umowa Powierzenia Przetwarzania Danych Osobowych</h1>
  <div class="subtitle">zawarta na podstawie art. 28 Rozporządzenia Parlamentu Europejskiego i Rady (UE) 2016/679 (RODO)</div>

  <p>zawarta w dniu $_manualFillPlaceholder w miejscowości $_manualFillPlaceholder pomiędzy:</p>

  <div class="parties">
    <p><strong>1. Administratorem Danych Osobowych (Ośrodkiem Szkolenia Kierowców):</strong><br />
    Nazwa OSK: <strong>$safeSchoolName</strong><br />
    Adres siedziby: <strong>$safeAddress</strong><br />
    NIP: <strong>$safeNip</strong><br />
    reprezentowanym przez: $_manualFillPlaceholder, zwanym dalej <strong>„Administratorem”</strong>,</p>

    <p>a</p>

    <p><strong>2. Podmiotem Przetwarzającym (Dostawcą Platformy E-learningowej „Nauka Jazdy”):</strong><br />
    Podmiot świadczący usługę systemu teleinformatycznego OSK: <strong>$safeProcessorName$safeProcessorForm</strong><br />
    Adres siedziby / korespondencyjny: <strong>$safeProcessorAddress</strong><br />
    NIP: <strong>$safeProcessorNip</strong><br />
    Kontakt w sprawach RODO: <strong>$safeProcessorEmail</strong><br />
    zwanym dalej <strong>„Procesorem”</strong>.</p>
  </div>

  <h2>§ 1. Przedmiot i cel powierzenia przetwarzania danych</h2>
  <ol>
    <li>Administrator powierza Procesorowi, w trybie <strong>art. 28 RODO</strong>, dane osobowe kursantów i instruktorów do przetwarzania wyłącznie w celu realizacji usług szkolenia teoretycznego w formie e-learningu oraz prowadzenia elektronicznej dokumentacji przebiegu szkolenia, o której mowa w <strong>art. 23 ustawy z dnia 5 stycznia 2011 r. o kierujących pojazdami oraz Prawie o ruchu drogowym (PoRD)</strong>.</li>
    <li>Przetwarzanie odbywa się w systemie teleinformatycznym udostępnionym Administratorowi przez Procesora na czas obowiązywania umowy głównej o świadczenie usług B2B.</li>
  </ol>

  <h2>§ 2. Zakres i kategorie powierzonych danych osobowych</h2>
  <p>Procesor przetwarza w imieniu Administratora następujące kategorie danych osobowych osób szkolonych (kursantów):</p>
  <ul>
    <li><strong>Dane identyfikacyjne:</strong> imię, nazwisko, numer Profilu Kandydata na Kierowcę (<strong>numer PKK</strong>), przypisana kategoria prawa jazdy oraz grupa kursowa.</li>
    <li><strong>Dane o postępach edukacyjnych (e-learning PoRD):</strong> wyniki testów modułowych, odpowiedzi w egzaminach wewnętrznych, identyfikatory ukończonych modułów oraz wskaźniki gotowości do egzaminu.</li>
    <li><strong>Logi czasu nauki (art. 23 PoRD):</strong> znaczniki czasu rozpoczęcia i zakończenia sesji dydaktycznych, aktywny czas nauki w poszczególnych modułach oraz zapisy audytowe na potrzeby kontroli Starostwa.</li>
  </ul>

  <h2>§ 3. Obowiązki Procesora (art. 28 ust. 3 RODO)</h2>
  <ol>
    <li>Procesor przetwarza dane osobowe wyłącznie na udokumentowane polecenie Administratora, chyba że obowiązek taki nakłada na niego prawo Unii lub prawo polskie.</li>
    <li>Procesor zapewnia, by osoby upoważnione do przetwarzania danych osobowych zobowiązały się do zachowania tajemnicy lub podlegały odpowiedniemu ustawowemu obowiązkowi zachowania tajemnicy.</li>
    <li>Procesor wdraża odpowiednie środki techniczne i organizacyjne wymagane na mocy art. 32 RODO, w tym szyfrowanie transmisji (TLS), kontrolę dostępu opartą na rolach (RBAC), izolację danych pomiędzy ośrodkami OSK oraz regularne kopie zapasowe.</li>
    <li>Procesor wspiera Administratora w wywiązywaniu się z obowiązku odpowiadania na żądania osoby, której dane dotyczą (art. 15–22 RODO) oraz obowiązków z art. 32–36 RODO, w tym zgłaszania naruszeń ochrony danych osobowych w terminie do 24 godzin od ich stwierdzenia.</li>
    <li>Po zakończeniu świadczenia usług związanych z przetwarzaniem Procesor, zależnie od decyzji Administratora, usuwa lub zwraca mu wszelkie dane osobowe oraz usuwa ich istniejące kopie, chyba że przepisy prawa nakazują dalsze przechowywanie danych (np. archiwizacja dokumentacji OSK dla Starostwa).</li>
  </ol>

  <h2>§ 4. Dalsze powierzenie (podpowierzenie) i audyt</h2>
  <ol>
    <li>Administrator wyraża ogólną zgodę na korzystanie przez Procesora z usług dalszych podmiotów przetwarzających (dostawców infrastruktury chmurowej na terenie EOG), zapewniających co najmniej równoważny poziom ochrony danych zgodny z RODO.</li>
    <li>Administrator ma prawo do przeprowadzania audytów zgodności przetwarzania z niniejszą Umową oraz art. 28 RODO, po uprzednim pisemnym zawiadomieniu Procesora z wyprzedzeniem co najmniej 14 dni roboczych.</li>
  </ol>

  <h2>§ 5. Postanowienia końcowe</h2>
  <p>W sprawach nieuregulowanych niniejszą Umową zastosowanie mają przepisy RODO oraz Kodeksu cywilnego. Umowę sporządzono w dwóch jednobrzmiących egzemplarzach, po jednym dla każdej ze Stron.</p>

  <div class="signatures">
    <div class="sig-box">Podpis i pieczęć Administratora<br />($safeSchoolName)</div>
    <div class="sig-box">Podpis Procesora<br />(Dostawca Systemu E-learningowego)</div>
  </div>
</body>
</html>''';
  }

  /// Buduje wzór Regulaminu Szkolenia E-learningowego OSK dla kursantów,
  /// obejmujący wymagania techniczne oraz zasady zaliczania 30h teorii i egzaminu wewnętrznego.
  static String buildOskElearningRegulationsHtml({
    required String schoolName,
    required String address,
  }) {
    final String safeSchoolName = _resolveField(schoolName);
    final String safeAddress = _resolveField(address);

    return '''<!DOCTYPE html>
<html lang="pl">
<head>
  <meta charset="UTF-8" />
  <title>Regulamin Szkolenia E-learningowego OSK — $safeSchoolName</title>
  <style>
    @page { size: A4; margin: 18mm; }
    body {
      font-family: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      color: #0F172A;
      font-size: 11pt;
      line-height: 1.5;
      margin: 0;
      padding: 24px;
    }
    h1 {
      font-size: 15pt;
      text-align: center;
      text-transform: uppercase;
      margin-bottom: 4px;
    }
    .subtitle {
      text-align: center;
      color: #475569;
      font-size: 10pt;
      margin-bottom: 20px;
    }
    h2 {
      font-size: 11.5pt;
      margin-top: 16px;
      margin-bottom: 6px;
      border-bottom: 1px solid #CBD5E1;
      padding-bottom: 3px;
    }
    p, li {
      text-align: justify;
      margin: 6px 0;
    }
    ul, ol {
      padding-left: 20px;
    }
    .header-box {
      background: #F8FAFC;
      border: 1px solid #CBD5E1;
      border-radius: 6px;
      padding: 12px 16px;
      margin-bottom: 16px;
    }
  </style>
</head>
<body>
  <h1>Regulamin Szkolenia E-learningowego OSK</h1>
  <div class="subtitle">Zasady odbywania części teoretycznej szkolenia kierowców z wykorzystaniem metody e-learningu</div>

  <div class="header-box">
    <strong>Organizator szkolenia (OSK):</strong> $safeSchoolName<br />
    <strong>Adres ośrodka:</strong> $safeAddress<br />
    <strong>Podstawa prawna:</strong> Ustawa o kierujących pojazdami (art. 23), Prawo o ruchu drogowym (PoRD) oraz Rozporządzenie w sprawie szkolenia osób ubiegających się o uprawnienia do kierowania pojazdami.
  </div>

  <h2>§ 1. Postanowienia ogólne</h2>
  <ol>
    <li>Niniejszy Regulamin określa zasady korzystania z platformy e-learningowej udostępnionej przez <strong>$safeSchoolName</strong> w celu realizacji części teoretycznej kursu na prawo jazdy.</li>
    <li>Warunkiem rozpoczęcia szkolenia jest przekazanie numeru Profilu Kandydata na Kierowcę (PKK) do OSK oraz aktywacja indywidualnego dostępu kursanta w systemie.</li>
  </ol>

  <h2>§ 2. Wymagania techniczne</h2>
  <p>Do prawidłowego korzystania z platformy e-learningowej kursant powinien posiadać:</p>
  <ul>
    <li>urządzenie z dostępem do Internetu (komputer stacjonarny, laptop, tablet lub smartfon z systemem iOS/Android),</li>
    <li>aktualną przeglądarkę internetową (Chrome, Safari, Firefox lub Edge) lub oficjalną aplikację mobilną OSK z włączoną obsługą JavaScript,</li>
    <li>aktywne głośniki lub słuchawki umożliwiające odsłuch lektora oraz materiałów wideo,</li>
    <li>indywidualne konto lub kod dostępu przypisany do numeru PKK kursanta (zakaz udostępniania dostępu osobom trzecim).</li>
  </ul>

  <h2>§ 3. Zasady zaliczania 30 godzin szkolenia teoretycznego</h2>
  <ol>
    <li>Program części teoretycznej kursu dla kategorii B obejmuje <strong>30 godzin lekcyjnych</strong> (po 45 minut każda) podzielonych na 22 bloki tematyczne zgodne z wymaganiami programowymi PoRD, w tym blok z zakresu pierwszej pomocy przedmedycznej.</li>
    <li>System automatycznie rejestruje <strong>aktywny czas nauki</strong> kursanta (zgodnie z wymogami ewidencji czasu szkolenia określonymi w art. 23 ustawy o kierujących pojazdami). Czas bezczynności nie jest doliczany do wymaganego limitu godzinowego.</li>
    <li>Każdy moduł tematyczny kończy się sprawdzianem wiedzy. Warunkiem zaliczenia części teoretycznej jest ukończenie wszystkich wymaganych modułów programowych oraz wypracowanie wymaganego wymiaru godzinowego.</li>
    <li>Zajęcia praktyczne z pierwszej pomocy przedmedycznej (4 godziny lekcyjne, w tym ćwiczenia RKO) realizowane są zgodnie z harmonogramem ustalonym przez OSK.</li>
  </ol>

  <h2>§ 4. Zasady przeprowadzania egzaminu wewnętrznego</h2>
  <ol>
    <li>Po ukończeniu 30 godzin szkolenia teoretycznego kursant przystępuje do obowiązkowego <strong>teoretycznego egzaminu wewnętrznego</strong> w siedzibie OSK lub w trybie nadzorowanym na stanowisku egzaminacyjnym.</li>
    <li>Egzamin wewnętrzny odbywa się na zasadach odpowiadających państwowemu egzaminowi w WORD: składa się z 32 pytań (20 pytań części podstawowej oraz 12 pytań części specjalistycznej), maksymalna liczba punktów wynosi 74, a próg zaliczenia to co najmniej <strong>68 punktów</strong>.</li>
    <li>Podczas egzaminu wewnętrznego zabronione jest korzystanie z pomocy naukowych, podpowiedzi oraz przełączanie okien aplikacji. Złożenie egzaminu wewnętrznego z wynikiem pozytywnym stanowi warunek dopuszczenia do części praktycznej szkolenia („Przepustka do Auta”) lub aktualizacji PKK po zakończeniu kursu.</li>
  </ol>

  <h2>§ 5. Ochrona danych osobowych i postanowienia końcowe</h2>
  <ol>
    <li>Administratorem danych osobowych kursanta jest <strong>$safeSchoolName</strong>. Dane dotyczące postępów nauki i logów czasu szkolenia przetwarzane są wyłącznie w celu realizacji kursu oraz udokumentowania jego przebiegu wobec organu nadzoru (Starostwa).</li>
    <li>OSK zastrzega sobie prawo do aktualizacji Regulaminu w przypadku zmian przepisów prawa o ruchu drogowym.</li>
  </ol>
</body>
</html>''';
  }

  /// Konwertuje dokument HTML B2B do pliku PDF A4 z osadzonym fontem `Inter.ttf`
  /// dla poprawnego renderowania polskich znaków diakrytycznych.
  static Future<Uint8List> buildPdfFromHtml({
    required String title,
    required String htmlContent,
  }) async {
    pw.Font? baseFont;
    try {
      final ByteData fontData = await rootBundle.load('assets/Inter.ttf');
      baseFont = pw.Font.ttf(fontData);
    } catch (_) {
      baseFont = null;
    }

    final pw.ThemeData theme = baseFont != null
        ? pw.ThemeData.withFont(base: baseFont, bold: baseFont)
        : pw.ThemeData.base();

    final String bodyOnly = htmlContent
        .replaceAll(RegExp(r'<head>[\s\S]*?</head>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(
          RegExp(r'</(p|h1|h2|li|div|ol|ul)>', caseSensitive: false),
          '\n\n',
        )
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"');

    final List<String> paragraphs = bodyOnly
        .split(RegExp(r'\n{2,}'))
        .map((String p) => p.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .where((String p) => p.isNotEmpty)
        .toList();

    final pw.Document doc = pw.Document(theme: theme);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(42),
        build: (pw.Context context) {
          return <pw.Widget>[
            pw.Text(
              title,
              style: const pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 12),
            ...paragraphs.map(
              (String p) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Text(
                  p,
                  style: const pw.TextStyle(fontSize: 10, lineSpacing: 3),
                ),
              ),
            ),
          ];
        },
      ),
    );
    return doc.save();
  }
}
