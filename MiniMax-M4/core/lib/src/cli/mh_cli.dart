/// Lokaler Wartungszugang (JSON-Lines).
///
/// Der Zugang ist eine weitere Aufrufmöglichkeit derselben Fachlogik, die auch
/// die App verwendet. Er läuft als eigener Linux-Prozess, liest Anfragen als
/// JSON-Zeilen von der Standardeingabe und schreibt je Anfrage genau eine
/// Antwortzeile nach stdout.
library;

import 'dart:convert';

import '../food/off_client.dart';
import '../model/nutrients.dart';
import '../morphhealth.dart';
import '../service/export_service.dart';
import '../storage/journal_store.dart';
import '../util/dates.dart';
import '../util/errors.dart';
import '../util/json.dart';

/// Eine Anfrage des Wartungszugangs.
class MhRequest {
  const MhRequest({required this.requestId, required this.op, required this.fields});

  final Object? requestId;
  final String op;
  final Map<String, Object?> fields;
}

/// Verarbeitet Anfragen gegen eine geöffnete [MorphHealth]-Instanz.
class MhCli {
  MhCli({required MorphHealth app, this.foodBaseUrl, this.foodUserAgent})
      : _app = app;

  final MorphHealth _app;

  /// Ursprung der Lebensmittel-API dieses Prozesses oder `null`.
  final String? foodBaseUrl;

  final String? foodUserAgent;

  /// Alle unterstützten Operationen.
  static const List<String> supportedOps = <String>[
    'describe',
    'portable.export',
    'portable.import',
    'nutrition.day',
    'cycle.forecast',
    'food.search',
    'food.lookup',
  ];

  /// Verarbeitet eine dekodierte Anfrage und liefert die Antwort.
  Future<Map<String, Object?>> handle(Map<String, Object?> raw) async {
    final requestId = raw['request_id'];
    final op = readString(raw['op']);
    if (op == null || op.trim().isEmpty) {
      return _error(requestId, ErrorCodes.invalidRequest,
          'Das Feld "op" fehlt oder ist kein Text.');
    }
    if (!supportedOps.contains(op)) {
      return _error(
        requestId,
        ErrorCodes.unknownOp,
        'Unbekannte Operation "$op". Unterstützt: ${supportedOps.join(', ')}.',
        details: <String, Object?>{'supported': supportedOps},
      );
    }
    try {
      final data = await _dispatch(MhRequest(
        requestId: requestId,
        op: op,
        fields: raw,
      ));
      return <String, Object?>{
        'request_id': requestId,
        'ok': true,
        'data': data,
      };
    } on MorphHealthException catch (error) {
      return _error(requestId, error.code, error.message, details: error.details);
    } catch (error) {
      return _error(
        requestId,
        ErrorCodes.internalError,
        'Unerwarteter Fehler: $error',
      );
    }
  }

  /// Verarbeitet eine einzelne Zeile. Liefert `null` für leere Zeilen.
  Future<Map<String, Object?>?> handleLine(String line) async {
    if (line.trim().isEmpty) return null;
    Object? decoded;
    try {
      decoded = jsonDecode(line);
    } on FormatException catch (error) {
      return _error(null, ErrorCodes.invalidRequest,
          'Die Zeile ist kein gültiges JSON: ${error.message}');
    }
    final map = readMap(decoded);
    if (map == null) {
      return _error(null, ErrorCodes.invalidRequest,
          'Die Anfrage muss ein JSON-Objekt sein.');
    }
    if (!map.containsKey('request_id')) {
      return _error(null, ErrorCodes.invalidRequest,
          'Das Feld "request_id" fehlt.');
    }
    return handle(map);
  }

  Future<Map<String, Object?>> _dispatch(MhRequest request) async {
    switch (request.op) {
      case 'describe':
        return _describe();
      case 'portable.export':
        return _export(request);
      case 'portable.import':
        return _import(request);
      case 'nutrition.day':
        return _nutritionDay(request);
      case 'cycle.forecast':
        return _cycleForecast(request);
      case 'food.search':
        return _foodSearch(request);
      case 'food.lookup':
        return _foodLookup(request);
      default:
        throw MorphHealthException(
          ErrorCodes.unknownOp,
          'Unbekannte Operation "${request.op}".',
        );
    }
  }

  // ------------------------------------------------------------ describe

  Map<String, Object?> _describe() {
    final counts = _app.recordCounts();
    return <String, Object?>{
      'service': <String, Object?>{
        'name': 'MorphHealth maintenance access',
        'core_version': kCoreVersion,
        'protocol': 'json-lines',
        'request': <String, String>{
          'request_id': 'beliebiger JSON-Wert, wird unverändert zurückgegeben',
          'op': 'eine der unterstützten Operationen',
        },
        'response': <String, String>{
          'request_id': 'Wert aus der Anfrage',
          'ok': 'true bei Erfolg, sonst false',
          'data': 'Ergebnis (nur bei ok=true)',
          'error': 'Fehlerobjekt {code, message, details?} (nur bei ok=false)',
        },
        'notes': <String>[
          'Es wird genau eine Antwortzeile je Anfrage geschrieben und geflusht.',
          'EOF auf der Standardeingabe beendet den Prozess.',
          'Alle Operationen nutzen dieselbe Fachlogik wie die Android-App.',
        ],
      },
      'process': <String, Object?>{
        'clock': formatInstantUtc(_app.clock.nowUtc()),
        'clock_source': 'now-Parameter oder Systemuhr',
        'food_api_origin': foodBaseUrl,
        'food_api_user_agent': foodUserAgent,
        'online_search_allowed': _app.foodSearch.onlineAllowed,
        'online_search_setting': _app.settings.settings.onlineSearchEnabled,
      },
      'store': <String, Object?>{
        'format': JournalStore.formatName,
        'version': JournalStore.formatVersion,
        'file': JournalStore.journalFileName,
        'store_id': _app.store.storeId,
        'records': counts,
        'record_count': _app.store.recordCount,
        'dead_lines': _app.store.deadLines,
        'recovery_warnings': _app.store.recoveryWarnings,
      },
      'nutrients': <Map<String, Object?>>[
        for (final nutrient in Nutrient.values)
          <String, Object?>{
            'key': nutrient.key,
            'unit': nutrient.unit,
            'group': nutrient.group.name,
          },
      ],
      'value_notes': <String, String>{
        'per_100ml': 'Die Werte gelten je 100 ml; je 100 g liegt nichts vor.',
        'prepared': 'Die Werte gelten für das zubereitete Produkt.',
        'partly_estimated': 'Mindestens ein Wert ist eine Schätzung der Quelle.',
        'basis_assumed_100g': 'Die Bezugsgröße war nicht angegeben; 100 g angenommen.',
        'basis_maybe_100ml': 'Die Quelle deklariert 100 g, die Portion ist in ml angegeben.',
        'serving_values': 'Die Quelle liefert Werte je Portion.',
        'serving_converted': 'Werte je 100 g/ml wurden aus der Portion umgerechnet.',
        'density_approx': 'Umrechnung über die Näherung 1 g ≈ 1 ml.',
      },
      'ops': _opDescriptions(),
      'errors': <Map<String, String>>[
        <String, String>{
          'code': ErrorCodes.invalidRequest,
          'meaning': 'Die Anfrage ist unvollständig oder kein JSON-Objekt.',
        },
        <String, String>{
          'code': ErrorCodes.unknownOp,
          'meaning': 'Die Operation ist unbekannt.',
        },
        <String, String>{
          'code': ErrorCodes.invalidInput,
          'meaning': 'Ein Eingabewert fehlt oder ist ungültig.',
        },
        <String, String>{
          'code': ErrorCodes.ackRequired,
          'meaning': 'Eine ausdrückliche Bestätigung fehlt (ack_plaintext, confirm_replace).',
        },
        <String, String>{
          'code': ErrorCodes.notFound,
          'meaning': 'Der angeforderte Datensatz existiert nicht.',
        },
        <String, String>{
          'code': ErrorCodes.importInvalid,
          'meaning': 'Das Importdokument ist kein gültiges Exportdokument.',
        },
        <String, String>{
          'code': ErrorCodes.unsupportedVersion,
          'meaning': 'Die Dokument- oder Speicherversion ist zu neu.',
        },
        <String, String>{
          'code': ErrorCodes.onlineDisabled,
          'meaning': 'Die Online-Lebensmittelsuche ist deaktiviert oder nicht konfiguriert.',
        },
        <String, String>{
          'code': ErrorCodes.networkError,
          'meaning': 'Die Lebensmittel-API war nicht erreichbar.',
        },
        <String, String>{
          'code': ErrorCodes.apiError,
          'meaning': 'Die Lebensmittel-API antwortete mit einem Fehler oder ungültigem JSON.',
        },
        <String, String>{
          'code': ErrorCodes.productNotFound,
          'meaning': 'Der Barcode ist in der Lebensmitteldatenbank nicht enthalten.',
        },
        <String, String>{
          'code': ErrorCodes.storageError,
          'meaning': 'Der lokale Datenspeicher ist nicht lesbar oder geschlossen.',
        },
        <String, String>{
          'code': ErrorCodes.internalError,
          'meaning': 'Unerwarteter Fehler der Fachlogik.',
        },
      ],
      'formats': _formatDescriptions(),
      'example_import_document': _app.export.exampleDocument(),
    };
  }

  Map<String, Object?> _opDescriptions() => <String, Object?>{
        'describe': <String, Object?>{
          'input': <String, Object?>{},
          'data': <String, String>{
            'service': 'Protokollbeschreibung',
            'process': 'Uhr, Ursprung der Lebensmittel-API, Online-Status',
            'store': 'Format, Kennung und Anzahl der Datensätze',
            'nutrients': 'alle Nährstoffschlüssel mit Einheit',
            'ops': 'Ein- und Ausgaben aller Operationen',
            'errors': 'Fehlercodes',
            'formats': 'Export-, Journal- und Sicherungsformat',
            'example_import_document': 'vollständiges, importierbares Beispieldokument',
          },
        },
        'portable.export': <String, Object?>{
          'input': <String, String>{
            'ack_plaintext': 'true (Pflicht): bestätigt, dass das Ergebnis unverschlüsselt ist',
          },
          'data': 'das vollständige Exportdokument (siehe formats.export)',
        },
        'portable.import': <String, Object?>{
          'input': <String, String>{
            'document': 'Exportdokument als JSON-Objekt (Pflicht)',
            'confirm_replace': 'true (Pflicht): bestätigt das Ersetzen des Datenbestands',
          },
          'data': <String, String>{
            'replaced': 'immer true, wenn der Import ausgeführt wurde',
            'total_imported': 'Anzahl übernommener Datensätze',
            'total_rejected': 'Anzahl verworfener Datensätze',
            'imported': 'Anzahl je Sammlung',
            'rejected': 'Anzahl verworfener Datensätze je Sammlung',
            'settings_replaced': 'ob die Einstellungen aus dem Dokument stammen',
            'warnings': 'Liste von Hinweisen zu verworfenen oder unbekannten Teilen',
          },
        },
        'nutrition.day': <String, Object?>{
          'input': <String, String>{'date': 'YYYY-MM-DD (Pflicht)'},
          'data': <String, String>{
            'date': 'der Tag',
            'summary': 'Kalorien, Makronährstoffe, Wasser, Koffein, Anzahlen',
            'entries': 'alle Verzehreinträge mit absoluten Nährwerten',
            'meals': 'Summen je Mahlzeit',
            'totals': 'Tagessummen, Abdeckung, Wasser und Koffein',
            'water': 'Wassereinträge',
            'caffeine': 'zusätzlich aufgenommenes Koffein',
            'goals': 'gesetzte Tagesziele',
            'goal_progress': 'Verhältnis Ist/Ziel (null ohne Ziel)',
            'units': 'Einheit je Nährstoffschlüssel',
          },
        },
        'cycle.forecast': <String, Object?>{
          'input': <String, String>{'on': 'YYYY-MM-DD (Pflicht): Betrachtungstag'},
          'data': <String, String>{
            'status': 'no_data | insufficient_data | ok | overdue',
            'regularity': 'unknown | regular | somewhat_variable | irregular',
            'confidence': 'none | low | medium | high',
            'cycle_length_days': 'Median, Mittelwert, Min, Max, Standardabweichung',
            'period_length_days': 'Median der aufgezeichneten Periodenlängen',
            'expected_start': 'erwarteter Beginn der nächsten Periode',
            'window': 'Zeitfenster um den erwarteten Beginn',
            'days_until_expected': 'Tage bis zum erwarteten Beginn (negativ = überfällig)',
            'cycle_day': 'Zyklustag am Betrachtungstag',
            'explanation': 'Erklärungstext in Deutsch und Englisch',
            'method': 'verwendetes Verfahren und Grenzen',
          },
        },
        'food.search': <String, Object?>{
          'input': <String, String>{
            'q': 'Suchbegriff (Pflicht, nicht leer)',
            'page': 'Seitenzahl ab 1 (Standard 1)',
          },
          'data': <String, String>{
            'local': 'Treffer im lokalen Bestand',
            'remote': 'Treffer aus Open Food Facts',
            'online_used': 'ob eine Online-Anfrage gestellt wurde',
            'online_skipped': 'not_configured oder disabled_by_setting',
            'total_count': 'Gesamtzahl der Treffer laut Quelle',
            'page_count': 'Anzahl der Seiten',
          },
        },
        'food.lookup': <String, Object?>{
          'input': <String, String>{'barcode': '4 bis 18 Ziffern (Pflicht)'},
          'data': <String, String>{
            'found': 'ob das Produkt verwertbar war',
            'product': 'normalisiertes Produkt mit Nährwerten je Bezugsgröße',
            'errors': 'Fehlerkennungen der Quelle bei nicht gefundenem Produkt',
          },
        },
      };

  Map<String, Object?> _formatDescriptions() => <String, Object?>{
        'export': <String, Object?>{
          'format': ExportService.format,
          'version': ExportService.version,
          'encoding': 'UTF-8, JSON',
          'top_level': <String, String>{
            'format': 'feste Kennung',
            'version': 'Formatversion',
            'exported_at': 'RFC3339-Zeitstempel (UTC)',
            'generator': 'Name, Paketkennung und Version',
            'settings': 'ein Einstellungsdatensatz',
            'foods': 'Lebensmittel (eigene und übernommene Produkte)',
            'diary': 'Verzehreinträge',
            'water': 'Wassereinträge',
            'caffeine': 'Koffeineinträge',
            'periods': 'Perioden',
            'bleeding': 'Blutungstage',
            'weights': 'Gewichtseinträge',
            'symptoms': 'Symptome',
          },
          'record_fields': <String, Object?>{
            'all': <String, String>{
              'id': 'zufällige, undurchsichtige Kennung',
              'created_at': 'RFC3339 (UTC)',
              'updated_at': 'RFC3339 (UTC)',
            },
            'foods': <String, String>{
              'name': 'Anzeigename',
              'names': 'optionale Sprachvarianten {"de": …, "en": …}',
              'brand': 'Marke',
              'barcode': 'EAN/UPC',
              'source': 'off oder custom',
              'per_100g': 'Nährwerte je 100 g',
              'per_100ml': 'Nährwerte je 100 ml',
              'per_portion': 'Nährwerte je Portion',
              'portion_grams': 'Portionsgröße in Gramm',
              'portion_ml': 'Portionsgröße in Millilitern',
              'portion_label': 'Bezeichnung der Portion',
              'is_favorite': 'Favorit',
              'value_notes': 'Hinweise zur Datenherkunft (siehe value_notes)',
              'note': 'eigene Notiz',
            },
            'diary': <String, String>{
              'food_id': 'Verweis auf ein Lebensmittel',
              'food_name': 'Name zum Zeitpunkt der Erfassung',
              'brand': 'Marke zum Zeitpunkt der Erfassung',
              'quantity': 'Menge',
              'unit': 'g, ml oder portion',
              'meal': 'breakfast, lunch, dinner oder snack',
              'date': 'YYYY-MM-DD (lokale Wandzeit)',
              'time': 'HH:MM (optional)',
              'nutrients': 'absolute Nährwerte des Eintrags',
              'approximate': 'true bei Umrechnung über angenäherte Dichte',
              'note': 'Notiz',
            },
            'water': <String, String>{
              'date': 'YYYY-MM-DD',
              'time': 'HH:MM (optional)',
              'amount_ml': 'Volumen in Millilitern',
              'note': 'Notiz',
            },
            'caffeine': <String, String>{
              'date': 'YYYY-MM-DD',
              'time': 'HH:MM (optional)',
              'amount_mg': 'Koffein in Milligramm',
              'label': 'freiwillige Bezeichnung',
              'note': 'Notiz',
            },
            'periods': <String, String>{
              'start_date': 'YYYY-MM-DD',
              'end_date': 'YYYY-MM-DD oder fehlend (laufend)',
              'notes': 'Notiz',
            },
            'bleeding': <String, String>{
              'date': 'YYYY-MM-DD',
              'intensity': 'spotting, light, medium oder heavy',
              'notes': 'Notiz',
              'period_id': 'zugehörige Periode, falls vorhanden',
            },
            'weights': <String, String>{
              'date': 'YYYY-MM-DD',
              'time': 'HH:MM (optional)',
              'kg': 'kanonischer Wert in Kilogramm',
              'entered_value': 'Wert in der eingegebenen Einheit',
              'entered_unit': 'kg oder lb',
              'note': 'Notiz',
            },
            'symptoms': <String, String>{
              'name': 'frei gewählter Name',
              'intensity': 'ganze Zahl 0 bis 10',
              'date': 'YYYY-MM-DD',
              'time': 'HH:MM (optional)',
              'note': 'Notiz',
            },
            'settings': <String, String>{
              'locale': 'de oder en',
              'weight_unit': 'kg oder lb',
              'areas': 'Sichtbarkeit der vier Bereiche',
              'goals': 'freiwillige Tagesziele',
              'online_search_enabled': 'Online-Lebensmittelsuche erlaubt',
              'cycle_forecast_enabled': 'persönliche Einschätzung anzeigen',
              'theme': 'system, light oder dark',
            },
          },
          'nutrient_units': <String, String>{
            for (final nutrient in Nutrient.values) nutrient.key: nutrient.unit,
          },
          'semantics': <String>[
            'Ein fehlender Nährwert bedeutet „unbekannt“, nicht „null“.',
            'Summen enthalten nur bekannte Werte; totals.coverage nennt die Anzahl '
                'der Einträge, die zu einem Nährstoff beigetragen haben.',
            'Datumsangaben sind lokale Kalendertage ohne Zeitzone.',
          ],
        },
        'journal': <String, Object?>{
          'file': JournalStore.journalFileName,
          'format': JournalStore.formatName,
          'version': JournalStore.formatVersion,
          'description': <String>[
            'JSON-Lines-Datei; die erste Zeile ist ein Klartext-Kopf mit '
                'Formatkennung, Version, Speicherkennung, Schlüsselprüfung, '
                'Sequenzbasis und Kettenbasis.',
            'Jede weitere Zeile ist eine Operation {"seq","op","id","chain","ct"}.',
            'ct ist Base64 von nonce || AES-256-GCM-Chiffretext || Tag über '
                '{"k": Art, "v": Datensatz}; die Art steht nur im Chiffretext.',
            'AAD = morphhealth.record.v1|<store_id>|<seq>|<id>|<op>.',
            'chain = SHA-256(previous_chain|seq|id|op|ct) als Hexwert.',
            'Jede Änderung wird angehängt und mit fsync dauerhaft gemacht.',
          ],
        },
        'backup': <String, Object?>{
          'format': 'morphhealth.backup',
          'version': 1,
          'description': <String>[
            'JSON-Umschlag mit format, version, created_at, cipher, kdf, aad, '
                'nonce, ciphertext und mac.',
            'Der Klartext ist das vollständige Exportdokument.',
            'Schlüsselableitung: PBKDF2-HMAC-SHA256, 16-Byte-Salz, '
                'Standard 600000 Iterationen, 32-Byte-Schlüssel.',
            'Verschlüsselung: AES-256-GCM mit AAD morphhealth.backup.v1.',
          ],
        },
      };

  // ------------------------------------------------------ portable.export

  Map<String, Object?> _export(MhRequest request) {
    final ack = readBool(request.fields['ack_plaintext']);
    if (ack != true) {
      throw MorphHealthException(
        ErrorCodes.ackRequired,
        'portable.export liefert unverschlüsselte Daten. Setzen Sie '
            '"ack_plaintext": true, um das zu bestätigen.',
      );
    }
    return _app.export.buildDocument();
  }

  // ------------------------------------------------------ portable.import

  Future<Map<String, Object?>> _import(MhRequest request) async {
    final confirm = readBool(request.fields['confirm_replace']);
    if (confirm != true) {
      throw MorphHealthException(
        ErrorCodes.ackRequired,
        'portable.import ersetzt den gesamten Arbeitsdatenbestand. Setzen Sie '
            '"confirm_replace": true, um das zu bestätigen.',
      );
    }
    final document = request.fields['document'];
    if (document == null) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Das Feld "document" fehlt.',
      );
    }
    final report = await _app.export.importDocument(document);
    return report.toJson();
  }

  // -------------------------------------------------------- nutrition.day

  Map<String, Object?> _nutritionDay(MhRequest request) {
    final date = _requireDate(request.fields, 'date');
    return _app.nutrition.day(date).toJson();
  }

  // -------------------------------------------------------- cycle.forecast

  Map<String, Object?> _cycleForecast(MhRequest request) {
    final on = _requireDate(request.fields, 'on');
    return _app.cycle.forecast(on: on).toJson();
  }

  // ----------------------------------------------------------- food.search

  Future<Map<String, Object?>> _foodSearch(MhRequest request) async {
    final query = readString(request.fields['q']);
    if (query == null || query.trim().isEmpty) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Das Feld "q" muss ein nichtleerer Text sein.',
      );
    }
    final rawPage = request.fields['page'];
    var page = 1;
    if (rawPage != null) {
      final parsed = readInt(rawPage);
      if (parsed == null || parsed < 1) {
        throw MorphHealthException(
          ErrorCodes.invalidInput,
          'Das Feld "page" muss eine ganze Zahl ab 1 sein.',
        );
      }
      page = parsed;
    }
    final result = await _app.foodSearch.search(query, page: page);
    return result.toJson();
  }

  // ----------------------------------------------------------- food.lookup

  Future<Map<String, Object?>> _foodLookup(MhRequest request) async {
    final barcode = request.fields['barcode'];
    final text = readString(barcode) ?? (barcode is num ? barcode.toString() : null);
    if (text == null || text.trim().isEmpty) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Das Feld "barcode" muss ein Text oder eine Zahl sein.',
      );
    }
    final response = await _app.foodSearch.lookup(text);
    final json = response.toJson();
    if (!response.found) {
      json['error_code'] = ErrorCodes.productNotFound;
    }
    return json;
  }

  // --------------------------------------------------------------- Hilfen

  static LocalDate _requireDate(Map<String, Object?> fields, String field) {
    final value = readString(fields[field]);
    if (value == null) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Das Feld "$field" muss ein Datum im Format YYYY-MM-DD sein.',
      );
    }
    final parsed = LocalDate.tryParse(value);
    if (parsed == null) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Das Feld "$field" muss ein Datum im Format YYYY-MM-DD sein '
            '(erhalten: "$value").',
      );
    }
    return parsed;
  }

  static Map<String, Object?> _error(
    Object? requestId,
    String code,
    String message, {
    Map<String, Object?>? details,
  }) {
    return <String, Object?>{
      'request_id': requestId,
      'ok': false,
      'error': <String, Object?>{
        'code': code,
        'message': message,
        if (details != null && details.isNotEmpty) 'details': details,
      },
    };
  }

  /// Erzeugt einen Client für die Lebensmittel-API oder `null`.
  static OffClient? buildFoodClient({
    required String? baseUrl,
    required String? userAgent,
    required String locale,
  }) {
    final origin = baseUrl?.trim() ?? '';
    if (origin.isEmpty) return null;
    return OffClient(
      baseUrl: origin,
      userAgent: (userAgent == null || userAgent.trim().isEmpty)
          ? 'MorphHealth/$kCoreVersion (maintenance access)'
          : userAgent.trim(),
      locale: locale,
    );
  }

  /// Standard-Sprache für die Namenswahl der Lebensmittel-API.
  static String localeOf(MorphHealth app) => app.settings.settings.locale;
}

/// Einstellungen der Prozessstart-Argumente.
class MhOptions {
  const MhOptions({
    required this.dataDir,
    required this.keyFile,
    this.now,
    this.foodBaseUrl,
    this.foodUserAgent,
    this.showHelp = false,
  });

  final String dataDir;
  final String keyFile;
  final String? now;
  final String? foodBaseUrl;
  final String? foodUserAgent;
  final bool showHelp;
}

/// Verwendungsbeschreibung des Wartungszugangs.
const String mhUsage = '''
Verwendung:
  ./mh --data-dir ABS --key-file ABS [--now RFC3339]
       [--food-base-url HTTPS_ORIGIN] [--food-user-agent STRING]

  --data-dir            Verzeichnis des persistenten Arbeitsdatenbestands
  --key-file            Datei mit genau 32 rohen Bytes (Datenschlüssel);
                        sie muss außerhalb von --data-dir liegen
  --now                 fachliche Uhr für diesen Prozess (RFC3339)
  --food-base-url       Ursprung der Open-Food-Facts-API (HTTPS)
  --food-user-agent     Wert des User-Agent-Headers

Anfragen sind JSON-Zeilen mit "request_id" und "op". Antworten sind
JSON-Zeilen mit "request_id", "ok" und entweder "data" oder "error".
EOF beendet den Prozess.
''';
