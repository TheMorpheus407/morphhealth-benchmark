// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'MorphHealth';

  @override
  String get commonSave => 'Speichern';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get commonEdit => 'Bearbeiten';

  @override
  String get commonAdd => 'Hinzufügen';

  @override
  String get commonClose => 'Schließen';

  @override
  String get commonBack => 'Zurück';

  @override
  String get commonDone => 'Fertig';

  @override
  String get commonToday => 'Heute';

  @override
  String get commonYesterday => 'Gestern';

  @override
  String get commonTomorrow => 'Morgen';

  @override
  String get commonYes => 'Ja';

  @override
  String get commonNo => 'Nein';

  @override
  String get commonOk => 'OK';

  @override
  String get commonSearch => 'Suchen';

  @override
  String get commonClear => 'Zurücksetzen';

  @override
  String get commonNone => 'Keine';

  @override
  String get commonUnknown => 'Unbekannt';

  @override
  String get commonNote => 'Notiz';

  @override
  String get commonNotes => 'Notizen';

  @override
  String get commonDate => 'Datum';

  @override
  String get commonTime => 'Uhrzeit';

  @override
  String get commonTimeNone => 'Ohne Uhrzeit';

  @override
  String get commonAll => 'Alle';

  @override
  String get commonMore => 'Mehr';

  @override
  String get commonLoading => 'Wird geladen …';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonOpen => 'Öffnen';

  @override
  String get commonDetails => 'Details';

  @override
  String get commonChange => 'Ändern';

  @override
  String get commonRemove => 'Entfernen';

  @override
  String get commonApply => 'Übernehmen';

  @override
  String get commonNotSet => 'Nicht gesetzt';

  @override
  String get commonOptional => 'optional';

  @override
  String get commonConfirm => 'Bestätigen';

  @override
  String get commonContinue => 'Weiter';

  @override
  String get commonNoEntries => 'Noch keine Einträge';

  @override
  String get commonNothingFound => 'Nichts gefunden';

  @override
  String get commonPreviousDay => 'Vorheriger Tag';

  @override
  String get commonNextDay => 'Nächster Tag';

  @override
  String get commonPickDate => 'Datum wählen';

  @override
  String get commonPickTime => 'Uhrzeit wählen';

  @override
  String get commonDeleteConfirmTitle => 'Eintrag löschen?';

  @override
  String get commonDeleteConfirmMessage =>
      'Dieser Eintrag wird dauerhaft entfernt.';

  @override
  String get commonSaved => 'Gespeichert';

  @override
  String get commonDeleted => 'Gelöscht';

  @override
  String get commonError => 'Fehler';

  @override
  String get commonWarning => 'Hinweis';

  @override
  String get commonRequired => 'Pflichtfeld';

  @override
  String get commonInvalidNumber => 'Bitte eine gültige Zahl eingeben.';

  @override
  String get commonInvalidDate => 'Bitte ein gültiges Datum eingeben.';

  @override
  String get commonUnitGram => 'g';

  @override
  String get commonUnitMilliliter => 'ml';

  @override
  String get commonUnitPortion => 'Portion';

  @override
  String get commonUnitPortions => 'Portionen';

  @override
  String get commonPer100g => 'je 100 g';

  @override
  String get commonPer100ml => 'je 100 ml';

  @override
  String get commonPerPortion => 'je Portion';

  @override
  String get commonKcal => 'kcal';

  @override
  String get commonMg => 'mg';

  @override
  String get commonMicrogram => 'µg';

  @override
  String get commonKilogram => 'kg';

  @override
  String get commonPound => 'lb';

  @override
  String get commonDay => 'Tag';

  @override
  String get commonDays => 'Tage';

  @override
  String get commonWeek => 'Woche';

  @override
  String get commonMonth => 'Monat';

  @override
  String get commonYear => 'Jahr';

  @override
  String get commonNoData => 'Keine Daten';

  @override
  String get commonShowMore => 'Mehr anzeigen';

  @override
  String get commonShowLess => 'Weniger anzeigen';

  @override
  String get commonMenu => 'Menü';

  @override
  String get navOverview => 'Übersicht';

  @override
  String get navNutrition => 'Ernährung';

  @override
  String get navCycle => 'Zyklus';

  @override
  String get navWeight => 'Gewicht';

  @override
  String get navSymptoms => 'Symptome';

  @override
  String get navHistory => 'Historie';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get navTrends => 'Verläufe';

  @override
  String get navDayDetail => 'Tagesdetail';

  @override
  String get areaNutrition => 'Ernährung';

  @override
  String get areaCycle => 'Zyklus';

  @override
  String get areaWeight => 'Gewicht';

  @override
  String get areaSymptoms => 'Symptome';

  @override
  String get areaNutritionDesc => 'Ernährungstagebuch mit Open Food Facts';

  @override
  String get areaCycleDesc => 'Perioden, Blutung und persönliche Einschätzung';

  @override
  String get areaWeightDesc => 'Gewicht in kg oder lb';

  @override
  String get areaSymptomsDesc => 'Symptome mit Intensität von 0 bis 10';

  @override
  String get overviewTitle => 'Übersicht';

  @override
  String get overviewDayDetail => 'Tagesdetail öffnen';

  @override
  String get overviewTrends => 'Verläufe ansehen';

  @override
  String get overviewNoAreas => 'Kein Bereich eingeblendet';

  @override
  String get overviewNoAreasHint =>
      'Wählen Sie in den Einstellungen, welche Bereiche hier erscheinen.';

  @override
  String get overviewOpenArea => 'Bereich öffnen';

  @override
  String overviewEntriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
      zero: 'Keine Einträge',
    );
    return '$_temp0';
  }

  @override
  String get overviewWater => 'Wasser';

  @override
  String get overviewCaffeine => 'Koffein';

  @override
  String get overviewWeightLatest => 'Zuletzt erfasst';

  @override
  String get overviewWeightNone => 'Für diesen Tag ist kein Gewicht erfasst.';

  @override
  String get overviewWeightNoneAtAll => 'Noch kein Gewicht erfasst.';

  @override
  String get overviewSymptomsNone =>
      'Für diesen Tag sind keine Symptome erfasst.';

  @override
  String get overviewCycleNone => 'Noch keine Periode aufgezeichnet.';

  @override
  String overviewCycleDay(String day) {
    return 'Zyklustag $day';
  }

  @override
  String overviewPeriodDay(String day) {
    return 'Periodentag $day';
  }

  @override
  String overviewExpectedIn(String days) {
    return 'Erwartet in $days';
  }

  @override
  String get overviewExpectedToday => 'Erwartet heute';

  @override
  String get overviewOverdue => 'Zeitfenster überschritten';

  @override
  String get overviewPeriodOngoing => 'Periode läuft';

  @override
  String get overviewQuickWater => 'Wasser erfassen';

  @override
  String get overviewAddEntry => 'Eintrag erfassen';

  @override
  String get overviewAddWeight => 'Gewicht erfassen';

  @override
  String get overviewAddSymptom => 'Symptom erfassen';

  @override
  String get nutritionTitle => 'Ernährung';

  @override
  String get nutritionAddEntry => 'Eintrag hinzufügen';

  @override
  String get nutritionSummary => 'Tagesübersicht';

  @override
  String get nutritionEnergy => 'Kalorien';

  @override
  String get nutritionProtein => 'Protein';

  @override
  String get nutritionCarbohydrates => 'Kohlenhydrate';

  @override
  String get nutritionFat => 'Fett';

  @override
  String nutritionGoalOf(String goal) {
    return 'von $goal';
  }

  @override
  String get nutritionNoGoal => 'Kein Ziel gesetzt';

  @override
  String get nutritionMeals => 'Mahlzeiten';

  @override
  String get nutritionNoEntries =>
      'Für diesen Tag sind noch keine Einträge erfasst.';

  @override
  String nutritionAddToMeal(String meal) {
    return 'Eintrag zu $meal hinzufügen';
  }

  @override
  String get nutritionNutrients => 'Nährwerte';

  @override
  String get nutritionNutrientsFull => 'Alle Nährwerte';

  @override
  String nutritionCoverage(String known, String total) {
    return 'bekannt bei $known von $total Einträgen';
  }

  @override
  String get nutritionCoverageComplete => 'vollständig';

  @override
  String get nutritionUnknown => 'unbekannt';

  @override
  String get nutritionWater => 'Wasser';

  @override
  String get nutritionWaterQuick => 'Schnellerfassung';

  @override
  String get nutritionWaterCustom => 'Andere Menge';

  @override
  String get nutritionWaterAmount => 'Wassermenge (ml)';

  @override
  String get nutritionWaterAdd => 'Wasser erfassen';

  @override
  String get nutritionWaterEmpty =>
      'Für diesen Tag ist noch kein Wasser erfasst.';

  @override
  String get nutritionCaffeine => 'Koffein (zusätzlich)';

  @override
  String get nutritionCaffeineAdd => 'Koffein erfassen';

  @override
  String get nutritionCaffeineAmount => 'Koffeinmenge (mg)';

  @override
  String get nutritionCaffeineLabel => 'Bezeichnung (optional)';

  @override
  String get nutritionCaffeineLabelHint => 'z. B. Filterkaffee';

  @override
  String get nutritionCaffeineEmpty =>
      'Für diesen Tag ist kein zusätzliches Koffein erfasst.';

  @override
  String get nutritionCaffeineFromFood => 'aus Lebensmitteln';

  @override
  String get nutritionCaffeineExtra => 'zusätzlich';

  @override
  String get nutritionCaffeineTotal => 'gesamt';

  @override
  String get nutritionEntryRepeat => 'Erneut erfassen';

  @override
  String get nutritionEntryRepeatTitle => 'Eintrag erneut erfassen';

  @override
  String nutritionEntryRepeatMessage(String date) {
    return 'Der Eintrag wird für den $date übernommen.';
  }

  @override
  String nutritionEntryRepeatDone(String date) {
    return 'Für den $date erneut erfasst.';
  }

  @override
  String get nutritionEntryApproximate => 'Näherungswert';

  @override
  String get nutritionEntryNoNutrients =>
      'Für dieses Lebensmittel liegen keine Nährwerte vor.';

  @override
  String get nutritionEntryMissingFood =>
      'Das Lebensmittel wurde gelöscht. Die Nährwerte stammen aus der Momentaufnahme des Eintrags.';

  @override
  String get nutritionEntryDetails => 'Nährwerte dieses Eintrags';

  @override
  String nutritionEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge',
      one: '1 Eintrag',
      zero: 'Keine Einträge',
    );
    return '$_temp0';
  }

  @override
  String get nutritionMealEmpty => 'Noch nichts erfasst';

  @override
  String get nutritionWaterEdit => 'Wasser bearbeiten';

  @override
  String get nutritionCaffeineEdit => 'Koffein bearbeiten';

  @override
  String get nutritionWaterSaved => 'Wasser erfasst';

  @override
  String get nutritionWaterDeleted => 'Wassereintrag gelöscht';

  @override
  String get nutritionCaffeineSaved => 'Koffein erfasst';

  @override
  String get nutritionCaffeineDeleted => 'Koffeineintrag gelöscht';

  @override
  String get mealBreakfast => 'Frühstück';

  @override
  String get mealLunch => 'Mittagessen';

  @override
  String get mealDinner => 'Abendessen';

  @override
  String get mealSnack => 'Snack';

  @override
  String get foodSearchTitle => 'Lebensmittel suchen';

  @override
  String get foodSearchHint => 'Name oder Marke';

  @override
  String get foodSearchAction => 'Suchen';

  @override
  String get foodSearchLocal => 'Lokale Lebensmittel';

  @override
  String get foodSearchRemote => 'Open Food Facts';

  @override
  String get foodSearchNoResults => 'Keine Treffer.';

  @override
  String get foodSearchOnlineDisabled => 'Die Online-Suche ist deaktiviert.';

  @override
  String get foodSearchOnlineDisabledHint =>
      'Sie können die Suche in den Einstellungen wieder aktivieren. Eigene Lebensmittel stehen weiterhin zur Verfügung.';

  @override
  String get foodSearchOffline => 'Keine Verbindung zur Lebensmitteldatenbank.';

  @override
  String get foodSearchLoadMore => 'Weitere Ergebnisse';

  @override
  String foodSearchPage(String page, String pages) {
    return 'Seite $page von $pages';
  }

  @override
  String get foodSearchTotalOne => '1 Treffer';

  @override
  String foodSearchTotal(String count) {
    return '$count Treffer';
  }

  @override
  String get foodSearchFavorites => 'Favoriten';

  @override
  String get foodSearchCustom => 'Eigene Lebensmittel';

  @override
  String get foodSearchRecent => 'Zuletzt erfasst';

  @override
  String get foodSearchBarcode => 'Barcode';

  @override
  String get foodSearchBarcodeHint => 'Barcode-Nummer eingeben';

  @override
  String get foodSearchBarcodeAction => 'Produkt abrufen';

  @override
  String get foodSearchBarcodeInvalid => 'Bitte 4 bis 18 Ziffern eingeben.';

  @override
  String get foodSearchBarcodeNotFound =>
      'Zu diesem Barcode wurde kein Produkt gefunden.';

  @override
  String get foodSearchBarcodeFound => 'Produkt gefunden';

  @override
  String foodSearchOrigin(String origin) {
    return 'Quelle: $origin';
  }

  @override
  String get foodSearchNoNutrients => 'Keine Nährwerte hinterlegt';

  @override
  String foodSearchNutrientCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Nährstoffe',
      one: '1 Nährstoff',
    );
    return '$_temp0';
  }

  @override
  String get foodSearchOpenDetails => 'Details anzeigen';

  @override
  String get foodSearchAddToDiary => 'Zum Tagebuch hinzufügen';

  @override
  String get foodSearchNewCustom => 'Eigenes Lebensmittel anlegen';

  @override
  String get foodSearchLocalOnly => 'Nur lokale Suche';

  @override
  String get foodSearchSearching => 'Suche läuft …';

  @override
  String get foodSearchEmptyHint =>
      'Geben Sie einen Suchbegriff ein oder wählen Sie ein Lebensmittel aus den Vorschlägen.';

  @override
  String get foodSearchPickMode => 'Lebensmittel für den Eintrag wählen';

  @override
  String get foodSearchAdopting => 'Produkt wird übernommen …';

  @override
  String get foodSearchOnlineToggle => 'Online-Suche verwenden';

  @override
  String get foodSearchTabSearch => 'Suche';

  @override
  String get foodSearchTabBarcode => 'Barcode';

  @override
  String get foodDetailTitle => 'Lebensmittel';

  @override
  String get foodSourceOff => 'Open Food Facts';

  @override
  String get foodSourceCustom => 'Eigenes Lebensmittel';

  @override
  String get foodBrand => 'Marke';

  @override
  String get foodBarcode => 'Barcode';

  @override
  String get foodPortion => 'Portion';

  @override
  String get foodPortionSize => 'Portionsgröße';

  @override
  String get foodPortionLabel => 'Bezeichnung der Portion';

  @override
  String get foodPortionLabelHint => 'z. B. 1 Glas';

  @override
  String get foodPortionGrams => 'Portionsgröße (g)';

  @override
  String get foodPortionMilliliters => 'Portionsgröße (ml)';

  @override
  String get foodFavorite => 'Favorit';

  @override
  String get foodFavoriteAdd => 'Als Favorit markieren';

  @override
  String get foodFavoriteRemove => 'Aus Favoriten entfernen';

  @override
  String get foodEdit => 'Lebensmittel bearbeiten';

  @override
  String get foodCopyAsCustom => 'Als eigenes Lebensmittel kopieren';

  @override
  String get foodDeleteConfirmTitle => 'Lebensmittel löschen?';

  @override
  String get foodDeleteConfirmMessage =>
      'Bereits erfasste Einträge behalten ihre Nährwerte.';

  @override
  String get foodValueNotes => 'Hinweise zur Datenherkunft';

  @override
  String get foodNoteOffReadonly =>
      'Produkte aus Open Food Facts können nicht bearbeitet werden. Kopieren Sie das Produkt, um es anzupassen.';

  @override
  String get foodBasis => 'Bezugsgröße';

  @override
  String get foodBasis100g => '100 g';

  @override
  String get foodBasis100ml => '100 ml';

  @override
  String get foodBasisPortion => 'Portion';

  @override
  String foodBasisUse(String basis) {
    return 'Werte für $basis angeben';
  }

  @override
  String get foodName => 'Name';

  @override
  String get foodNameRequired => 'Bitte einen Namen eingeben.';

  @override
  String get foodEditorNew => 'Eigenes Lebensmittel anlegen';

  @override
  String get foodEditorEdit => 'Lebensmittel bearbeiten';

  @override
  String foodNutrientValues(String basis) {
    return 'Nährwerte $basis';
  }

  @override
  String foodNutrientHint(String unit) {
    return 'Wert in $unit';
  }

  @override
  String get foodLeaveEmpty => 'Leer lassen bedeutet „unbekannt“.';

  @override
  String get foodNoBasisSelected =>
      'Wählen Sie mindestens eine Bezugsgröße aus.';

  @override
  String get foodSaved => 'Lebensmittel gespeichert';

  @override
  String get foodDeleted => 'Lebensmittel gelöscht';

  @override
  String get foodCopied => 'Als eigenes Lebensmittel kopiert';

  @override
  String foodUsedInEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wird in $count Einträgen verwendet',
      one: 'Wird in 1 Eintrag verwendet',
    );
    return '$_temp0';
  }

  @override
  String get foodNoNutrientData =>
      'Für dieses Lebensmittel sind keine Nährwerte hinterlegt.';

  @override
  String get foodBasisAvailable => 'Vorhanden';

  @override
  String get foodBasisNotAvailable => 'Nicht angegeben';

  @override
  String get entryTitleNew => 'Eintrag erfassen';

  @override
  String get entryTitleEdit => 'Eintrag bearbeiten';

  @override
  String get entryFood => 'Lebensmittel';

  @override
  String get entryFoodChange => 'Lebensmittel wechseln';

  @override
  String get entryQuantity => 'Menge';

  @override
  String get entryUnit => 'Einheit';

  @override
  String get entryMeal => 'Mahlzeit';

  @override
  String get entryPreview => 'Nährwerte dieser Menge';

  @override
  String get entrySave => 'Eintrag speichern';

  @override
  String get entryDelete => 'Eintrag löschen';

  @override
  String get entryQuantityInvalid => 'Bitte eine Menge größer 0 eingeben.';

  @override
  String get entrySaved => 'Eintrag gespeichert';

  @override
  String get entryDeleted => 'Eintrag gelöscht';

  @override
  String entryPortionInfo(String size, String unit) {
    return '1 Portion = $size $unit';
  }

  @override
  String entryUnitNotAvailable(String unit) {
    return 'Für dieses Lebensmittel ist die Einheit $unit nicht hinterlegt.';
  }

  @override
  String get entryNoFood => 'Es wurde kein Lebensmittel gewählt.';

  @override
  String get nutrient_energy_kcal => 'Kalorien';

  @override
  String get nutrient_protein => 'Protein';

  @override
  String get nutrient_carbohydrates => 'Kohlenhydrate';

  @override
  String get nutrient_fat => 'Fett';

  @override
  String get nutrient_saturated_fat => 'Gesättigte Fettsäuren';

  @override
  String get nutrient_sugar => 'Zucker';

  @override
  String get nutrient_fiber => 'Ballaststoffe';

  @override
  String get nutrient_salt => 'Salz';

  @override
  String get nutrient_sodium => 'Natrium';

  @override
  String get nutrient_caffeine => 'Koffein';

  @override
  String get nutrient_vitamin_a => 'Vitamin A';

  @override
  String get nutrient_vitamin_c => 'Vitamin C';

  @override
  String get nutrient_vitamin_d => 'Vitamin D';

  @override
  String get nutrient_vitamin_e => 'Vitamin E';

  @override
  String get nutrient_vitamin_k => 'Vitamin K';

  @override
  String get nutrient_vitamin_b1 => 'Vitamin B1';

  @override
  String get nutrient_vitamin_b2 => 'Vitamin B2';

  @override
  String get nutrient_vitamin_b3 => 'Vitamin B3';

  @override
  String get nutrient_vitamin_b5 => 'Vitamin B5';

  @override
  String get nutrient_vitamin_b6 => 'Vitamin B6';

  @override
  String get nutrient_vitamin_b7 => 'Vitamin B7';

  @override
  String get nutrient_vitamin_b9 => 'Vitamin B9';

  @override
  String get nutrient_vitamin_b12 => 'Vitamin B12';

  @override
  String get nutrient_calcium => 'Kalzium';

  @override
  String get nutrient_iron => 'Eisen';

  @override
  String get nutrient_magnesium => 'Magnesium';

  @override
  String get nutrient_potassium => 'Kalium';

  @override
  String get nutrient_zinc => 'Zink';

  @override
  String get nutrient_selenium => 'Selen';

  @override
  String get nutrient_iodine => 'Jod';

  @override
  String get nutrient_phosphorus => 'Phosphor';

  @override
  String get nutrientGroup_energy => 'Energie';

  @override
  String get nutrientGroup_macros => 'Makronährstoffe';

  @override
  String get nutrientGroup_details => 'Weitere Nährstoffe';

  @override
  String get nutrientGroup_vitamins => 'Vitamine';

  @override
  String get nutrientGroup_minerals => 'Mineralstoffe';

  @override
  String get valueNote_prepared =>
      'Die Angaben gelten für das zubereitete Produkt.';

  @override
  String get valueNote_serving_values =>
      'Die Angaben beziehen sich auf eine Portion.';

  @override
  String get valueNote_basis_assumed_100g =>
      'Die Bezugsgröße wurde als 100 g angenommen.';

  @override
  String get valueNote_basis_maybe_100ml =>
      'Die Bezugsgröße ist möglicherweise 100 ml.';

  @override
  String get valueNote_serving_converted =>
      'Die Portionsangaben wurden umgerechnet.';

  @override
  String get valueNote_per_100ml => 'Es liegen nur Angaben je 100 ml vor.';

  @override
  String get valueNote_partly_estimated =>
      'Ein Teil der Werte wurde geschätzt.';

  @override
  String get valueNote_density_approx =>
      'Die Portionsgröße wurde mit einer angenommenen Dichte (1 g ≈ 1 ml) umgerechnet.';

  @override
  String valueNote_skipped_unknown_unit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Angaben mit unbekannter Einheit wurden nicht übernommen.',
      one: '1 Angabe mit unbekannter Einheit wurde nicht übernommen.',
    );
    return '$_temp0';
  }

  @override
  String valueNote_skipped_implausible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unplausible Werte wurden nicht übernommen.',
      one: '1 unplausibler Wert wurde nicht übernommen.',
    );
    return '$_temp0';
  }

  @override
  String valueNote_unknown(String code) {
    return 'Hinweis: $code';
  }

  @override
  String get cycleTitle => 'Zyklus';

  @override
  String get cycleCalendar => 'Kalender';

  @override
  String get cycleForecast => 'Persönliche Einschätzung';

  @override
  String get cycleForecastDisabled =>
      'Die Einschätzung ist deaktiviert. Der Tracker wird als reines Tagebuch verwendet.';

  @override
  String get cycleForecastDisclaimer =>
      'Persönliche Dokumentation und Planung – keine Diagnose, keine Eisprungberechnung und keine Verhütungsmethode.';

  @override
  String get cycleStatus => 'Status';

  @override
  String get cycleExpectedStart => 'Erwarteter Beginn';

  @override
  String get cycleWindow => 'Zeitfenster';

  @override
  String cycleDaysUntil(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get cycleToday => 'heute';

  @override
  String get cycleOverdue => 'Zeitfenster überschritten';

  @override
  String get cycleDayLabel => 'Zyklustag';

  @override
  String cycleDay(String day) {
    return 'Zyklustag $day';
  }

  @override
  String get cycleMedianLength => 'Typische Zykluslänge';

  @override
  String get cycleMedianPeriod => 'Typische Periodenlänge';

  @override
  String get cycleRegularity => 'Regelmäßigkeit';

  @override
  String get cycleConfidence => 'Belastbarkeit';

  @override
  String cyclePeriodsRecorded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Perioden erfasst',
      one: '1 Periode erfasst',
    );
    return '$_temp0';
  }

  @override
  String cycleCyclesAnalyzed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zyklen ausgewertet',
      one: '1 Zyklus ausgewertet',
    );
    return '$_temp0';
  }

  @override
  String cycleCyclesExcluded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Zyklen ausgeschlossen',
      one: '1 Zyklus ausgeschlossen',
    );
    return '$_temp0';
  }

  @override
  String get cycleExplanation => 'Erklärung';

  @override
  String get cycleWhy => 'Wie kommt diese Einschätzung zustande?';

  @override
  String get cycleHistory => 'Verlauf';

  @override
  String get cycleHistoryEmpty => 'Noch keine Perioden erfasst.';

  @override
  String cyclePeriodLength(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get cyclePeriodOngoing => 'läuft';

  @override
  String get cyclePeriodStart => 'Beginn';

  @override
  String get cyclePeriodEnd => 'Ende';

  @override
  String get cyclePeriodOngoingSwitch => 'Periode läuft noch';

  @override
  String get cyclePeriodNotes => 'Notizen';

  @override
  String get cyclePeriodNew => 'Periode erfassen';

  @override
  String get cyclePeriodEdit => 'Periode bearbeiten';

  @override
  String get cyclePeriodSave => 'Periode speichern';

  @override
  String get cyclePeriodDelete => 'Periode löschen';

  @override
  String get cyclePeriodDeleteConfirm =>
      'Die Periode und die zugeordneten Blutungstage werden entfernt.';

  @override
  String get cyclePeriodSaved => 'Periode gespeichert';

  @override
  String get cyclePeriodDeleted => 'Periode gelöscht';

  @override
  String get cycleStartHere => 'Periode beginnt hier';

  @override
  String get cycleEndHere => 'Periode endet hier';

  @override
  String get cycleBleeding => 'Blutung';

  @override
  String get cycleBleedingAdd => 'Blutung dokumentieren';

  @override
  String get cycleBleedingEdit => 'Blutung bearbeiten';

  @override
  String get cycleBleedingClear => 'Blutung entfernen';

  @override
  String get cycleBleedingIntensity => 'Blutungsstärke';

  @override
  String get cycleBleedingNotes => 'Notizen zur Blutung';

  @override
  String get cycleBleedingSaved => 'Blutung gespeichert';

  @override
  String get cycleBleedingCleared => 'Blutung entfernt';

  @override
  String get cycleFlowNone => 'Keine Angabe';

  @override
  String get flow_spotting => 'Spotting';

  @override
  String get flow_light => 'Leicht';

  @override
  String get flow_medium => 'Mittel';

  @override
  String get flow_heavy => 'Stark';

  @override
  String get cycleLegendPeriod => 'Periode';

  @override
  String get cycleLegendWindow => 'Erwartetes Zeitfenster';

  @override
  String get cycleLegendExpected => 'Erwarteter Beginn';

  @override
  String get cycleLegendToday => 'Heute';

  @override
  String get cycleSelectedDay => 'Ausgewählter Tag';

  @override
  String get cycleNoPeriodOnDay => 'An diesem Tag ist keine Periode erfasst.';

  @override
  String get cycleSymptomsOnDay => 'Symptome an diesem Tag';

  @override
  String get cycleOpenDay => 'Tagesdetail öffnen';

  @override
  String get cycleMonthPrevious => 'Vorheriger Monat';

  @override
  String get cycleMonthNext => 'Nächster Monat';

  @override
  String get cycleMonthCurrent => 'Aktueller Monat';

  @override
  String get cyclePeriodOverlap =>
      'Diese Periode überschneidet sich mit einer bereits erfassten Periode.';

  @override
  String get cycleFlowApply => 'Blutungsstärke für alle Tage übernehmen';

  @override
  String get cycleFlowApplyHint =>
      'Optional. Vorhandene Tagesangaben werden überschrieben.';

  @override
  String cycleDayInfo(String day) {
    return 'Tag $day';
  }

  @override
  String cycleExpectedOn(String date) {
    return 'Erwartet am $date';
  }

  @override
  String cycleWindowRange(String from, String to) {
    return '$from bis $to';
  }

  @override
  String get cycleLastPeriod => 'Letzte Periode';

  @override
  String cycleCalendarDayLabel(String date, String state) {
    return '$date: $state';
  }

  @override
  String get cycleStatePeriod => 'Periode';

  @override
  String get cycleStateWindow => 'erwartetes Zeitfenster';

  @override
  String get cycleStateExpected => 'erwarteter Beginn';

  @override
  String get cycleStateNone => 'keine Aufzeichnung';

  @override
  String get forecastStatus_no_data => 'Keine Daten';

  @override
  String get forecastStatus_insufficient_data => 'Zu wenige Daten';

  @override
  String get forecastStatus_ok => 'Im Zeitfenster';

  @override
  String get forecastStatus_overdue => 'Zeitfenster überschritten';

  @override
  String get regularity_unknown => 'unbekannt';

  @override
  String get regularity_regular => 'regelmäßig';

  @override
  String get regularity_somewhat_variable => 'etwas schwankend';

  @override
  String get regularity_irregular => 'unregelmäßig';

  @override
  String get confidence_none => 'keine';

  @override
  String get confidence_low => 'gering';

  @override
  String get confidence_medium => 'mittel';

  @override
  String get confidence_high => 'hoch';

  @override
  String get weightTitle => 'Gewicht';

  @override
  String get weightLatest => 'Aktuell';

  @override
  String get weightChange7 => 'Veränderung (7 Tage)';

  @override
  String get weightChange28 => 'Veränderung (28 Tage)';

  @override
  String get weightAdd => 'Gewicht eintragen';

  @override
  String get weightEdit => 'Gewicht bearbeiten';

  @override
  String get weightValue => 'Gewicht';

  @override
  String get weightUnit => 'Einheit';

  @override
  String get weightList => 'Einträge';

  @override
  String get weightEmpty => 'Noch keine Gewichtseinträge.';

  @override
  String get weightTrend => 'Verlauf';

  @override
  String get weightSaved => 'Gewicht gespeichert';

  @override
  String get weightDeleted => 'Gewichtseintrag gelöscht';

  @override
  String get weightDuplicate =>
      'Für dieses Datum existiert bereits ein Eintrag.';

  @override
  String get weightDuplicateEdit => 'Vorhandenen Eintrag bearbeiten';

  @override
  String get weightInvalid => 'Bitte ein Gewicht größer 0 eingeben.';

  @override
  String get weightNoneForRange => 'Keine Daten im Zeitraum.';

  @override
  String weightValueWithUnit(String value, String unit) {
    return '$value $unit';
  }

  @override
  String weightChangeValue(String value, String unit) {
    return '$value $unit';
  }

  @override
  String weightOnDate(String date) {
    return 'Gewicht am $date';
  }

  @override
  String get weightAverage => 'Mittelwert im Zeitraum';

  @override
  String get symptomTitle => 'Symptome';

  @override
  String get symptomAdd => 'Symptom erfassen';

  @override
  String get symptomEdit => 'Symptom bearbeiten';

  @override
  String get symptomName => 'Name des Symptoms';

  @override
  String get symptomNameHint => 'z. B. Kopfschmerzen';

  @override
  String get symptomIntensity => 'Intensität';

  @override
  String symptomIntensityValue(String value) {
    return '$value von 10';
  }

  @override
  String get symptomIntensity0 => '0 – nicht vorhanden';

  @override
  String get symptomIntensity10 => '10 – sehr stark';

  @override
  String get symptomList => 'Einträge';

  @override
  String get symptomEmpty => 'Noch keine Symptome erfasst.';

  @override
  String get symptomFilter => 'Symptom';

  @override
  String get symptomFilterAll => 'Alle Symptome';

  @override
  String symptomTrend(String name) {
    return 'Verlauf für $name';
  }

  @override
  String get symptomKnownNames => 'Bekannte Symptome';

  @override
  String get symptomSaved => 'Symptom gespeichert';

  @override
  String get symptomDeleted => 'Symptom gelöscht';

  @override
  String get symptomNameRequired => 'Bitte einen Namen eingeben.';

  @override
  String symptomIntensityLabel(String value) {
    return 'Intensität $value/10';
  }

  @override
  String get historyTitle => 'Historie';

  @override
  String get historySearchHint => 'Freitext';

  @override
  String get historyFilterArea => 'Bereich';

  @override
  String get historyFilterFrom => 'Von';

  @override
  String get historyFilterTo => 'Bis';

  @override
  String historyResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Treffer',
      one: '1 Treffer',
      zero: 'Keine Treffer',
    );
    return '$_temp0';
  }

  @override
  String historyLoadMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Weitere $count Treffer anzeigen',
      one: 'Weiteren Treffer anzeigen',
    );
    return '$_temp0';
  }

  @override
  String get historyEmpty => 'Keine Einträge im gewählten Zeitraum.';

  @override
  String get historyOpenDay => 'Tagesdetail öffnen';

  @override
  String get historyEditEntry => 'Eintrag bearbeiten';

  @override
  String get historyClearFilters => 'Filter zurücksetzen';

  @override
  String historyFilterActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Filter aktiv',
      one: '1 Filter aktiv',
    );
    return '$_temp0';
  }

  @override
  String get historySearchHintLong =>
      'Suchbegriff, z. B. Lebensmittel oder Symptom';

  @override
  String get historyDateRange => 'Zeitraum';

  @override
  String get historyDateRangeNone => 'Gesamter Zeitraum';

  @override
  String get historyKindDiary => 'Verzehreintrag';

  @override
  String get historyKindWater => 'Wasser';

  @override
  String get historyKindCaffeine => 'Koffein';

  @override
  String get historyKindPeriod => 'Periode';

  @override
  String get historyKindBleeding => 'Blutung';

  @override
  String get historyKindWeight => 'Gewicht';

  @override
  String get historyKindSymptom => 'Symptom';

  @override
  String get dayDetailTitle => 'Tagesdetail';

  @override
  String get dayDetailNutrition => 'Ernährung';

  @override
  String get dayDetailHydration => 'Wasser und Koffein';

  @override
  String get dayDetailWeight => 'Gewicht';

  @override
  String get dayDetailCycle => 'Periode und Blutung';

  @override
  String get dayDetailSymptoms => 'Symptome';

  @override
  String get dayDetailNothing => 'Für diesen Tag ist nichts erfasst.';

  @override
  String get trendTitle => 'Verläufe';

  @override
  String get trendRange7 => '7 Tage';

  @override
  String get trendRange28 => '28 Tage';

  @override
  String get trendMetric => 'Größe';

  @override
  String get trendMetricNutrient => 'Nährstoff';

  @override
  String get trendMetricWater => 'Wasser';

  @override
  String get trendMetricCaffeine => 'Koffein';

  @override
  String get trendMetricWeight => 'Gewicht';

  @override
  String get trendMetricSymptom => 'Symptom';

  @override
  String get trendAverage => 'Mittelwert';

  @override
  String get trendMin => 'Minimum';

  @override
  String get trendMax => 'Maximum';

  @override
  String get trendSum => 'Summe';

  @override
  String trendDaysWithData(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage mit Daten',
      one: '1 Tag mit Daten',
    );
    return '$_temp0';
  }

  @override
  String get trendNoData => 'Keine Daten im Zeitraum.';

  @override
  String get trendGoal => 'Ziel';

  @override
  String trendChartLabel(String metric, String days) {
    return 'Verlauf: $metric über $days Tage';
  }

  @override
  String get trendValues => 'Tageswerte';

  @override
  String trendIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'An $count Tagen fehlen Werte.',
      one: 'An 1 Tag fehlen Werte.',
    );
    return '$_temp0';
  }

  @override
  String get trendSelectSymptom => 'Symptom auswählen';

  @override
  String get trendSelectNutrient => 'Nährstoff auswählen';

  @override
  String trendValueOn(String date, String value) {
    return '$date: $value';
  }

  @override
  String get trendNoValue => 'keine Daten';

  @override
  String get trendEndDate => 'Enddatum';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsLanguageDe => 'Deutsch';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsAppearance => 'Darstellung';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Hell';

  @override
  String get settingsThemeDark => 'Dunkel';

  @override
  String get settingsAreas => 'Bereiche in der Übersicht';

  @override
  String get settingsAreasHint =>
      'Ausgeblendete Bereiche bleiben über die Navigation erreichbar.';

  @override
  String get settingsWeightUnit => 'Gewichtseinheit';

  @override
  String get settingsGoals => 'Tagesziele';

  @override
  String get settingsGoalsEdit => 'Ziele bearbeiten';

  @override
  String get settingsGoalsHint =>
      'Ziele sind freiwillig. Ohne Ziel zeigt die App keine Fortschrittsanzeige.';

  @override
  String get settingsOnlineSearch => 'Online-Lebensmittelsuche';

  @override
  String get settingsOnlineSearchHint =>
      'Erlaubt Anfragen an Open Food Facts. Ohne diese Einstellung arbeitet das Tagebuch ausschließlich lokal.';

  @override
  String get settingsForecast => 'Zykluseinschätzung anzeigen';

  @override
  String get settingsForecastHint =>
      'Die Einschätzung wertet nur Ihre eigene Historie aus.';

  @override
  String get settingsData => 'Daten';

  @override
  String get settingsExport => 'Daten exportieren';

  @override
  String get settingsExportHint => 'Vollständiger Export als JSON im Klartext.';

  @override
  String get settingsImport => 'Daten importieren';

  @override
  String get settingsImportHint =>
      'Ersetzt den lokalen Bestand durch ein Exportdokument.';

  @override
  String get settingsBackup => 'Sicherung erstellen';

  @override
  String get settingsBackupHint => 'Verschlüsselt und passphrasengeschützt.';

  @override
  String get settingsRestore => 'Sicherung wiederherstellen';

  @override
  String get settingsRestoreHint =>
      'Ersetzt den lokalen Bestand durch eine Sicherung.';

  @override
  String get settingsDeleteAll => 'Alle Daten löschen';

  @override
  String get settingsDeleteAllHint =>
      'Entfernt den gesamten lokalen Datenbestand und den Datenschlüssel.';

  @override
  String get settingsAbout => 'Über';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsRecords => 'Datensätze';

  @override
  String get settingsStorage => 'Speicher';

  @override
  String get settingsSecurity => 'Sicherheit';

  @override
  String get settingsSecurityText =>
      'Alle lokalen Gesundheitsdaten werden mit AES-256-GCM verschlüsselt. Der Datenschlüssel ist mit einem Schlüssel des Android Keystore geschützt und liegt nicht im Klartext auf dem Gerät.';

  @override
  String get settingsNoAccount =>
      'Kein Konto, keine Werbung, keine Telemetrie, keine Laufzeit-KI.';

  @override
  String get settingsOffLicense =>
      'Lebensmitteldaten: Open Food Facts, Open Database License (ODbL).';

  @override
  String settingsJournalSize(String size) {
    return 'Journal: $size';
  }

  @override
  String settingsRecordsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Datensätze',
      one: '1 Datensatz',
    );
    return '$_temp0';
  }

  @override
  String get settingsFoodOrigin => 'Ursprung der Lebensmittel-API';

  @override
  String get settingsFoodOriginNone => 'Nicht konfiguriert';

  @override
  String get settingsRecoveryWarnings => 'Hinweise zur Datenwiederherstellung';

  @override
  String get settingsDataDir => 'Datenverzeichnis';

  @override
  String get settingsKeyWrap => 'Schlüsselhülle vorhanden';

  @override
  String get settingsKeystore => 'Schlüsselspeicher';

  @override
  String get goalsTitle => 'Tagesziele';

  @override
  String get goalsWater => 'Wasser (ml)';

  @override
  String get goalsEnergy => 'Kalorien (kcal)';

  @override
  String get goalsProtein => 'Protein (g)';

  @override
  String get goalsCarbohydrates => 'Kohlenhydrate (g)';

  @override
  String get goalsFat => 'Fett (g)';

  @override
  String get goalsClear => 'Ziel entfernen';

  @override
  String get goalsSaved => 'Ziele gespeichert';

  @override
  String get goalsInvalid =>
      'Bitte eine Zahl größer 0 eingeben oder das Feld leeren.';

  @override
  String get goalsHint =>
      'Ohne Ziel wird kein Fortschritt angezeigt. Ziele sind keine Empfehlung der App.';

  @override
  String get dataExportTitle => 'Daten exportieren';

  @override
  String get dataExportConfirm =>
      'Der Export enthält alle Daten im Klartext. Speichern Sie die Datei an einem sicheren Ort.';

  @override
  String get dataExportAction => 'Export speichern';

  @override
  String dataExportDone(String name) {
    return 'Export gespeichert: $name';
  }

  @override
  String get dataExportCancelled => 'Export abgebrochen.';

  @override
  String get dataExportWorking => 'Export wird erstellt …';

  @override
  String get dataImportTitle => 'Daten importieren';

  @override
  String get dataImportFile => 'Datei wählen';

  @override
  String get dataImportConfirm =>
      'Der Import ersetzt den gesamten lokalen Datenbestand. Fortfahren?';

  @override
  String get dataImportReplace => 'Bestand ersetzen';

  @override
  String dataImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Datensätze übernommen',
      one: '1 Datensatz übernommen',
    );
    return '$_temp0';
  }

  @override
  String dataImportRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Datensätze abgelehnt',
      one: '1 Datensatz abgelehnt',
    );
    return '$_temp0';
  }

  @override
  String dataImportWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Hinweise',
      one: '1 Hinweis',
    );
    return '$_temp0';
  }

  @override
  String get dataImportCancelled => 'Import abgebrochen.';

  @override
  String get dataImportWorking => 'Import läuft …';

  @override
  String dataImportSelected(String name) {
    return 'Gewählt: $name';
  }

  @override
  String get dataImportSummary => 'Ergebnis des Imports';

  @override
  String get dataBackupTitle => 'Sicherung erstellen';

  @override
  String get dataBackupPassphrase => 'Passphrase';

  @override
  String get dataBackupPassphraseConfirm => 'Passphrase wiederholen';

  @override
  String get dataBackupPassphraseHint =>
      'Mindestens 8 Zeichen. Ohne die Passphrase lässt sich die Sicherung nicht wiederherstellen.';

  @override
  String get dataBackupPassphraseMismatch =>
      'Die Passphrasen stimmen nicht überein.';

  @override
  String get dataBackupPassphraseShort =>
      'Die Passphrase muss mindestens 8 Zeichen lang sein.';

  @override
  String get dataBackupWorking => 'Sicherung wird erstellt …';

  @override
  String dataBackupDone(String name) {
    return 'Sicherung gespeichert: $name';
  }

  @override
  String get dataBackupCancelled => 'Sicherung abgebrochen.';

  @override
  String get dataBackupAction => 'Sicherung speichern';

  @override
  String get dataRestoreTitle => 'Sicherung wiederherstellen';

  @override
  String get dataRestorePassphrase => 'Passphrase der Sicherung';

  @override
  String get dataRestoreWorking => 'Sicherung wird geprüft …';

  @override
  String dataRestoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Datensätze',
      one: '1 Datensatz',
    );
    return 'Sicherung wiederhergestellt: $_temp0';
  }

  @override
  String get dataRestoreWrongPassphrase =>
      'Die Passphrase ist falsch oder die Sicherung wurde verändert.';

  @override
  String get dataRestoreInvalid =>
      'Die Datei ist keine gültige MorphHealth-Sicherung.';

  @override
  String get dataRestoreAction => 'Sicherung wiederherstellen';

  @override
  String get dataRestoreCancelled => 'Wiederherstellung abgebrochen.';

  @override
  String get dataRestoreConfirm =>
      'Die Wiederherstellung ersetzt den gesamten lokalen Datenbestand. Fortfahren?';

  @override
  String get dataDeleteTitle => 'Alle Daten löschen';

  @override
  String get dataDeleteWarning =>
      'Alle Einträge, Lebensmittel, Perioden, Gewichte, Symptome und Einstellungen werden gelöscht. Der Datenschlüssel wird vernichtet. Das lässt sich nicht rückgängig machen.';

  @override
  String dataDeleteType(String word) {
    return 'Geben Sie $word ein, um zu bestätigen.';
  }

  @override
  String get dataDeleteWord => 'LÖSCHEN';

  @override
  String get dataDeleteDone => 'Alle Daten wurden gelöscht.';

  @override
  String get dataDeleteWorking => 'Daten werden gelöscht …';

  @override
  String get dataDeleteAction => 'Endgültig löschen';

  @override
  String get errorTitle => 'Fehler';

  @override
  String get errorGeneric => 'Es ist ein Fehler aufgetreten.';

  @override
  String get errorInvalidInput => 'Die Eingabe ist ungültig.';

  @override
  String get errorNotFound => 'Der Eintrag wurde nicht gefunden.';

  @override
  String get errorDuplicate => 'Ein solcher Eintrag existiert bereits.';

  @override
  String get errorOverlap =>
      'Die Periode überschneidet sich mit einer bereits erfassten Periode.';

  @override
  String get errorStorage => 'Der lokale Speicher meldet einen Fehler.';

  @override
  String get errorWrongKey =>
      'Der Datenschlüssel passt nicht zum Datenbestand.';

  @override
  String get errorNetwork =>
      'Die Verbindung zur Lebensmitteldatenbank ist fehlgeschlagen.';

  @override
  String get errorApi => 'Die Lebensmitteldatenbank hat einen Fehler gemeldet.';

  @override
  String get errorProductNotFound => 'Das Produkt wurde nicht gefunden.';

  @override
  String get errorOnlineDisabled => 'Die Online-Suche ist deaktiviert.';

  @override
  String get errorImportInvalid =>
      'Das Dokument ist kein gültiger MorphHealth-Export.';

  @override
  String get errorUnsupportedVersion =>
      'Die Version des Dokuments wird nicht unterstützt.';

  @override
  String get errorDocumentTooLarge => 'Die Datei ist zu groß.';

  @override
  String get errorIo =>
      'Beim Lesen oder Schreiben der Datei ist ein Fehler aufgetreten.';

  @override
  String get errorNoPicker =>
      'Auf dem Gerät ist keine Dokumentauswahl verfügbar.';

  @override
  String get errorKeyMissing =>
      'Der Datenschlüssel fehlt, obwohl ein Datenbestand vorhanden ist.';

  @override
  String get errorKeyUnavailable =>
      'Der Schlüssel des Android Keystore ist nicht verfügbar.';

  @override
  String get errorKeyUnwrapFailed =>
      'Der Datenschlüssel konnte nicht entschlüsselt werden.';

  @override
  String get errorKeystoreUnavailable =>
      'Der Android Keystore konnte keinen Schlüssel erzeugen.';

  @override
  String get errorBackupInvalid =>
      'Die Datei ist keine gültige MorphHealth-Sicherung.';

  @override
  String get errorBackupWrongPassphrase =>
      'Die Passphrase ist falsch oder die Sicherung wurde verändert.';

  @override
  String get errorStartTitle => 'MorphHealth konnte nicht starten';

  @override
  String get errorStartHint =>
      'Der lokale Datenbestand lässt sich nicht öffnen. Wenn Sie keine Sicherung haben, können Sie neu beginnen. Der vorhandene Bestand wird dabei gelöscht.';

  @override
  String get errorStartFresh => 'Daten löschen und neu beginnen';

  @override
  String get errorStartFreshConfirm =>
      'Der vorhandene Datenbestand wird endgültig gelöscht. Fortfahren?';

  @override
  String get errorDetails => 'Technische Details';

  @override
  String get recoveryWarningsTitle => 'Hinweise zur Datenwiederherstellung';

  @override
  String get recoveryWarningsHint =>
      'Beim Öffnen des Datenbestands wurden beschädigte Zeilen entfernt.';

  @override
  String get bootOpening => 'Datenbestand wird geöffnet …';

  @override
  String get bootPreparingKey => 'Datenschlüssel wird vorbereitet …';

  @override
  String get licenseOff =>
      'Lebensmitteldaten stammen aus Open Food Facts (Open Database License, ODbL).';
}
