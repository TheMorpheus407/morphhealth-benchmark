import 'package:flutter/material.dart';

import '../core/models/food_item.dart';
import '../core/models/local_date.dart';
import '../core/models/meal_entry.dart';
import '../core/models/nutrients.dart';
import '../core/models/period_record.dart';
import '../core/models/user_preferences.dart';
import '../core/services/cycle_service.dart';

/// Complete bilingual localization for German (`de`, default) and English (`en`) (P02).
class AppLocalizations {
  const AppLocalizations(this.languageCode);

  final String languageCode;

  bool get isEn => languageCode == 'en';
  bool get isDe => !isEn;

  static AppLocalizations of(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return AppLocalizations(code == 'en' ? 'en' : 'de');
  }

  String t(String de, String en) => isEn ? en : de;

  // App & Navigation
  String get appTitle => 'MorphHealth';
  String get navOverview => t('Übersicht', 'Overview');
  String get navNutrition => t('Ernährung', 'Nutrition');
  String get navCycle => t('Zyklus', 'Cycle');
  String get navBody => t('Körper', 'Body');
  String get navHistory => t('Historie', 'History');
  String get settings => t('Einstellungen', 'Settings');

  // Common Actions & Labels
  String get today => t('Heute', 'Today');
  String get yesterday => t('Gestern', 'Yesterday');
  String get save => t('Speichern', 'Save');
  String get cancel => t('Abbrechen', 'Cancel');
  String get delete => t('Löschen', 'Delete');
  String get edit => t('Bearbeiten', 'Edit');
  String get add => t('Hinzufügen', 'Add');
  String get close => t('Schließen', 'Close');
  String get confirm => t('Bestätigen', 'Confirm');
  String get search => t('Suchen', 'Search');
  String get reset => t('Zurücksetzen', 'Reset');
  String get optional => t('Optional', 'Optional');
  String get note => t('Notiz', 'Note');
  String get date => t('Datum', 'Date');
  String get time => t('Uhrzeit', 'Time');
  String get details => t('Details', 'Details');
  String get dayDetail => t('Tagesdetail', 'Day detail');
  String get openDayDetail => t('Tagesdetail öffnen', 'Open day detail');
  String get noEntriesYet => t('Noch keine Einträge', 'No entries yet');
  String get noDataForDay =>
      t('Für diesen Tag gibt es noch keine Einträge.', 'No entries recorded for this day yet.');
  String get deleteConfirmTitle => t('Eintrag löschen?', 'Delete entry?');
  String get deleteConfirmBody =>
      t('Dieser Eintrag wird dauerhaft aus dem lokalen Bestand entfernt.',
          'This entry will be permanently removed from local storage.');
  String get days7 => t('7 Tage', '7 days');
  String get days28 => t('28 Tage', '28 days');
  String get days90 => t('90 Tage', '90 days');
  String get allTime => t('Alle', 'All');
  String get average => t('Durchschnitt', 'Average');
  String get maximum => t('Maximum', 'Maximum');
  String get minimum => t('Minimum', 'Minimum');
  String get total => t('Gesamt', 'Total');
  String get showAll => t('Alle anzeigen', 'Show all');
  String get showLess => t('Weniger anzeigen', 'Show less');

  // Modules
  String moduleName(HealthModule m) => switch (m) {
        HealthModule.nutrition => t('Ernährung', 'Nutrition'),
        HealthModule.cycle => t('Zyklus', 'Cycle'),
        HealthModule.weight => t('Gewicht', 'Weight'),
        HealthModule.symptoms => t('Symptome', 'Symptoms'),
      };

  // Overview
  String get quickCapture => t('Schnellerfassung', 'Quick entry');
  String get visibleAreas => t('Sichtbare Bereiche', 'Visible areas');
  String get noVisibleAreasHint => t(
        'Alle Bereiche sind derzeit ausgeblendet. Wähle aus, welche Bereiche du nutzen möchtest.',
        'All areas are currently hidden. Choose which areas you want to use.',
      );
  String get chooseAreas => t('Bereiche wählen', 'Choose areas');

  // Nutrition
  String get nutritionDiary => t('Ernährungstagebuch', 'Nutrition diary');
  String get addFood => t('Lebensmittel hinzufügen', 'Add food');
  String get searchFoods => t('Lebensmittel suchen', 'Search foods');
  String get barcodeLookup => t('Barcode-Suche', 'Barcode lookup');
  String get barcodeNumber => t('Barcode-Nummer', 'Barcode number');
  String get customFoods => t('Eigene', 'Custom');
  String get favorites => t('Favoriten', 'Favorites');
  String get recentLogs => t('Zuletzt', 'Recent');
  String get onlineSearch => t('Online-Suche', 'Online search');
  String get onlineSearchDisabled => t(
        'Die Online-Lebensmittelsuche ist in den Einstellungen deaktiviert.',
        'Online food search is turned off in Settings.',
      );
  String get enableOnlineSearch =>
      t('Online-Suche aktivieren', 'Enable online search');
  String get createCustomFood =>
      t('Eigenes Lebensmittel anlegen', 'Create custom food');
  String get editCustomFood =>
      t('Eigenes Lebensmittel bearbeiten', 'Edit custom food');
  String get foodName => t('Name des Lebensmittels', 'Food name');
  String get brand => t('Marke', 'Brand');
  String get baseReference => t('Bezugsgröße', 'Reference base');
  String get per100g => t('pro 100 g', 'per 100 g');
  String get per100ml => t('pro 100 ml', 'per 100 ml');
  String get servingSize => t('Portionsgröße', 'Serving size');
  String get servingLabel => t('Portionsbezeichnung', 'Serving label');
  String get amount => t('Menge', 'Amount');
  String get unit => t('Einheit', 'Unit');
  String get meal => t('Mahlzeit', 'Meal');
  String get logAgain => t('Erneut erfassen', 'Log again');
  String get relogged => t('Erneut erfasst', 'Logged again');
  String get water => t('Wasser', 'Water');
  String get caffeine => t('Koffein', 'Caffeine');
  String get addWater => t('Wasser hinzufügen', 'Add water');
  String get addCaffeine => t('Koffein hinzufügen', 'Add caffeine');
  String get customAmount => t('Eigene Menge', 'Custom amount');
  String get caffeineSourceLabel =>
      t('Getränk / Quelle (optional)', 'Drink / source (optional)');
  String get dailyGoals => t('Freiwillige Tagesziele', 'Voluntary daily goals');
  String get dailyGoalsSubtitle => t(
        'Alle Ziele sind freiwillig. Leere Felder bleiben unbewertet.',
        'All goals are optional. Blank fields remain unmeasured.',
      );
  String get allNutrients => t('Alle Nährstoffe (31)', 'All nutrients (31)');
  String get nutritionTrends => t('Nährstoffverlauf', 'Nutrient trend');
  String get selectNutrient => t('Nährstoff wählen', 'Select nutrient');
  String get loadMore => t('Mehr laden', 'Load more');
  String get productNotFound =>
      t('Kein Produkt zu diesem Barcode gefunden.', 'No product found for this barcode.');
  String get noSearchResults =>
      t('Keine Treffer gefunden.', 'No results found.');
  String get openFoodFactsHint => t(
        'Suche nach Produktnamen oder gib eine Barcode-Nummer ein (Open Food Facts).',
        'Search by product name or enter a barcode number (Open Food Facts).',
      );
  String get foodAndAddedCaffeine => t(
        'Aus Lebensmitteln & zusätzlich erfasst',
        'From foods & standalone entries',
      );

  String mealTypeName(MealType type) => switch (type) {
        MealType.breakfast => t('Frühstück', 'Breakfast'),
        MealType.lunch => t('Mittagessen', 'Lunch'),
        MealType.dinner => t('Abendessen', 'Dinner'),
        MealType.snack => 'Snack',
      };

  String amountUnitName(AmountUnit u) => switch (u) {
        AmountUnit.g => t('Gramm (g)', 'Grams (g)'),
        AmountUnit.ml => t('Milliliter (ml)', 'Milliliters (ml)'),
        AmountUnit.serving => t('Portion', 'Serving'),
      };

  String amountUnitShort(AmountUnit u) => switch (u) {
        AmountUnit.g => 'g',
        AmountUnit.ml => 'ml',
        AmountUnit.serving => t('Port.', 'serv.'),
      };

  String nutrientGroupName(NutrientGroup g) => switch (g) {
        NutrientGroup.energyAndMacros => t('Energie & Makronährstoffe', 'Energy & Macronutrients'),
        NutrientGroup.extended => t('Weitere Angaben', 'Additional nutrients'),
        NutrientGroup.vitamins => t('Vitamine (13)', 'Vitamins (13)'),
        NutrientGroup.minerals => t('Mineralstoffe (8)', 'Minerals (8)'),
      };

  String nutrientName(NutrientKey key) => switch (key) {
        NutrientKey.caloriesKcal => t('Kalorien', 'Calories'),
        NutrientKey.proteinG => t('Protein', 'Protein'),
        NutrientKey.carbsG => t('Kohlenhydrate', 'Carbohydrates'),
        NutrientKey.fatG => t('Fett', 'Fat'),
        NutrientKey.saturatedFatG => t('Gesättigte Fettsäuren', 'Saturated fat'),
        NutrientKey.sugarsG => t('Zucker', 'Sugars'),
        NutrientKey.fiberG => t('Ballaststoffe', 'Fiber'),
        NutrientKey.saltG => t('Salz', 'Salt'),
        NutrientKey.sodiumMg => t('Natrium', 'Sodium'),
        NutrientKey.caffeineMg => t('Koffein', 'Caffeine'),
        NutrientKey.vitaminAUg => 'Vitamin A',
        NutrientKey.vitaminCMg => 'Vitamin C',
        NutrientKey.vitaminDUg => 'Vitamin D',
        NutrientKey.vitaminEMg => 'Vitamin E',
        NutrientKey.vitaminKUg => 'Vitamin K',
        NutrientKey.vitaminB1Mg => t('Vitamin B1 (Thiamin)', 'Vitamin B1 (Thiamin)'),
        NutrientKey.vitaminB2Mg => t('Vitamin B2 (Riboflavin)', 'Vitamin B2 (Riboflavin)'),
        NutrientKey.vitaminB3Mg => t('Vitamin B3 (Niacin)', 'Vitamin B3 (Niacin)'),
        NutrientKey.vitaminB5Mg => t('Vitamin B5 (Pantothensäure)', 'Vitamin B5 (Pantothenic acid)'),
        NutrientKey.vitaminB6Mg => 'Vitamin B6',
        NutrientKey.vitaminB7Ug => t('Vitamin B7 (Biotin)', 'Vitamin B7 (Biotin)'),
        NutrientKey.vitaminB9Ug => t('Vitamin B9 (Folsäure)', 'Vitamin B9 (Folate)'),
        NutrientKey.vitaminB12Ug => 'Vitamin B12',
        NutrientKey.calciumMg => t('Kalzium', 'Calcium'),
        NutrientKey.ironMg => t('Eisen', 'Iron'),
        NutrientKey.magnesiumMg => 'Magnesium',
        NutrientKey.potassiumMg => t('Kalium', 'Potassium'),
        NutrientKey.zincMg => t('Zink', 'Zinc'),
        NutrientKey.seleniumUg => t('Selen', 'Selenium'),
        NutrientKey.iodineUg => t('Jod', 'Iodine'),
        NutrientKey.phosphorusMg => t('Phosphor', 'Phosphorus'),
      };

  // Cycle
  String get periodTracker => t('Periodentracker', 'Period tracker');
  String get personalEstimate =>
      t('Persönliche Einschätzung', 'Personal estimate');
  String get whyThisEstimate =>
      t('Wie entsteht diese Einschätzung?', 'How is this estimate calculated?');
  String get journalOnlyMode =>
      t('Nur als Tagebuch verwenden', 'Use as journal only');
  String get journalOnlySubtitle => t(
        'Blendet Vorhersagen und Planungsfenster aus und zeigt nur deine eigenen Einträge.',
        'Hides forecasts and planning windows and shows only your own entries.',
      );
  String get logPeriod => t('Periode eintragen', 'Record period');
  String get editPeriod => t('Periode bearbeiten', 'Edit period');
  String get periodStart => t('Beginn', 'Start date');
  String get periodEnd => t('Ende (optional / laufend)', 'End date (optional / ongoing)');
  String get ongoing => t('Laufend', 'Ongoing');
  String get endPeriodToday => t('Periode heute beenden', 'End period today');
  String get startPeriodToday => t('Periode heute beginnen', 'Start period today');
  String get bleedingStrength => t('Blutungsstärke', 'Bleeding intensity');
  String get cycleHistory => t('Zyklushistorie', 'Cycle history');
  String get cycleLength => t('Zykluslänge', 'Cycle length');
  String get periodDuration => t('Blutungsdauer', 'Period duration');
  String get planningWindow => t('Planungsfenster', 'Planning window');
  String get cycleDay => t('Zyklustag', 'Cycle day');
  String get dayContext => t('Tageskontext', 'Day context');
  String get symptomsForDay => t('Symptome an diesem Tag', 'Symptoms on this day');
  String get excludedGapTag => t('Lücke / Ausreißer', 'Gap / outlier');

  String flowName(FlowIntensity flow) => switch (flow) {
        FlowIntensity.none => t('Keine', 'None'),
        FlowIntensity.spotting => t('Spotting', 'Spotting'),
        FlowIntensity.light => t('Leicht', 'Light'),
        FlowIntensity.medium => t('Mittel', 'Medium'),
        FlowIntensity.heavy => t('Stark', 'Heavy'),
      };

  String confidenceName(ForecastConfidence c) => switch (c) {
        ForecastConfidence.none => t('Keine Daten', 'No data'),
        ForecastConfidence.veryLow => t('Grobe Orientierung', 'Provisional'),
        ForecastConfidence.low => t('Gering', 'Low'),
        ForecastConfidence.medium => t('Mittel', 'Medium'),
        ForecastConfidence.high => t('Hoch', 'High'),
      };

  String forecastHeadline(CycleForecast f) {
    if (f.status == CycleForecastStatus.insufficientData) {
      return t('Noch keine Perioden erfasst', 'No periods recorded yet');
    }
    if (f.isOngoingPeriod) {
      return t(
        'Aktuelle Periode · Tag ${f.currentCycleDay ?? 1}',
        'Current period · Day ${f.currentCycleDay ?? 1}',
      );
    }
    final days = f.daysUntilPredictedStart;
    if (days == null) return personalEstimate;
    if (days > 0) {
      return t(
        'Nächste Periode voraussichtlich in $days ${days == 1 ? 'Tag' : 'Tagen'}',
        'Next period estimated in $days ${days == 1 ? 'day' : 'days'}',
      );
    }
    if (days == 0) {
      return t(
        'Voraussichtlicher Beginn heute',
        'Estimated start today',
      );
    }
    final over = -days;
    return t(
      'Schätzung vor $over ${over == 1 ? 'Tag' : 'Tagen'} erreicht',
      'Estimate passed $over ${over == 1 ? 'day' : 'days'} ago',
    );
  }

  // Weight & Symptoms
  String get weight => t('Gewicht', 'Weight');
  String get addWeight => t('Gewicht eintragen', 'Add weight');
  String get editWeight => t('Gewicht bearbeiten', 'Edit weight');
  String get weightTrend => t('Gewichtsverlauf', 'Weight trend');
  String get weightUnit => t('Gewichtseinheit', 'Weight unit');
  String get symptoms => t('Symptome', 'Symptoms');
  String get addSymptom => t('Symptom erfassen', 'Log symptom');
  String get editSymptom => t('Symptom bearbeiten', 'Edit symptom');
  String get symptomName => t('Symptomname', 'Symptom name');
  String get symptomNameHint =>
      t('z. B. Kopfschmerzen, Müdigkeit, Krämpfe', 'e.g. Headache, Fatigue, Cramps');
  String get intensity => t('Intensität', 'Intensity');
  String get symptomTrend => t('Symptomverlauf', 'Symptom trend');
  String get selectSymptom => t('Symptom auswählen', 'Select symptom');

  // History
  String get searchHistoryHint =>
      t('Suche in Lebensmitteln, Symptomen, Notizen…', 'Search foods, symptoms, notes…');
  String get dateRange => t('Zeitraum', 'Date range');
  String get clearFilters => t('Filter löschen', 'Clear filters');
  String resultsCount(int count) => t(
        '$count ${count == 1 ? 'Eintrag' : 'Einträge'}',
        '$count ${count == 1 ? 'entry' : 'entries'}',
      );

  // Settings, Privacy, Backup & Data
  String get language => t('Sprache', 'Language');
  String get german => 'Deutsch';
  String get english => 'English';
  String get appearance => t('Darstellung', 'Appearance');
  String get themeSystem => t('System', 'System');
  String get themeLight => t('Hell', 'Light');
  String get themeDark => t('Dunkel', 'Dark');
  String get modulesSection => t('Sichtbare Bereiche', 'Visible areas');
  String get foodApiSection => t('Open Food Facts', 'Open Food Facts');
  String get foodApiServer => t('Datenquelle (HTTPS)', 'Data source (HTTPS)');
  String get privacyAndData => t('Daten, Sicherung & Privatsphäre', 'Data, backup & privacy');
  String get localEncryptedNote => t(
        'Alle persönlichen Daten bleiben lokal auf diesem Gerät und sind mit AES-256-GCM verschlüsselt. Kein Konto, keine Werbung, keine Telemetrie.',
        'All personal data stays locally on this device and is encrypted with AES-256-GCM. No account, no ads, no telemetry.',
      );
  String get encryptedBackup => t('Verschlüsselte Sicherung (.mhbackup)', 'Encrypted backup (.mhbackup)');
  String get createBackup => t('Sicherung erstellen', 'Create backup');
  String get restoreBackup => t('Sicherung wiederherstellen', 'Restore backup');
  String get portableJson => t('Portabler Datenexport / -import (JSON)', 'Portable export / import (JSON)');
  String get exportJson => t('JSON exportieren', 'Export JSON');
  String get importJson => t('JSON importieren', 'Import JSON');
  String get plaintextWarningTitle =>
      t('Unverschlüsselter JSON-Export', 'Unencrypted JSON export');
  String get plaintextWarningBody => t(
        'Der portable JSON-Export speichert deine Gesundheitsdaten unverschlüsselt als lesbare Datei. Für geschützte Sicherungen nutze bitte die passphrasengeschützte Sicherung (.mhbackup). Möchtest du fortfahren?',
        'Portable JSON export saves your health data unencrypted in readable form. For protected backups, use the passphrase-encrypted backup (.mhbackup). Do you want to continue?',
      );
  String get importReplaceWarningTitle =>
      t('Vorhandenen Datenbestand ersetzen?', 'Replace existing local data?');
  String get importReplaceWarningBody => t(
        'Der Import ersetzt den gesamten aktuellen lokalen Datenbestand durch den Inhalt der gewählten Datei.',
        'Importing replaces your entire current local dataset with the contents of the chosen file.',
      );
  String get passphrase => t('Passphrase', 'Passphrase');
  String get confirmPassphrase => t('Passphrase bestätigen', 'Confirm passphrase');
  String get passphraseMinHint => t(
        'Mindestens 8 Zeichen für neue Sicherungen.',
        'At least 8 characters for new backups.',
      );
  String get passphraseMismatch =>
      t('Die Passphrasen stimmen nicht überein.', 'Passphrases do not match.');
  String get deleteAllData => t('Alle lokalen Daten löschen', 'Delete all local data');
  String get deleteAllDataTitle =>
      t('Gesamten Datenbestand unwiderruflich löschen?', 'Permanently delete all local data?');
  String get deleteAllDataBody => t(
        'Alle Tagebucheinträge, eigenen Lebensmittel, Zyklusdaten, Gewichte, Symptome und Einstellungen werden sicher gelöscht und der lokale Schlüssel wird erneuert.',
        'All diary entries, custom foods, cycle records, weights, symptoms, and settings will be securely erased and the local encryption key rotated.',
      );
  String get deleteAllSuccess =>
      t('Alle lokalen Daten wurden gelöscht.', 'All local data has been deleted.');

  // Date & Number formatting helpers
  String formatDate(LocalDate d) {
    if (isDe) {
      return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    }
    return d.toIsoString();
  }

  String formatShortDate(LocalDate d) {
    if (isDe) {
      return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.';
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}';
  }

  String formatMonthYear(int year, int month) {
    const deMonths = [
      'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni',
      'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember',
    ];
    const enMonths = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    final name = (isEn ? enMonths : deMonths)[month - 1];
    return '$name $year';
  }

  List<String> get weekdayShortLabels => isEn
      ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
      : const ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

  String formatNumber(double value, {int decimals = 1}) {
    final fixed = value.toStringAsFixed(decimals);
    final trimmed = decimals > 0
        ? fixed.replaceFirst(RegExp(r'\.?0+$'), '')
        : fixed;
    return isDe ? trimmed.replaceAll('.', ',') : trimmed;
  }

  String formatNutrientValue(NutrientKey key, double value) {
    return '${formatNumber(value, decimals: key.displayDecimals)} ${key.unit}';
  }
}
