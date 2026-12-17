import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'MorphHealth'**
  String get appTitle;

  /// No description provided for @commonSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get commonSave;

  /// No description provided for @commonCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get commonAdd;

  /// No description provided for @commonClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get commonClose;

  /// No description provided for @commonBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get commonBack;

  /// No description provided for @commonDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get commonDone;

  /// No description provided for @commonToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get commonToday;

  /// No description provided for @commonYesterday.
  ///
  /// In de, this message translates to:
  /// **'Gestern'**
  String get commonYesterday;

  /// No description provided for @commonTomorrow.
  ///
  /// In de, this message translates to:
  /// **'Morgen'**
  String get commonTomorrow;

  /// No description provided for @commonYes.
  ///
  /// In de, this message translates to:
  /// **'Ja'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In de, this message translates to:
  /// **'Nein'**
  String get commonNo;

  /// No description provided for @commonOk.
  ///
  /// In de, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonSearch.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get commonSearch;

  /// No description provided for @commonClear.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get commonClear;

  /// No description provided for @commonNone.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get commonNone;

  /// No description provided for @commonUnknown.
  ///
  /// In de, this message translates to:
  /// **'Unbekannt'**
  String get commonUnknown;

  /// No description provided for @commonNote.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get commonNote;

  /// No description provided for @commonNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get commonNotes;

  /// No description provided for @commonDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get commonDate;

  /// No description provided for @commonTime.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit'**
  String get commonTime;

  /// No description provided for @commonTimeNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne Uhrzeit'**
  String get commonTimeNone;

  /// No description provided for @commonAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get commonAll;

  /// No description provided for @commonMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get commonMore;

  /// No description provided for @commonLoading.
  ///
  /// In de, this message translates to:
  /// **'Wird geladen …'**
  String get commonLoading;

  /// No description provided for @commonRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get commonRetry;

  /// No description provided for @commonOpen.
  ///
  /// In de, this message translates to:
  /// **'Öffnen'**
  String get commonOpen;

  /// No description provided for @commonDetails.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get commonDetails;

  /// No description provided for @commonChange.
  ///
  /// In de, this message translates to:
  /// **'Ändern'**
  String get commonChange;

  /// No description provided for @commonRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get commonRemove;

  /// No description provided for @commonApply.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get commonApply;

  /// No description provided for @commonNotSet.
  ///
  /// In de, this message translates to:
  /// **'Nicht gesetzt'**
  String get commonNotSet;

  /// No description provided for @commonOptional.
  ///
  /// In de, this message translates to:
  /// **'optional'**
  String get commonOptional;

  /// No description provided for @commonConfirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get commonConfirm;

  /// No description provided for @commonContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get commonContinue;

  /// No description provided for @commonNoEntries.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Einträge'**
  String get commonNoEntries;

  /// No description provided for @commonNothingFound.
  ///
  /// In de, this message translates to:
  /// **'Nichts gefunden'**
  String get commonNothingFound;

  /// No description provided for @commonPreviousDay.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Tag'**
  String get commonPreviousDay;

  /// No description provided for @commonNextDay.
  ///
  /// In de, this message translates to:
  /// **'Nächster Tag'**
  String get commonNextDay;

  /// No description provided for @commonPickDate.
  ///
  /// In de, this message translates to:
  /// **'Datum wählen'**
  String get commonPickDate;

  /// No description provided for @commonPickTime.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit wählen'**
  String get commonPickTime;

  /// No description provided for @commonDeleteConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Eintrag löschen?'**
  String get commonDeleteConfirmTitle;

  /// No description provided for @commonDeleteConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Dieser Eintrag wird dauerhaft entfernt.'**
  String get commonDeleteConfirmMessage;

  /// No description provided for @commonSaved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get commonSaved;

  /// No description provided for @commonDeleted.
  ///
  /// In de, this message translates to:
  /// **'Gelöscht'**
  String get commonDeleted;

  /// No description provided for @commonError.
  ///
  /// In de, this message translates to:
  /// **'Fehler'**
  String get commonError;

  /// No description provided for @commonWarning.
  ///
  /// In de, this message translates to:
  /// **'Hinweis'**
  String get commonWarning;

  /// No description provided for @commonRequired.
  ///
  /// In de, this message translates to:
  /// **'Pflichtfeld'**
  String get commonRequired;

  /// No description provided for @commonInvalidNumber.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine gültige Zahl eingeben.'**
  String get commonInvalidNumber;

  /// No description provided for @commonInvalidDate.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein gültiges Datum eingeben.'**
  String get commonInvalidDate;

  /// No description provided for @commonUnitGram.
  ///
  /// In de, this message translates to:
  /// **'g'**
  String get commonUnitGram;

  /// No description provided for @commonUnitMilliliter.
  ///
  /// In de, this message translates to:
  /// **'ml'**
  String get commonUnitMilliliter;

  /// No description provided for @commonUnitPortion.
  ///
  /// In de, this message translates to:
  /// **'Portion'**
  String get commonUnitPortion;

  /// No description provided for @commonUnitPortions.
  ///
  /// In de, this message translates to:
  /// **'Portionen'**
  String get commonUnitPortions;

  /// No description provided for @commonPer100g.
  ///
  /// In de, this message translates to:
  /// **'je 100 g'**
  String get commonPer100g;

  /// No description provided for @commonPer100ml.
  ///
  /// In de, this message translates to:
  /// **'je 100 ml'**
  String get commonPer100ml;

  /// No description provided for @commonPerPortion.
  ///
  /// In de, this message translates to:
  /// **'je Portion'**
  String get commonPerPortion;

  /// No description provided for @commonKcal.
  ///
  /// In de, this message translates to:
  /// **'kcal'**
  String get commonKcal;

  /// No description provided for @commonMg.
  ///
  /// In de, this message translates to:
  /// **'mg'**
  String get commonMg;

  /// No description provided for @commonMicrogram.
  ///
  /// In de, this message translates to:
  /// **'µg'**
  String get commonMicrogram;

  /// No description provided for @commonKilogram.
  ///
  /// In de, this message translates to:
  /// **'kg'**
  String get commonKilogram;

  /// No description provided for @commonPound.
  ///
  /// In de, this message translates to:
  /// **'lb'**
  String get commonPound;

  /// No description provided for @commonDay.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get commonDay;

  /// No description provided for @commonDays.
  ///
  /// In de, this message translates to:
  /// **'Tage'**
  String get commonDays;

  /// No description provided for @commonWeek.
  ///
  /// In de, this message translates to:
  /// **'Woche'**
  String get commonWeek;

  /// No description provided for @commonMonth.
  ///
  /// In de, this message translates to:
  /// **'Monat'**
  String get commonMonth;

  /// No description provided for @commonYear.
  ///
  /// In de, this message translates to:
  /// **'Jahr'**
  String get commonYear;

  /// No description provided for @commonNoData.
  ///
  /// In de, this message translates to:
  /// **'Keine Daten'**
  String get commonNoData;

  /// No description provided for @commonShowMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr anzeigen'**
  String get commonShowMore;

  /// No description provided for @commonShowLess.
  ///
  /// In de, this message translates to:
  /// **'Weniger anzeigen'**
  String get commonShowLess;

  /// No description provided for @commonMenu.
  ///
  /// In de, this message translates to:
  /// **'Menü'**
  String get commonMenu;

  /// No description provided for @navOverview.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get navOverview;

  /// No description provided for @navNutrition.
  ///
  /// In de, this message translates to:
  /// **'Ernährung'**
  String get navNutrition;

  /// No description provided for @navCycle.
  ///
  /// In de, this message translates to:
  /// **'Zyklus'**
  String get navCycle;

  /// No description provided for @navWeight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get navWeight;

  /// No description provided for @navSymptoms.
  ///
  /// In de, this message translates to:
  /// **'Symptome'**
  String get navSymptoms;

  /// No description provided for @navHistory.
  ///
  /// In de, this message translates to:
  /// **'Historie'**
  String get navHistory;

  /// No description provided for @navSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get navSettings;

  /// No description provided for @navTrends.
  ///
  /// In de, this message translates to:
  /// **'Verläufe'**
  String get navTrends;

  /// No description provided for @navDayDetail.
  ///
  /// In de, this message translates to:
  /// **'Tagesdetail'**
  String get navDayDetail;

  /// No description provided for @areaNutrition.
  ///
  /// In de, this message translates to:
  /// **'Ernährung'**
  String get areaNutrition;

  /// No description provided for @areaCycle.
  ///
  /// In de, this message translates to:
  /// **'Zyklus'**
  String get areaCycle;

  /// No description provided for @areaWeight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get areaWeight;

  /// No description provided for @areaSymptoms.
  ///
  /// In de, this message translates to:
  /// **'Symptome'**
  String get areaSymptoms;

  /// No description provided for @areaNutritionDesc.
  ///
  /// In de, this message translates to:
  /// **'Ernährungstagebuch mit Open Food Facts'**
  String get areaNutritionDesc;

  /// No description provided for @areaCycleDesc.
  ///
  /// In de, this message translates to:
  /// **'Perioden, Blutung und persönliche Einschätzung'**
  String get areaCycleDesc;

  /// No description provided for @areaWeightDesc.
  ///
  /// In de, this message translates to:
  /// **'Gewicht in kg oder lb'**
  String get areaWeightDesc;

  /// No description provided for @areaSymptomsDesc.
  ///
  /// In de, this message translates to:
  /// **'Symptome mit Intensität von 0 bis 10'**
  String get areaSymptomsDesc;

  /// No description provided for @overviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get overviewTitle;

  /// No description provided for @overviewDayDetail.
  ///
  /// In de, this message translates to:
  /// **'Tagesdetail öffnen'**
  String get overviewDayDetail;

  /// No description provided for @overviewTrends.
  ///
  /// In de, this message translates to:
  /// **'Verläufe ansehen'**
  String get overviewTrends;

  /// No description provided for @overviewNoAreas.
  ///
  /// In de, this message translates to:
  /// **'Kein Bereich eingeblendet'**
  String get overviewNoAreas;

  /// No description provided for @overviewNoAreasHint.
  ///
  /// In de, this message translates to:
  /// **'Wählen Sie in den Einstellungen, welche Bereiche hier erscheinen.'**
  String get overviewNoAreasHint;

  /// No description provided for @overviewOpenArea.
  ///
  /// In de, this message translates to:
  /// **'Bereich öffnen'**
  String get overviewOpenArea;

  /// No description provided for @overviewEntriesCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Einträge} =1{1 Eintrag} other{{count} Einträge}}'**
  String overviewEntriesCount(int count);

  /// No description provided for @overviewWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser'**
  String get overviewWater;

  /// No description provided for @overviewCaffeine.
  ///
  /// In de, this message translates to:
  /// **'Koffein'**
  String get overviewCaffeine;

  /// No description provided for @overviewWeightLatest.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt erfasst'**
  String get overviewWeightLatest;

  /// No description provided for @overviewWeightNone.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag ist kein Gewicht erfasst.'**
  String get overviewWeightNone;

  /// No description provided for @overviewWeightNoneAtAll.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Gewicht erfasst.'**
  String get overviewWeightNoneAtAll;

  /// No description provided for @overviewSymptomsNone.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag sind keine Symptome erfasst.'**
  String get overviewSymptomsNone;

  /// No description provided for @overviewCycleNone.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Periode aufgezeichnet.'**
  String get overviewCycleNone;

  /// No description provided for @overviewCycleDay.
  ///
  /// In de, this message translates to:
  /// **'Zyklustag {day}'**
  String overviewCycleDay(String day);

  /// No description provided for @overviewPeriodDay.
  ///
  /// In de, this message translates to:
  /// **'Periodentag {day}'**
  String overviewPeriodDay(String day);

  /// No description provided for @overviewExpectedIn.
  ///
  /// In de, this message translates to:
  /// **'Erwartet in {days}'**
  String overviewExpectedIn(String days);

  /// No description provided for @overviewExpectedToday.
  ///
  /// In de, this message translates to:
  /// **'Erwartet heute'**
  String get overviewExpectedToday;

  /// No description provided for @overviewOverdue.
  ///
  /// In de, this message translates to:
  /// **'Zeitfenster überschritten'**
  String get overviewOverdue;

  /// No description provided for @overviewPeriodOngoing.
  ///
  /// In de, this message translates to:
  /// **'Periode läuft'**
  String get overviewPeriodOngoing;

  /// No description provided for @overviewQuickWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser erfassen'**
  String get overviewQuickWater;

  /// No description provided for @overviewAddEntry.
  ///
  /// In de, this message translates to:
  /// **'Eintrag erfassen'**
  String get overviewAddEntry;

  /// No description provided for @overviewAddWeight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht erfassen'**
  String get overviewAddWeight;

  /// No description provided for @overviewAddSymptom.
  ///
  /// In de, this message translates to:
  /// **'Symptom erfassen'**
  String get overviewAddSymptom;

  /// No description provided for @nutritionTitle.
  ///
  /// In de, this message translates to:
  /// **'Ernährung'**
  String get nutritionTitle;

  /// No description provided for @nutritionAddEntry.
  ///
  /// In de, this message translates to:
  /// **'Eintrag hinzufügen'**
  String get nutritionAddEntry;

  /// No description provided for @nutritionSummary.
  ///
  /// In de, this message translates to:
  /// **'Tagesübersicht'**
  String get nutritionSummary;

  /// No description provided for @nutritionEnergy.
  ///
  /// In de, this message translates to:
  /// **'Kalorien'**
  String get nutritionEnergy;

  /// No description provided for @nutritionProtein.
  ///
  /// In de, this message translates to:
  /// **'Protein'**
  String get nutritionProtein;

  /// No description provided for @nutritionCarbohydrates.
  ///
  /// In de, this message translates to:
  /// **'Kohlenhydrate'**
  String get nutritionCarbohydrates;

  /// No description provided for @nutritionFat.
  ///
  /// In de, this message translates to:
  /// **'Fett'**
  String get nutritionFat;

  /// No description provided for @nutritionGoalOf.
  ///
  /// In de, this message translates to:
  /// **'von {goal}'**
  String nutritionGoalOf(String goal);

  /// No description provided for @nutritionNoGoal.
  ///
  /// In de, this message translates to:
  /// **'Kein Ziel gesetzt'**
  String get nutritionNoGoal;

  /// No description provided for @nutritionMeals.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeiten'**
  String get nutritionMeals;

  /// No description provided for @nutritionNoEntries.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag sind noch keine Einträge erfasst.'**
  String get nutritionNoEntries;

  /// No description provided for @nutritionAddToMeal.
  ///
  /// In de, this message translates to:
  /// **'Eintrag zu {meal} hinzufügen'**
  String nutritionAddToMeal(String meal);

  /// No description provided for @nutritionNutrients.
  ///
  /// In de, this message translates to:
  /// **'Nährwerte'**
  String get nutritionNutrients;

  /// No description provided for @nutritionNutrientsFull.
  ///
  /// In de, this message translates to:
  /// **'Alle Nährwerte'**
  String get nutritionNutrientsFull;

  /// No description provided for @nutritionCoverage.
  ///
  /// In de, this message translates to:
  /// **'bekannt bei {known} von {total} Einträgen'**
  String nutritionCoverage(String known, String total);

  /// No description provided for @nutritionCoverageComplete.
  ///
  /// In de, this message translates to:
  /// **'vollständig'**
  String get nutritionCoverageComplete;

  /// No description provided for @nutritionUnknown.
  ///
  /// In de, this message translates to:
  /// **'unbekannt'**
  String get nutritionUnknown;

  /// No description provided for @nutritionWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser'**
  String get nutritionWater;

  /// No description provided for @nutritionWaterQuick.
  ///
  /// In de, this message translates to:
  /// **'Schnellerfassung'**
  String get nutritionWaterQuick;

  /// No description provided for @nutritionWaterCustom.
  ///
  /// In de, this message translates to:
  /// **'Andere Menge'**
  String get nutritionWaterCustom;

  /// No description provided for @nutritionWaterAmount.
  ///
  /// In de, this message translates to:
  /// **'Wassermenge (ml)'**
  String get nutritionWaterAmount;

  /// No description provided for @nutritionWaterAdd.
  ///
  /// In de, this message translates to:
  /// **'Wasser erfassen'**
  String get nutritionWaterAdd;

  /// No description provided for @nutritionWaterEmpty.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag ist noch kein Wasser erfasst.'**
  String get nutritionWaterEmpty;

  /// No description provided for @nutritionCaffeine.
  ///
  /// In de, this message translates to:
  /// **'Koffein (zusätzlich)'**
  String get nutritionCaffeine;

  /// No description provided for @nutritionCaffeineAdd.
  ///
  /// In de, this message translates to:
  /// **'Koffein erfassen'**
  String get nutritionCaffeineAdd;

  /// No description provided for @nutritionCaffeineAmount.
  ///
  /// In de, this message translates to:
  /// **'Koffeinmenge (mg)'**
  String get nutritionCaffeineAmount;

  /// No description provided for @nutritionCaffeineLabel.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung (optional)'**
  String get nutritionCaffeineLabel;

  /// No description provided for @nutritionCaffeineLabelHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Filterkaffee'**
  String get nutritionCaffeineLabelHint;

  /// No description provided for @nutritionCaffeineEmpty.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag ist kein zusätzliches Koffein erfasst.'**
  String get nutritionCaffeineEmpty;

  /// No description provided for @nutritionCaffeineFromFood.
  ///
  /// In de, this message translates to:
  /// **'aus Lebensmitteln'**
  String get nutritionCaffeineFromFood;

  /// No description provided for @nutritionCaffeineExtra.
  ///
  /// In de, this message translates to:
  /// **'zusätzlich'**
  String get nutritionCaffeineExtra;

  /// No description provided for @nutritionCaffeineTotal.
  ///
  /// In de, this message translates to:
  /// **'gesamt'**
  String get nutritionCaffeineTotal;

  /// No description provided for @nutritionEntryRepeat.
  ///
  /// In de, this message translates to:
  /// **'Erneut erfassen'**
  String get nutritionEntryRepeat;

  /// No description provided for @nutritionEntryRepeatTitle.
  ///
  /// In de, this message translates to:
  /// **'Eintrag erneut erfassen'**
  String get nutritionEntryRepeatTitle;

  /// No description provided for @nutritionEntryRepeatMessage.
  ///
  /// In de, this message translates to:
  /// **'Der Eintrag wird für den {date} übernommen.'**
  String nutritionEntryRepeatMessage(String date);

  /// No description provided for @nutritionEntryRepeatDone.
  ///
  /// In de, this message translates to:
  /// **'Für den {date} erneut erfasst.'**
  String nutritionEntryRepeatDone(String date);

  /// No description provided for @nutritionEntryApproximate.
  ///
  /// In de, this message translates to:
  /// **'Näherungswert'**
  String get nutritionEntryApproximate;

  /// No description provided for @nutritionEntryNoNutrients.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Lebensmittel liegen keine Nährwerte vor.'**
  String get nutritionEntryNoNutrients;

  /// No description provided for @nutritionEntryMissingFood.
  ///
  /// In de, this message translates to:
  /// **'Das Lebensmittel wurde gelöscht. Die Nährwerte stammen aus der Momentaufnahme des Eintrags.'**
  String get nutritionEntryMissingFood;

  /// No description provided for @nutritionEntryDetails.
  ///
  /// In de, this message translates to:
  /// **'Nährwerte dieses Eintrags'**
  String get nutritionEntryDetails;

  /// No description provided for @nutritionEntryCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Einträge} =1{1 Eintrag} other{{count} Einträge}}'**
  String nutritionEntryCount(int count);

  /// No description provided for @nutritionMealEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts erfasst'**
  String get nutritionMealEmpty;

  /// No description provided for @nutritionWaterEdit.
  ///
  /// In de, this message translates to:
  /// **'Wasser bearbeiten'**
  String get nutritionWaterEdit;

  /// No description provided for @nutritionCaffeineEdit.
  ///
  /// In de, this message translates to:
  /// **'Koffein bearbeiten'**
  String get nutritionCaffeineEdit;

  /// No description provided for @nutritionWaterSaved.
  ///
  /// In de, this message translates to:
  /// **'Wasser erfasst'**
  String get nutritionWaterSaved;

  /// No description provided for @nutritionWaterDeleted.
  ///
  /// In de, this message translates to:
  /// **'Wassereintrag gelöscht'**
  String get nutritionWaterDeleted;

  /// No description provided for @nutritionCaffeineSaved.
  ///
  /// In de, this message translates to:
  /// **'Koffein erfasst'**
  String get nutritionCaffeineSaved;

  /// No description provided for @nutritionCaffeineDeleted.
  ///
  /// In de, this message translates to:
  /// **'Koffeineintrag gelöscht'**
  String get nutritionCaffeineDeleted;

  /// No description provided for @mealBreakfast.
  ///
  /// In de, this message translates to:
  /// **'Frühstück'**
  String get mealBreakfast;

  /// No description provided for @mealLunch.
  ///
  /// In de, this message translates to:
  /// **'Mittagessen'**
  String get mealLunch;

  /// No description provided for @mealDinner.
  ///
  /// In de, this message translates to:
  /// **'Abendessen'**
  String get mealDinner;

  /// No description provided for @mealSnack.
  ///
  /// In de, this message translates to:
  /// **'Snack'**
  String get mealSnack;

  /// No description provided for @foodSearchTitle.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel suchen'**
  String get foodSearchTitle;

  /// No description provided for @foodSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Name oder Marke'**
  String get foodSearchHint;

  /// No description provided for @foodSearchAction.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get foodSearchAction;

  /// No description provided for @foodSearchLocal.
  ///
  /// In de, this message translates to:
  /// **'Lokale Lebensmittel'**
  String get foodSearchLocal;

  /// No description provided for @foodSearchRemote.
  ///
  /// In de, this message translates to:
  /// **'Open Food Facts'**
  String get foodSearchRemote;

  /// No description provided for @foodSearchNoResults.
  ///
  /// In de, this message translates to:
  /// **'Keine Treffer.'**
  String get foodSearchNoResults;

  /// No description provided for @foodSearchOnlineDisabled.
  ///
  /// In de, this message translates to:
  /// **'Die Online-Suche ist deaktiviert.'**
  String get foodSearchOnlineDisabled;

  /// No description provided for @foodSearchOnlineDisabledHint.
  ///
  /// In de, this message translates to:
  /// **'Sie können die Suche in den Einstellungen wieder aktivieren. Eigene Lebensmittel stehen weiterhin zur Verfügung.'**
  String get foodSearchOnlineDisabledHint;

  /// No description provided for @foodSearchOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zur Lebensmitteldatenbank.'**
  String get foodSearchOffline;

  /// No description provided for @foodSearchLoadMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere Ergebnisse'**
  String get foodSearchLoadMore;

  /// No description provided for @foodSearchPage.
  ///
  /// In de, this message translates to:
  /// **'Seite {page} von {pages}'**
  String foodSearchPage(String page, String pages);

  /// No description provided for @foodSearchTotalOne.
  ///
  /// In de, this message translates to:
  /// **'1 Treffer'**
  String get foodSearchTotalOne;

  /// No description provided for @foodSearchTotal.
  ///
  /// In de, this message translates to:
  /// **'{count} Treffer'**
  String foodSearchTotal(String count);

  /// No description provided for @foodSearchFavorites.
  ///
  /// In de, this message translates to:
  /// **'Favoriten'**
  String get foodSearchFavorites;

  /// No description provided for @foodSearchCustom.
  ///
  /// In de, this message translates to:
  /// **'Eigene Lebensmittel'**
  String get foodSearchCustom;

  /// No description provided for @foodSearchRecent.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt erfasst'**
  String get foodSearchRecent;

  /// No description provided for @foodSearchBarcode.
  ///
  /// In de, this message translates to:
  /// **'Barcode'**
  String get foodSearchBarcode;

  /// No description provided for @foodSearchBarcodeHint.
  ///
  /// In de, this message translates to:
  /// **'Barcode-Nummer eingeben'**
  String get foodSearchBarcodeHint;

  /// No description provided for @foodSearchBarcodeAction.
  ///
  /// In de, this message translates to:
  /// **'Produkt abrufen'**
  String get foodSearchBarcodeAction;

  /// No description provided for @foodSearchBarcodeInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte 4 bis 18 Ziffern eingeben.'**
  String get foodSearchBarcodeInvalid;

  /// No description provided for @foodSearchBarcodeNotFound.
  ///
  /// In de, this message translates to:
  /// **'Zu diesem Barcode wurde kein Produkt gefunden.'**
  String get foodSearchBarcodeNotFound;

  /// No description provided for @foodSearchBarcodeFound.
  ///
  /// In de, this message translates to:
  /// **'Produkt gefunden'**
  String get foodSearchBarcodeFound;

  /// No description provided for @foodSearchOrigin.
  ///
  /// In de, this message translates to:
  /// **'Quelle: {origin}'**
  String foodSearchOrigin(String origin);

  /// No description provided for @foodSearchNoNutrients.
  ///
  /// In de, this message translates to:
  /// **'Keine Nährwerte hinterlegt'**
  String get foodSearchNoNutrients;

  /// No description provided for @foodSearchNutrientCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Nährstoff} other{{count} Nährstoffe}}'**
  String foodSearchNutrientCount(int count);

  /// No description provided for @foodSearchOpenDetails.
  ///
  /// In de, this message translates to:
  /// **'Details anzeigen'**
  String get foodSearchOpenDetails;

  /// No description provided for @foodSearchAddToDiary.
  ///
  /// In de, this message translates to:
  /// **'Zum Tagebuch hinzufügen'**
  String get foodSearchAddToDiary;

  /// No description provided for @foodSearchNewCustom.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Lebensmittel anlegen'**
  String get foodSearchNewCustom;

  /// No description provided for @foodSearchLocalOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur lokale Suche'**
  String get foodSearchLocalOnly;

  /// No description provided for @foodSearchSearching.
  ///
  /// In de, this message translates to:
  /// **'Suche läuft …'**
  String get foodSearchSearching;

  /// No description provided for @foodSearchEmptyHint.
  ///
  /// In de, this message translates to:
  /// **'Geben Sie einen Suchbegriff ein oder wählen Sie ein Lebensmittel aus den Vorschlägen.'**
  String get foodSearchEmptyHint;

  /// No description provided for @foodSearchPickMode.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel für den Eintrag wählen'**
  String get foodSearchPickMode;

  /// No description provided for @foodSearchAdopting.
  ///
  /// In de, this message translates to:
  /// **'Produkt wird übernommen …'**
  String get foodSearchAdopting;

  /// No description provided for @foodSearchOnlineToggle.
  ///
  /// In de, this message translates to:
  /// **'Online-Suche verwenden'**
  String get foodSearchOnlineToggle;

  /// No description provided for @foodSearchTabSearch.
  ///
  /// In de, this message translates to:
  /// **'Suche'**
  String get foodSearchTabSearch;

  /// No description provided for @foodSearchTabBarcode.
  ///
  /// In de, this message translates to:
  /// **'Barcode'**
  String get foodSearchTabBarcode;

  /// No description provided for @foodDetailTitle.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel'**
  String get foodDetailTitle;

  /// No description provided for @foodSourceOff.
  ///
  /// In de, this message translates to:
  /// **'Open Food Facts'**
  String get foodSourceOff;

  /// No description provided for @foodSourceCustom.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Lebensmittel'**
  String get foodSourceCustom;

  /// No description provided for @foodBrand.
  ///
  /// In de, this message translates to:
  /// **'Marke'**
  String get foodBrand;

  /// No description provided for @foodBarcode.
  ///
  /// In de, this message translates to:
  /// **'Barcode'**
  String get foodBarcode;

  /// No description provided for @foodPortion.
  ///
  /// In de, this message translates to:
  /// **'Portion'**
  String get foodPortion;

  /// No description provided for @foodPortionSize.
  ///
  /// In de, this message translates to:
  /// **'Portionsgröße'**
  String get foodPortionSize;

  /// No description provided for @foodPortionLabel.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung der Portion'**
  String get foodPortionLabel;

  /// No description provided for @foodPortionLabelHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 1 Glas'**
  String get foodPortionLabelHint;

  /// No description provided for @foodPortionGrams.
  ///
  /// In de, this message translates to:
  /// **'Portionsgröße (g)'**
  String get foodPortionGrams;

  /// No description provided for @foodPortionMilliliters.
  ///
  /// In de, this message translates to:
  /// **'Portionsgröße (ml)'**
  String get foodPortionMilliliters;

  /// No description provided for @foodFavorite.
  ///
  /// In de, this message translates to:
  /// **'Favorit'**
  String get foodFavorite;

  /// No description provided for @foodFavoriteAdd.
  ///
  /// In de, this message translates to:
  /// **'Als Favorit markieren'**
  String get foodFavoriteAdd;

  /// No description provided for @foodFavoriteRemove.
  ///
  /// In de, this message translates to:
  /// **'Aus Favoriten entfernen'**
  String get foodFavoriteRemove;

  /// No description provided for @foodEdit.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel bearbeiten'**
  String get foodEdit;

  /// No description provided for @foodCopyAsCustom.
  ///
  /// In de, this message translates to:
  /// **'Als eigenes Lebensmittel kopieren'**
  String get foodCopyAsCustom;

  /// No description provided for @foodDeleteConfirmTitle.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel löschen?'**
  String get foodDeleteConfirmTitle;

  /// No description provided for @foodDeleteConfirmMessage.
  ///
  /// In de, this message translates to:
  /// **'Bereits erfasste Einträge behalten ihre Nährwerte.'**
  String get foodDeleteConfirmMessage;

  /// No description provided for @foodValueNotes.
  ///
  /// In de, this message translates to:
  /// **'Hinweise zur Datenherkunft'**
  String get foodValueNotes;

  /// No description provided for @foodNoteOffReadonly.
  ///
  /// In de, this message translates to:
  /// **'Produkte aus Open Food Facts können nicht bearbeitet werden. Kopieren Sie das Produkt, um es anzupassen.'**
  String get foodNoteOffReadonly;

  /// No description provided for @foodBasis.
  ///
  /// In de, this message translates to:
  /// **'Bezugsgröße'**
  String get foodBasis;

  /// No description provided for @foodBasis100g.
  ///
  /// In de, this message translates to:
  /// **'100 g'**
  String get foodBasis100g;

  /// No description provided for @foodBasis100ml.
  ///
  /// In de, this message translates to:
  /// **'100 ml'**
  String get foodBasis100ml;

  /// No description provided for @foodBasisPortion.
  ///
  /// In de, this message translates to:
  /// **'Portion'**
  String get foodBasisPortion;

  /// No description provided for @foodBasisUse.
  ///
  /// In de, this message translates to:
  /// **'Werte für {basis} angeben'**
  String foodBasisUse(String basis);

  /// No description provided for @foodName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get foodName;

  /// No description provided for @foodNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get foodNameRequired;

  /// No description provided for @foodEditorNew.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Lebensmittel anlegen'**
  String get foodEditorNew;

  /// No description provided for @foodEditorEdit.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel bearbeiten'**
  String get foodEditorEdit;

  /// No description provided for @foodNutrientValues.
  ///
  /// In de, this message translates to:
  /// **'Nährwerte {basis}'**
  String foodNutrientValues(String basis);

  /// No description provided for @foodNutrientHint.
  ///
  /// In de, this message translates to:
  /// **'Wert in {unit}'**
  String foodNutrientHint(String unit);

  /// No description provided for @foodLeaveEmpty.
  ///
  /// In de, this message translates to:
  /// **'Leer lassen bedeutet „unbekannt“.'**
  String get foodLeaveEmpty;

  /// No description provided for @foodNoBasisSelected.
  ///
  /// In de, this message translates to:
  /// **'Wählen Sie mindestens eine Bezugsgröße aus.'**
  String get foodNoBasisSelected;

  /// No description provided for @foodSaved.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel gespeichert'**
  String get foodSaved;

  /// No description provided for @foodDeleted.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel gelöscht'**
  String get foodDeleted;

  /// No description provided for @foodCopied.
  ///
  /// In de, this message translates to:
  /// **'Als eigenes Lebensmittel kopiert'**
  String get foodCopied;

  /// No description provided for @foodUsedInEntries.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Wird in 1 Eintrag verwendet} other{Wird in {count} Einträgen verwendet}}'**
  String foodUsedInEntries(int count);

  /// No description provided for @foodNoNutrientData.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Lebensmittel sind keine Nährwerte hinterlegt.'**
  String get foodNoNutrientData;

  /// No description provided for @foodBasisAvailable.
  ///
  /// In de, this message translates to:
  /// **'Vorhanden'**
  String get foodBasisAvailable;

  /// No description provided for @foodBasisNotAvailable.
  ///
  /// In de, this message translates to:
  /// **'Nicht angegeben'**
  String get foodBasisNotAvailable;

  /// No description provided for @entryTitleNew.
  ///
  /// In de, this message translates to:
  /// **'Eintrag erfassen'**
  String get entryTitleNew;

  /// No description provided for @entryTitleEdit.
  ///
  /// In de, this message translates to:
  /// **'Eintrag bearbeiten'**
  String get entryTitleEdit;

  /// No description provided for @entryFood.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel'**
  String get entryFood;

  /// No description provided for @entryFoodChange.
  ///
  /// In de, this message translates to:
  /// **'Lebensmittel wechseln'**
  String get entryFoodChange;

  /// No description provided for @entryQuantity.
  ///
  /// In de, this message translates to:
  /// **'Menge'**
  String get entryQuantity;

  /// No description provided for @entryUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get entryUnit;

  /// No description provided for @entryMeal.
  ///
  /// In de, this message translates to:
  /// **'Mahlzeit'**
  String get entryMeal;

  /// No description provided for @entryPreview.
  ///
  /// In de, this message translates to:
  /// **'Nährwerte dieser Menge'**
  String get entryPreview;

  /// No description provided for @entrySave.
  ///
  /// In de, this message translates to:
  /// **'Eintrag speichern'**
  String get entrySave;

  /// No description provided for @entryDelete.
  ///
  /// In de, this message translates to:
  /// **'Eintrag löschen'**
  String get entryDelete;

  /// No description provided for @entryQuantityInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Menge größer 0 eingeben.'**
  String get entryQuantityInvalid;

  /// No description provided for @entrySaved.
  ///
  /// In de, this message translates to:
  /// **'Eintrag gespeichert'**
  String get entrySaved;

  /// No description provided for @entryDeleted.
  ///
  /// In de, this message translates to:
  /// **'Eintrag gelöscht'**
  String get entryDeleted;

  /// No description provided for @entryPortionInfo.
  ///
  /// In de, this message translates to:
  /// **'1 Portion = {size} {unit}'**
  String entryPortionInfo(String size, String unit);

  /// No description provided for @entryUnitNotAvailable.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Lebensmittel ist die Einheit {unit} nicht hinterlegt.'**
  String entryUnitNotAvailable(String unit);

  /// No description provided for @entryNoFood.
  ///
  /// In de, this message translates to:
  /// **'Es wurde kein Lebensmittel gewählt.'**
  String get entryNoFood;

  /// No description provided for @nutrient_energy_kcal.
  ///
  /// In de, this message translates to:
  /// **'Kalorien'**
  String get nutrient_energy_kcal;

  /// No description provided for @nutrient_protein.
  ///
  /// In de, this message translates to:
  /// **'Protein'**
  String get nutrient_protein;

  /// No description provided for @nutrient_carbohydrates.
  ///
  /// In de, this message translates to:
  /// **'Kohlenhydrate'**
  String get nutrient_carbohydrates;

  /// No description provided for @nutrient_fat.
  ///
  /// In de, this message translates to:
  /// **'Fett'**
  String get nutrient_fat;

  /// No description provided for @nutrient_saturated_fat.
  ///
  /// In de, this message translates to:
  /// **'Gesättigte Fettsäuren'**
  String get nutrient_saturated_fat;

  /// No description provided for @nutrient_sugar.
  ///
  /// In de, this message translates to:
  /// **'Zucker'**
  String get nutrient_sugar;

  /// No description provided for @nutrient_fiber.
  ///
  /// In de, this message translates to:
  /// **'Ballaststoffe'**
  String get nutrient_fiber;

  /// No description provided for @nutrient_salt.
  ///
  /// In de, this message translates to:
  /// **'Salz'**
  String get nutrient_salt;

  /// No description provided for @nutrient_sodium.
  ///
  /// In de, this message translates to:
  /// **'Natrium'**
  String get nutrient_sodium;

  /// No description provided for @nutrient_caffeine.
  ///
  /// In de, this message translates to:
  /// **'Koffein'**
  String get nutrient_caffeine;

  /// No description provided for @nutrient_vitamin_a.
  ///
  /// In de, this message translates to:
  /// **'Vitamin A'**
  String get nutrient_vitamin_a;

  /// No description provided for @nutrient_vitamin_c.
  ///
  /// In de, this message translates to:
  /// **'Vitamin C'**
  String get nutrient_vitamin_c;

  /// No description provided for @nutrient_vitamin_d.
  ///
  /// In de, this message translates to:
  /// **'Vitamin D'**
  String get nutrient_vitamin_d;

  /// No description provided for @nutrient_vitamin_e.
  ///
  /// In de, this message translates to:
  /// **'Vitamin E'**
  String get nutrient_vitamin_e;

  /// No description provided for @nutrient_vitamin_k.
  ///
  /// In de, this message translates to:
  /// **'Vitamin K'**
  String get nutrient_vitamin_k;

  /// No description provided for @nutrient_vitamin_b1.
  ///
  /// In de, this message translates to:
  /// **'Vitamin B1'**
  String get nutrient_vitamin_b1;

  /// No description provided for @nutrient_vitamin_b2.
  ///
  /// In de, this message translates to:
  /// **'Vitamin B2'**
  String get nutrient_vitamin_b2;

  /// No description provided for @nutrient_vitamin_b3.
  ///
  /// In de, this message translates to:
  /// **'Vitamin B3'**
  String get nutrient_vitamin_b3;

  /// No description provided for @nutrient_vitamin_b5.
  ///
  /// In de, this message translates to:
  /// **'Vitamin B5'**
  String get nutrient_vitamin_b5;

  /// No description provided for @nutrient_vitamin_b6.
  ///
  /// In de, this message translates to:
  /// **'Vitamin B6'**
  String get nutrient_vitamin_b6;

  /// No description provided for @nutrient_vitamin_b7.
  ///
  /// In de, this message translates to:
  /// **'Vitamin B7'**
  String get nutrient_vitamin_b7;

  /// No description provided for @nutrient_vitamin_b9.
  ///
  /// In de, this message translates to:
  /// **'Vitamin B9'**
  String get nutrient_vitamin_b9;

  /// No description provided for @nutrient_vitamin_b12.
  ///
  /// In de, this message translates to:
  /// **'Vitamin B12'**
  String get nutrient_vitamin_b12;

  /// No description provided for @nutrient_calcium.
  ///
  /// In de, this message translates to:
  /// **'Kalzium'**
  String get nutrient_calcium;

  /// No description provided for @nutrient_iron.
  ///
  /// In de, this message translates to:
  /// **'Eisen'**
  String get nutrient_iron;

  /// No description provided for @nutrient_magnesium.
  ///
  /// In de, this message translates to:
  /// **'Magnesium'**
  String get nutrient_magnesium;

  /// No description provided for @nutrient_potassium.
  ///
  /// In de, this message translates to:
  /// **'Kalium'**
  String get nutrient_potassium;

  /// No description provided for @nutrient_zinc.
  ///
  /// In de, this message translates to:
  /// **'Zink'**
  String get nutrient_zinc;

  /// No description provided for @nutrient_selenium.
  ///
  /// In de, this message translates to:
  /// **'Selen'**
  String get nutrient_selenium;

  /// No description provided for @nutrient_iodine.
  ///
  /// In de, this message translates to:
  /// **'Jod'**
  String get nutrient_iodine;

  /// No description provided for @nutrient_phosphorus.
  ///
  /// In de, this message translates to:
  /// **'Phosphor'**
  String get nutrient_phosphorus;

  /// No description provided for @nutrientGroup_energy.
  ///
  /// In de, this message translates to:
  /// **'Energie'**
  String get nutrientGroup_energy;

  /// No description provided for @nutrientGroup_macros.
  ///
  /// In de, this message translates to:
  /// **'Makronährstoffe'**
  String get nutrientGroup_macros;

  /// No description provided for @nutrientGroup_details.
  ///
  /// In de, this message translates to:
  /// **'Weitere Nährstoffe'**
  String get nutrientGroup_details;

  /// No description provided for @nutrientGroup_vitamins.
  ///
  /// In de, this message translates to:
  /// **'Vitamine'**
  String get nutrientGroup_vitamins;

  /// No description provided for @nutrientGroup_minerals.
  ///
  /// In de, this message translates to:
  /// **'Mineralstoffe'**
  String get nutrientGroup_minerals;

  /// No description provided for @valueNote_prepared.
  ///
  /// In de, this message translates to:
  /// **'Die Angaben gelten für das zubereitete Produkt.'**
  String get valueNote_prepared;

  /// No description provided for @valueNote_serving_values.
  ///
  /// In de, this message translates to:
  /// **'Die Angaben beziehen sich auf eine Portion.'**
  String get valueNote_serving_values;

  /// No description provided for @valueNote_basis_assumed_100g.
  ///
  /// In de, this message translates to:
  /// **'Die Bezugsgröße wurde als 100 g angenommen.'**
  String get valueNote_basis_assumed_100g;

  /// No description provided for @valueNote_basis_maybe_100ml.
  ///
  /// In de, this message translates to:
  /// **'Die Bezugsgröße ist möglicherweise 100 ml.'**
  String get valueNote_basis_maybe_100ml;

  /// No description provided for @valueNote_serving_converted.
  ///
  /// In de, this message translates to:
  /// **'Die Portionsangaben wurden umgerechnet.'**
  String get valueNote_serving_converted;

  /// No description provided for @valueNote_per_100ml.
  ///
  /// In de, this message translates to:
  /// **'Es liegen nur Angaben je 100 ml vor.'**
  String get valueNote_per_100ml;

  /// No description provided for @valueNote_partly_estimated.
  ///
  /// In de, this message translates to:
  /// **'Ein Teil der Werte wurde geschätzt.'**
  String get valueNote_partly_estimated;

  /// No description provided for @valueNote_density_approx.
  ///
  /// In de, this message translates to:
  /// **'Die Portionsgröße wurde mit einer angenommenen Dichte (1 g ≈ 1 ml) umgerechnet.'**
  String get valueNote_density_approx;

  /// No description provided for @valueNote_skipped_unknown_unit.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Angabe mit unbekannter Einheit wurde nicht übernommen.} other{{count} Angaben mit unbekannter Einheit wurden nicht übernommen.}}'**
  String valueNote_skipped_unknown_unit(int count);

  /// No description provided for @valueNote_skipped_implausible.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 unplausibler Wert wurde nicht übernommen.} other{{count} unplausible Werte wurden nicht übernommen.}}'**
  String valueNote_skipped_implausible(int count);

  /// No description provided for @valueNote_unknown.
  ///
  /// In de, this message translates to:
  /// **'Hinweis: {code}'**
  String valueNote_unknown(String code);

  /// No description provided for @cycleTitle.
  ///
  /// In de, this message translates to:
  /// **'Zyklus'**
  String get cycleTitle;

  /// No description provided for @cycleCalendar.
  ///
  /// In de, this message translates to:
  /// **'Kalender'**
  String get cycleCalendar;

  /// No description provided for @cycleForecast.
  ///
  /// In de, this message translates to:
  /// **'Persönliche Einschätzung'**
  String get cycleForecast;

  /// No description provided for @cycleForecastDisabled.
  ///
  /// In de, this message translates to:
  /// **'Die Einschätzung ist deaktiviert. Der Tracker wird als reines Tagebuch verwendet.'**
  String get cycleForecastDisabled;

  /// No description provided for @cycleForecastDisclaimer.
  ///
  /// In de, this message translates to:
  /// **'Persönliche Dokumentation und Planung – keine Diagnose, keine Eisprungberechnung und keine Verhütungsmethode.'**
  String get cycleForecastDisclaimer;

  /// No description provided for @cycleStatus.
  ///
  /// In de, this message translates to:
  /// **'Status'**
  String get cycleStatus;

  /// No description provided for @cycleExpectedStart.
  ///
  /// In de, this message translates to:
  /// **'Erwarteter Beginn'**
  String get cycleExpectedStart;

  /// No description provided for @cycleWindow.
  ///
  /// In de, this message translates to:
  /// **'Zeitfenster'**
  String get cycleWindow;

  /// No description provided for @cycleDaysUntil.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{1 Tag} other{{days} Tage}}'**
  String cycleDaysUntil(int days);

  /// No description provided for @cycleToday.
  ///
  /// In de, this message translates to:
  /// **'heute'**
  String get cycleToday;

  /// No description provided for @cycleOverdue.
  ///
  /// In de, this message translates to:
  /// **'Zeitfenster überschritten'**
  String get cycleOverdue;

  /// No description provided for @cycleDayLabel.
  ///
  /// In de, this message translates to:
  /// **'Zyklustag'**
  String get cycleDayLabel;

  /// No description provided for @cycleDay.
  ///
  /// In de, this message translates to:
  /// **'Zyklustag {day}'**
  String cycleDay(String day);

  /// No description provided for @cycleMedianLength.
  ///
  /// In de, this message translates to:
  /// **'Typische Zykluslänge'**
  String get cycleMedianLength;

  /// No description provided for @cycleMedianPeriod.
  ///
  /// In de, this message translates to:
  /// **'Typische Periodenlänge'**
  String get cycleMedianPeriod;

  /// No description provided for @cycleRegularity.
  ///
  /// In de, this message translates to:
  /// **'Regelmäßigkeit'**
  String get cycleRegularity;

  /// No description provided for @cycleConfidence.
  ///
  /// In de, this message translates to:
  /// **'Belastbarkeit'**
  String get cycleConfidence;

  /// No description provided for @cyclePeriodsRecorded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Periode erfasst} other{{count} Perioden erfasst}}'**
  String cyclePeriodsRecorded(int count);

  /// No description provided for @cycleCyclesAnalyzed.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Zyklus ausgewertet} other{{count} Zyklen ausgewertet}}'**
  String cycleCyclesAnalyzed(int count);

  /// No description provided for @cycleCyclesExcluded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Zyklus ausgeschlossen} other{{count} Zyklen ausgeschlossen}}'**
  String cycleCyclesExcluded(int count);

  /// No description provided for @cycleExplanation.
  ///
  /// In de, this message translates to:
  /// **'Erklärung'**
  String get cycleExplanation;

  /// No description provided for @cycleWhy.
  ///
  /// In de, this message translates to:
  /// **'Wie kommt diese Einschätzung zustande?'**
  String get cycleWhy;

  /// No description provided for @cycleHistory.
  ///
  /// In de, this message translates to:
  /// **'Verlauf'**
  String get cycleHistory;

  /// No description provided for @cycleHistoryEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Perioden erfasst.'**
  String get cycleHistoryEmpty;

  /// No description provided for @cyclePeriodLength.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{1 Tag} other{{days} Tage}}'**
  String cyclePeriodLength(int days);

  /// No description provided for @cyclePeriodOngoing.
  ///
  /// In de, this message translates to:
  /// **'läuft'**
  String get cyclePeriodOngoing;

  /// No description provided for @cyclePeriodStart.
  ///
  /// In de, this message translates to:
  /// **'Beginn'**
  String get cyclePeriodStart;

  /// No description provided for @cyclePeriodEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende'**
  String get cyclePeriodEnd;

  /// No description provided for @cyclePeriodOngoingSwitch.
  ///
  /// In de, this message translates to:
  /// **'Periode läuft noch'**
  String get cyclePeriodOngoingSwitch;

  /// No description provided for @cyclePeriodNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get cyclePeriodNotes;

  /// No description provided for @cyclePeriodNew.
  ///
  /// In de, this message translates to:
  /// **'Periode erfassen'**
  String get cyclePeriodNew;

  /// No description provided for @cyclePeriodEdit.
  ///
  /// In de, this message translates to:
  /// **'Periode bearbeiten'**
  String get cyclePeriodEdit;

  /// No description provided for @cyclePeriodSave.
  ///
  /// In de, this message translates to:
  /// **'Periode speichern'**
  String get cyclePeriodSave;

  /// No description provided for @cyclePeriodDelete.
  ///
  /// In de, this message translates to:
  /// **'Periode löschen'**
  String get cyclePeriodDelete;

  /// No description provided for @cyclePeriodDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Die Periode und die zugeordneten Blutungstage werden entfernt.'**
  String get cyclePeriodDeleteConfirm;

  /// No description provided for @cyclePeriodSaved.
  ///
  /// In de, this message translates to:
  /// **'Periode gespeichert'**
  String get cyclePeriodSaved;

  /// No description provided for @cyclePeriodDeleted.
  ///
  /// In de, this message translates to:
  /// **'Periode gelöscht'**
  String get cyclePeriodDeleted;

  /// No description provided for @cycleStartHere.
  ///
  /// In de, this message translates to:
  /// **'Periode beginnt hier'**
  String get cycleStartHere;

  /// No description provided for @cycleEndHere.
  ///
  /// In de, this message translates to:
  /// **'Periode endet hier'**
  String get cycleEndHere;

  /// No description provided for @cycleBleeding.
  ///
  /// In de, this message translates to:
  /// **'Blutung'**
  String get cycleBleeding;

  /// No description provided for @cycleBleedingAdd.
  ///
  /// In de, this message translates to:
  /// **'Blutung dokumentieren'**
  String get cycleBleedingAdd;

  /// No description provided for @cycleBleedingEdit.
  ///
  /// In de, this message translates to:
  /// **'Blutung bearbeiten'**
  String get cycleBleedingEdit;

  /// No description provided for @cycleBleedingClear.
  ///
  /// In de, this message translates to:
  /// **'Blutung entfernen'**
  String get cycleBleedingClear;

  /// No description provided for @cycleBleedingIntensity.
  ///
  /// In de, this message translates to:
  /// **'Blutungsstärke'**
  String get cycleBleedingIntensity;

  /// No description provided for @cycleBleedingNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen zur Blutung'**
  String get cycleBleedingNotes;

  /// No description provided for @cycleBleedingSaved.
  ///
  /// In de, this message translates to:
  /// **'Blutung gespeichert'**
  String get cycleBleedingSaved;

  /// No description provided for @cycleBleedingCleared.
  ///
  /// In de, this message translates to:
  /// **'Blutung entfernt'**
  String get cycleBleedingCleared;

  /// No description provided for @cycleFlowNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Angabe'**
  String get cycleFlowNone;

  /// No description provided for @flow_spotting.
  ///
  /// In de, this message translates to:
  /// **'Spotting'**
  String get flow_spotting;

  /// No description provided for @flow_light.
  ///
  /// In de, this message translates to:
  /// **'Leicht'**
  String get flow_light;

  /// No description provided for @flow_medium.
  ///
  /// In de, this message translates to:
  /// **'Mittel'**
  String get flow_medium;

  /// No description provided for @flow_heavy.
  ///
  /// In de, this message translates to:
  /// **'Stark'**
  String get flow_heavy;

  /// No description provided for @cycleLegendPeriod.
  ///
  /// In de, this message translates to:
  /// **'Periode'**
  String get cycleLegendPeriod;

  /// No description provided for @cycleLegendWindow.
  ///
  /// In de, this message translates to:
  /// **'Erwartetes Zeitfenster'**
  String get cycleLegendWindow;

  /// No description provided for @cycleLegendExpected.
  ///
  /// In de, this message translates to:
  /// **'Erwarteter Beginn'**
  String get cycleLegendExpected;

  /// No description provided for @cycleLegendToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get cycleLegendToday;

  /// No description provided for @cycleSelectedDay.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählter Tag'**
  String get cycleSelectedDay;

  /// No description provided for @cycleNoPeriodOnDay.
  ///
  /// In de, this message translates to:
  /// **'An diesem Tag ist keine Periode erfasst.'**
  String get cycleNoPeriodOnDay;

  /// No description provided for @cycleSymptomsOnDay.
  ///
  /// In de, this message translates to:
  /// **'Symptome an diesem Tag'**
  String get cycleSymptomsOnDay;

  /// No description provided for @cycleOpenDay.
  ///
  /// In de, this message translates to:
  /// **'Tagesdetail öffnen'**
  String get cycleOpenDay;

  /// No description provided for @cycleMonthPrevious.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Monat'**
  String get cycleMonthPrevious;

  /// No description provided for @cycleMonthNext.
  ///
  /// In de, this message translates to:
  /// **'Nächster Monat'**
  String get cycleMonthNext;

  /// No description provided for @cycleMonthCurrent.
  ///
  /// In de, this message translates to:
  /// **'Aktueller Monat'**
  String get cycleMonthCurrent;

  /// No description provided for @cyclePeriodOverlap.
  ///
  /// In de, this message translates to:
  /// **'Diese Periode überschneidet sich mit einer bereits erfassten Periode.'**
  String get cyclePeriodOverlap;

  /// No description provided for @cycleFlowApply.
  ///
  /// In de, this message translates to:
  /// **'Blutungsstärke für alle Tage übernehmen'**
  String get cycleFlowApply;

  /// No description provided for @cycleFlowApplyHint.
  ///
  /// In de, this message translates to:
  /// **'Optional. Vorhandene Tagesangaben werden überschrieben.'**
  String get cycleFlowApplyHint;

  /// No description provided for @cycleDayInfo.
  ///
  /// In de, this message translates to:
  /// **'Tag {day}'**
  String cycleDayInfo(String day);

  /// No description provided for @cycleExpectedOn.
  ///
  /// In de, this message translates to:
  /// **'Erwartet am {date}'**
  String cycleExpectedOn(String date);

  /// No description provided for @cycleWindowRange.
  ///
  /// In de, this message translates to:
  /// **'{from} bis {to}'**
  String cycleWindowRange(String from, String to);

  /// No description provided for @cycleLastPeriod.
  ///
  /// In de, this message translates to:
  /// **'Letzte Periode'**
  String get cycleLastPeriod;

  /// No description provided for @cycleCalendarDayLabel.
  ///
  /// In de, this message translates to:
  /// **'{date}: {state}'**
  String cycleCalendarDayLabel(String date, String state);

  /// No description provided for @cycleStatePeriod.
  ///
  /// In de, this message translates to:
  /// **'Periode'**
  String get cycleStatePeriod;

  /// No description provided for @cycleStateWindow.
  ///
  /// In de, this message translates to:
  /// **'erwartetes Zeitfenster'**
  String get cycleStateWindow;

  /// No description provided for @cycleStateExpected.
  ///
  /// In de, this message translates to:
  /// **'erwarteter Beginn'**
  String get cycleStateExpected;

  /// No description provided for @cycleStateNone.
  ///
  /// In de, this message translates to:
  /// **'keine Aufzeichnung'**
  String get cycleStateNone;

  /// No description provided for @forecastStatus_no_data.
  ///
  /// In de, this message translates to:
  /// **'Keine Daten'**
  String get forecastStatus_no_data;

  /// No description provided for @forecastStatus_insufficient_data.
  ///
  /// In de, this message translates to:
  /// **'Zu wenige Daten'**
  String get forecastStatus_insufficient_data;

  /// No description provided for @forecastStatus_ok.
  ///
  /// In de, this message translates to:
  /// **'Im Zeitfenster'**
  String get forecastStatus_ok;

  /// No description provided for @forecastStatus_overdue.
  ///
  /// In de, this message translates to:
  /// **'Zeitfenster überschritten'**
  String get forecastStatus_overdue;

  /// No description provided for @regularity_unknown.
  ///
  /// In de, this message translates to:
  /// **'unbekannt'**
  String get regularity_unknown;

  /// No description provided for @regularity_regular.
  ///
  /// In de, this message translates to:
  /// **'regelmäßig'**
  String get regularity_regular;

  /// No description provided for @regularity_somewhat_variable.
  ///
  /// In de, this message translates to:
  /// **'etwas schwankend'**
  String get regularity_somewhat_variable;

  /// No description provided for @regularity_irregular.
  ///
  /// In de, this message translates to:
  /// **'unregelmäßig'**
  String get regularity_irregular;

  /// No description provided for @confidence_none.
  ///
  /// In de, this message translates to:
  /// **'keine'**
  String get confidence_none;

  /// No description provided for @confidence_low.
  ///
  /// In de, this message translates to:
  /// **'gering'**
  String get confidence_low;

  /// No description provided for @confidence_medium.
  ///
  /// In de, this message translates to:
  /// **'mittel'**
  String get confidence_medium;

  /// No description provided for @confidence_high.
  ///
  /// In de, this message translates to:
  /// **'hoch'**
  String get confidence_high;

  /// No description provided for @weightTitle.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get weightTitle;

  /// No description provided for @weightLatest.
  ///
  /// In de, this message translates to:
  /// **'Aktuell'**
  String get weightLatest;

  /// No description provided for @weightChange7.
  ///
  /// In de, this message translates to:
  /// **'Veränderung (7 Tage)'**
  String get weightChange7;

  /// No description provided for @weightChange28.
  ///
  /// In de, this message translates to:
  /// **'Veränderung (28 Tage)'**
  String get weightChange28;

  /// No description provided for @weightAdd.
  ///
  /// In de, this message translates to:
  /// **'Gewicht eintragen'**
  String get weightAdd;

  /// No description provided for @weightEdit.
  ///
  /// In de, this message translates to:
  /// **'Gewicht bearbeiten'**
  String get weightEdit;

  /// No description provided for @weightValue.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get weightValue;

  /// No description provided for @weightUnit.
  ///
  /// In de, this message translates to:
  /// **'Einheit'**
  String get weightUnit;

  /// No description provided for @weightList.
  ///
  /// In de, this message translates to:
  /// **'Einträge'**
  String get weightList;

  /// No description provided for @weightEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Gewichtseinträge.'**
  String get weightEmpty;

  /// No description provided for @weightTrend.
  ///
  /// In de, this message translates to:
  /// **'Verlauf'**
  String get weightTrend;

  /// No description provided for @weightSaved.
  ///
  /// In de, this message translates to:
  /// **'Gewicht gespeichert'**
  String get weightSaved;

  /// No description provided for @weightDeleted.
  ///
  /// In de, this message translates to:
  /// **'Gewichtseintrag gelöscht'**
  String get weightDeleted;

  /// No description provided for @weightDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Datum existiert bereits ein Eintrag.'**
  String get weightDuplicate;

  /// No description provided for @weightDuplicateEdit.
  ///
  /// In de, this message translates to:
  /// **'Vorhandenen Eintrag bearbeiten'**
  String get weightDuplicateEdit;

  /// No description provided for @weightInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte ein Gewicht größer 0 eingeben.'**
  String get weightInvalid;

  /// No description provided for @weightNoneForRange.
  ///
  /// In de, this message translates to:
  /// **'Keine Daten im Zeitraum.'**
  String get weightNoneForRange;

  /// No description provided for @weightValueWithUnit.
  ///
  /// In de, this message translates to:
  /// **'{value} {unit}'**
  String weightValueWithUnit(String value, String unit);

  /// No description provided for @weightChangeValue.
  ///
  /// In de, this message translates to:
  /// **'{value} {unit}'**
  String weightChangeValue(String value, String unit);

  /// No description provided for @weightOnDate.
  ///
  /// In de, this message translates to:
  /// **'Gewicht am {date}'**
  String weightOnDate(String date);

  /// No description provided for @weightAverage.
  ///
  /// In de, this message translates to:
  /// **'Mittelwert im Zeitraum'**
  String get weightAverage;

  /// No description provided for @symptomTitle.
  ///
  /// In de, this message translates to:
  /// **'Symptome'**
  String get symptomTitle;

  /// No description provided for @symptomAdd.
  ///
  /// In de, this message translates to:
  /// **'Symptom erfassen'**
  String get symptomAdd;

  /// No description provided for @symptomEdit.
  ///
  /// In de, this message translates to:
  /// **'Symptom bearbeiten'**
  String get symptomEdit;

  /// No description provided for @symptomName.
  ///
  /// In de, this message translates to:
  /// **'Name des Symptoms'**
  String get symptomName;

  /// No description provided for @symptomNameHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Kopfschmerzen'**
  String get symptomNameHint;

  /// No description provided for @symptomIntensity.
  ///
  /// In de, this message translates to:
  /// **'Intensität'**
  String get symptomIntensity;

  /// No description provided for @symptomIntensityValue.
  ///
  /// In de, this message translates to:
  /// **'{value} von 10'**
  String symptomIntensityValue(String value);

  /// No description provided for @symptomIntensity0.
  ///
  /// In de, this message translates to:
  /// **'0 – nicht vorhanden'**
  String get symptomIntensity0;

  /// No description provided for @symptomIntensity10.
  ///
  /// In de, this message translates to:
  /// **'10 – sehr stark'**
  String get symptomIntensity10;

  /// No description provided for @symptomList.
  ///
  /// In de, this message translates to:
  /// **'Einträge'**
  String get symptomList;

  /// No description provided for @symptomEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Symptome erfasst.'**
  String get symptomEmpty;

  /// No description provided for @symptomFilter.
  ///
  /// In de, this message translates to:
  /// **'Symptom'**
  String get symptomFilter;

  /// No description provided for @symptomFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Symptome'**
  String get symptomFilterAll;

  /// No description provided for @symptomTrend.
  ///
  /// In de, this message translates to:
  /// **'Verlauf für {name}'**
  String symptomTrend(String name);

  /// No description provided for @symptomKnownNames.
  ///
  /// In de, this message translates to:
  /// **'Bekannte Symptome'**
  String get symptomKnownNames;

  /// No description provided for @symptomSaved.
  ///
  /// In de, this message translates to:
  /// **'Symptom gespeichert'**
  String get symptomSaved;

  /// No description provided for @symptomDeleted.
  ///
  /// In de, this message translates to:
  /// **'Symptom gelöscht'**
  String get symptomDeleted;

  /// No description provided for @symptomNameRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get symptomNameRequired;

  /// No description provided for @symptomIntensityLabel.
  ///
  /// In de, this message translates to:
  /// **'Intensität {value}/10'**
  String symptomIntensityLabel(String value);

  /// No description provided for @historyTitle.
  ///
  /// In de, this message translates to:
  /// **'Historie'**
  String get historyTitle;

  /// No description provided for @historySearchHint.
  ///
  /// In de, this message translates to:
  /// **'Freitext'**
  String get historySearchHint;

  /// No description provided for @historyFilterArea.
  ///
  /// In de, this message translates to:
  /// **'Bereich'**
  String get historyFilterArea;

  /// No description provided for @historyFilterFrom.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get historyFilterFrom;

  /// No description provided for @historyFilterTo.
  ///
  /// In de, this message translates to:
  /// **'Bis'**
  String get historyFilterTo;

  /// No description provided for @historyResults.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Treffer} =1{1 Treffer} other{{count} Treffer}}'**
  String historyResults(int count);

  /// No description provided for @historyLoadMore.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Weiteren Treffer anzeigen} other{Weitere {count} Treffer anzeigen}}'**
  String historyLoadMore(int count);

  /// No description provided for @historyEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Einträge im gewählten Zeitraum.'**
  String get historyEmpty;

  /// No description provided for @historyOpenDay.
  ///
  /// In de, this message translates to:
  /// **'Tagesdetail öffnen'**
  String get historyOpenDay;

  /// No description provided for @historyEditEntry.
  ///
  /// In de, this message translates to:
  /// **'Eintrag bearbeiten'**
  String get historyEditEntry;

  /// No description provided for @historyClearFilters.
  ///
  /// In de, this message translates to:
  /// **'Filter zurücksetzen'**
  String get historyClearFilters;

  /// No description provided for @historyFilterActive.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Filter aktiv} other{{count} Filter aktiv}}'**
  String historyFilterActive(int count);

  /// No description provided for @historySearchHintLong.
  ///
  /// In de, this message translates to:
  /// **'Suchbegriff, z. B. Lebensmittel oder Symptom'**
  String get historySearchHintLong;

  /// No description provided for @historyDateRange.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum'**
  String get historyDateRange;

  /// No description provided for @historyDateRangeNone.
  ///
  /// In de, this message translates to:
  /// **'Gesamter Zeitraum'**
  String get historyDateRangeNone;

  /// No description provided for @historyKindDiary.
  ///
  /// In de, this message translates to:
  /// **'Verzehreintrag'**
  String get historyKindDiary;

  /// No description provided for @historyKindWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser'**
  String get historyKindWater;

  /// No description provided for @historyKindCaffeine.
  ///
  /// In de, this message translates to:
  /// **'Koffein'**
  String get historyKindCaffeine;

  /// No description provided for @historyKindPeriod.
  ///
  /// In de, this message translates to:
  /// **'Periode'**
  String get historyKindPeriod;

  /// No description provided for @historyKindBleeding.
  ///
  /// In de, this message translates to:
  /// **'Blutung'**
  String get historyKindBleeding;

  /// No description provided for @historyKindWeight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get historyKindWeight;

  /// No description provided for @historyKindSymptom.
  ///
  /// In de, this message translates to:
  /// **'Symptom'**
  String get historyKindSymptom;

  /// No description provided for @dayDetailTitle.
  ///
  /// In de, this message translates to:
  /// **'Tagesdetail'**
  String get dayDetailTitle;

  /// No description provided for @dayDetailNutrition.
  ///
  /// In de, this message translates to:
  /// **'Ernährung'**
  String get dayDetailNutrition;

  /// No description provided for @dayDetailHydration.
  ///
  /// In de, this message translates to:
  /// **'Wasser und Koffein'**
  String get dayDetailHydration;

  /// No description provided for @dayDetailWeight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get dayDetailWeight;

  /// No description provided for @dayDetailCycle.
  ///
  /// In de, this message translates to:
  /// **'Periode und Blutung'**
  String get dayDetailCycle;

  /// No description provided for @dayDetailSymptoms.
  ///
  /// In de, this message translates to:
  /// **'Symptome'**
  String get dayDetailSymptoms;

  /// No description provided for @dayDetailNothing.
  ///
  /// In de, this message translates to:
  /// **'Für diesen Tag ist nichts erfasst.'**
  String get dayDetailNothing;

  /// No description provided for @trendTitle.
  ///
  /// In de, this message translates to:
  /// **'Verläufe'**
  String get trendTitle;

  /// No description provided for @trendRange7.
  ///
  /// In de, this message translates to:
  /// **'7 Tage'**
  String get trendRange7;

  /// No description provided for @trendRange28.
  ///
  /// In de, this message translates to:
  /// **'28 Tage'**
  String get trendRange28;

  /// No description provided for @trendMetric.
  ///
  /// In de, this message translates to:
  /// **'Größe'**
  String get trendMetric;

  /// No description provided for @trendMetricNutrient.
  ///
  /// In de, this message translates to:
  /// **'Nährstoff'**
  String get trendMetricNutrient;

  /// No description provided for @trendMetricWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser'**
  String get trendMetricWater;

  /// No description provided for @trendMetricCaffeine.
  ///
  /// In de, this message translates to:
  /// **'Koffein'**
  String get trendMetricCaffeine;

  /// No description provided for @trendMetricWeight.
  ///
  /// In de, this message translates to:
  /// **'Gewicht'**
  String get trendMetricWeight;

  /// No description provided for @trendMetricSymptom.
  ///
  /// In de, this message translates to:
  /// **'Symptom'**
  String get trendMetricSymptom;

  /// No description provided for @trendAverage.
  ///
  /// In de, this message translates to:
  /// **'Mittelwert'**
  String get trendAverage;

  /// No description provided for @trendMin.
  ///
  /// In de, this message translates to:
  /// **'Minimum'**
  String get trendMin;

  /// No description provided for @trendMax.
  ///
  /// In de, this message translates to:
  /// **'Maximum'**
  String get trendMax;

  /// No description provided for @trendSum.
  ///
  /// In de, this message translates to:
  /// **'Summe'**
  String get trendSum;

  /// No description provided for @trendDaysWithData.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tag mit Daten} other{{count} Tage mit Daten}}'**
  String trendDaysWithData(int count);

  /// No description provided for @trendNoData.
  ///
  /// In de, this message translates to:
  /// **'Keine Daten im Zeitraum.'**
  String get trendNoData;

  /// No description provided for @trendGoal.
  ///
  /// In de, this message translates to:
  /// **'Ziel'**
  String get trendGoal;

  /// No description provided for @trendChartLabel.
  ///
  /// In de, this message translates to:
  /// **'Verlauf: {metric} über {days} Tage'**
  String trendChartLabel(String metric, String days);

  /// No description provided for @trendValues.
  ///
  /// In de, this message translates to:
  /// **'Tageswerte'**
  String get trendValues;

  /// No description provided for @trendIncomplete.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{An 1 Tag fehlen Werte.} other{An {count} Tagen fehlen Werte.}}'**
  String trendIncomplete(int count);

  /// No description provided for @trendSelectSymptom.
  ///
  /// In de, this message translates to:
  /// **'Symptom auswählen'**
  String get trendSelectSymptom;

  /// No description provided for @trendSelectNutrient.
  ///
  /// In de, this message translates to:
  /// **'Nährstoff auswählen'**
  String get trendSelectNutrient;

  /// No description provided for @trendValueOn.
  ///
  /// In de, this message translates to:
  /// **'{date}: {value}'**
  String trendValueOn(String date, String value);

  /// No description provided for @trendNoValue.
  ///
  /// In de, this message translates to:
  /// **'keine Daten'**
  String get trendNoValue;

  /// No description provided for @trendEndDate.
  ///
  /// In de, this message translates to:
  /// **'Enddatum'**
  String get trendEndDate;

  /// No description provided for @settingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageDe.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get settingsLanguageDe;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In de, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @settingsAppearance.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get settingsAppearance;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get settingsThemeDark;

  /// No description provided for @settingsAreas.
  ///
  /// In de, this message translates to:
  /// **'Bereiche in der Übersicht'**
  String get settingsAreas;

  /// No description provided for @settingsAreasHint.
  ///
  /// In de, this message translates to:
  /// **'Ausgeblendete Bereiche bleiben über die Navigation erreichbar.'**
  String get settingsAreasHint;

  /// No description provided for @settingsWeightUnit.
  ///
  /// In de, this message translates to:
  /// **'Gewichtseinheit'**
  String get settingsWeightUnit;

  /// No description provided for @settingsGoals.
  ///
  /// In de, this message translates to:
  /// **'Tagesziele'**
  String get settingsGoals;

  /// No description provided for @settingsGoalsEdit.
  ///
  /// In de, this message translates to:
  /// **'Ziele bearbeiten'**
  String get settingsGoalsEdit;

  /// No description provided for @settingsGoalsHint.
  ///
  /// In de, this message translates to:
  /// **'Ziele sind freiwillig. Ohne Ziel zeigt die App keine Fortschrittsanzeige.'**
  String get settingsGoalsHint;

  /// No description provided for @settingsOnlineSearch.
  ///
  /// In de, this message translates to:
  /// **'Online-Lebensmittelsuche'**
  String get settingsOnlineSearch;

  /// No description provided for @settingsOnlineSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Erlaubt Anfragen an Open Food Facts. Ohne diese Einstellung arbeitet das Tagebuch ausschließlich lokal.'**
  String get settingsOnlineSearchHint;

  /// No description provided for @settingsForecast.
  ///
  /// In de, this message translates to:
  /// **'Zykluseinschätzung anzeigen'**
  String get settingsForecast;

  /// No description provided for @settingsForecastHint.
  ///
  /// In de, this message translates to:
  /// **'Die Einschätzung wertet nur Ihre eigene Historie aus.'**
  String get settingsForecastHint;

  /// No description provided for @settingsData.
  ///
  /// In de, this message translates to:
  /// **'Daten'**
  String get settingsData;

  /// No description provided for @settingsExport.
  ///
  /// In de, this message translates to:
  /// **'Daten exportieren'**
  String get settingsExport;

  /// No description provided for @settingsExportHint.
  ///
  /// In de, this message translates to:
  /// **'Vollständiger Export als JSON im Klartext.'**
  String get settingsExportHint;

  /// No description provided for @settingsImport.
  ///
  /// In de, this message translates to:
  /// **'Daten importieren'**
  String get settingsImport;

  /// No description provided for @settingsImportHint.
  ///
  /// In de, this message translates to:
  /// **'Ersetzt den lokalen Bestand durch ein Exportdokument.'**
  String get settingsImportHint;

  /// No description provided for @settingsBackup.
  ///
  /// In de, this message translates to:
  /// **'Sicherung erstellen'**
  String get settingsBackup;

  /// No description provided for @settingsBackupHint.
  ///
  /// In de, this message translates to:
  /// **'Verschlüsselt und passphrasengeschützt.'**
  String get settingsBackupHint;

  /// No description provided for @settingsRestore.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wiederherstellen'**
  String get settingsRestore;

  /// No description provided for @settingsRestoreHint.
  ///
  /// In de, this message translates to:
  /// **'Ersetzt den lokalen Bestand durch eine Sicherung.'**
  String get settingsRestoreHint;

  /// No description provided for @settingsDeleteAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen'**
  String get settingsDeleteAll;

  /// No description provided for @settingsDeleteAllHint.
  ///
  /// In de, this message translates to:
  /// **'Entfernt den gesamten lokalen Datenbestand und den Datenschlüssel.'**
  String get settingsDeleteAllHint;

  /// No description provided for @settingsAbout.
  ///
  /// In de, this message translates to:
  /// **'Über'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In de, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsRecords.
  ///
  /// In de, this message translates to:
  /// **'Datensätze'**
  String get settingsRecords;

  /// No description provided for @settingsStorage.
  ///
  /// In de, this message translates to:
  /// **'Speicher'**
  String get settingsStorage;

  /// No description provided for @settingsSecurity.
  ///
  /// In de, this message translates to:
  /// **'Sicherheit'**
  String get settingsSecurity;

  /// No description provided for @settingsSecurityText.
  ///
  /// In de, this message translates to:
  /// **'Alle lokalen Gesundheitsdaten werden mit AES-256-GCM verschlüsselt. Der Datenschlüssel ist mit einem Schlüssel des Android Keystore geschützt und liegt nicht im Klartext auf dem Gerät.'**
  String get settingsSecurityText;

  /// No description provided for @settingsNoAccount.
  ///
  /// In de, this message translates to:
  /// **'Kein Konto, keine Werbung, keine Telemetrie, keine Laufzeit-KI.'**
  String get settingsNoAccount;

  /// No description provided for @settingsOffLicense.
  ///
  /// In de, this message translates to:
  /// **'Lebensmitteldaten: Open Food Facts, Open Database License (ODbL).'**
  String get settingsOffLicense;

  /// No description provided for @settingsJournalSize.
  ///
  /// In de, this message translates to:
  /// **'Journal: {size}'**
  String settingsJournalSize(String size);

  /// No description provided for @settingsRecordsTotal.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Datensatz} other{{count} Datensätze}}'**
  String settingsRecordsTotal(int count);

  /// No description provided for @settingsFoodOrigin.
  ///
  /// In de, this message translates to:
  /// **'Ursprung der Lebensmittel-API'**
  String get settingsFoodOrigin;

  /// No description provided for @settingsFoodOriginNone.
  ///
  /// In de, this message translates to:
  /// **'Nicht konfiguriert'**
  String get settingsFoodOriginNone;

  /// No description provided for @settingsRecoveryWarnings.
  ///
  /// In de, this message translates to:
  /// **'Hinweise zur Datenwiederherstellung'**
  String get settingsRecoveryWarnings;

  /// No description provided for @settingsDataDir.
  ///
  /// In de, this message translates to:
  /// **'Datenverzeichnis'**
  String get settingsDataDir;

  /// No description provided for @settingsKeyWrap.
  ///
  /// In de, this message translates to:
  /// **'Schlüsselhülle vorhanden'**
  String get settingsKeyWrap;

  /// No description provided for @settingsKeystore.
  ///
  /// In de, this message translates to:
  /// **'Schlüsselspeicher'**
  String get settingsKeystore;

  /// No description provided for @goalsTitle.
  ///
  /// In de, this message translates to:
  /// **'Tagesziele'**
  String get goalsTitle;

  /// No description provided for @goalsWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser (ml)'**
  String get goalsWater;

  /// No description provided for @goalsEnergy.
  ///
  /// In de, this message translates to:
  /// **'Kalorien (kcal)'**
  String get goalsEnergy;

  /// No description provided for @goalsProtein.
  ///
  /// In de, this message translates to:
  /// **'Protein (g)'**
  String get goalsProtein;

  /// No description provided for @goalsCarbohydrates.
  ///
  /// In de, this message translates to:
  /// **'Kohlenhydrate (g)'**
  String get goalsCarbohydrates;

  /// No description provided for @goalsFat.
  ///
  /// In de, this message translates to:
  /// **'Fett (g)'**
  String get goalsFat;

  /// No description provided for @goalsClear.
  ///
  /// In de, this message translates to:
  /// **'Ziel entfernen'**
  String get goalsClear;

  /// No description provided for @goalsSaved.
  ///
  /// In de, this message translates to:
  /// **'Ziele gespeichert'**
  String get goalsSaved;

  /// No description provided for @goalsInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl größer 0 eingeben oder das Feld leeren.'**
  String get goalsInvalid;

  /// No description provided for @goalsHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne Ziel wird kein Fortschritt angezeigt. Ziele sind keine Empfehlung der App.'**
  String get goalsHint;

  /// No description provided for @dataExportTitle.
  ///
  /// In de, this message translates to:
  /// **'Daten exportieren'**
  String get dataExportTitle;

  /// No description provided for @dataExportConfirm.
  ///
  /// In de, this message translates to:
  /// **'Der Export enthält alle Daten im Klartext. Speichern Sie die Datei an einem sicheren Ort.'**
  String get dataExportConfirm;

  /// No description provided for @dataExportAction.
  ///
  /// In de, this message translates to:
  /// **'Export speichern'**
  String get dataExportAction;

  /// No description provided for @dataExportDone.
  ///
  /// In de, this message translates to:
  /// **'Export gespeichert: {name}'**
  String dataExportDone(String name);

  /// No description provided for @dataExportCancelled.
  ///
  /// In de, this message translates to:
  /// **'Export abgebrochen.'**
  String get dataExportCancelled;

  /// No description provided for @dataExportWorking.
  ///
  /// In de, this message translates to:
  /// **'Export wird erstellt …'**
  String get dataExportWorking;

  /// No description provided for @dataImportTitle.
  ///
  /// In de, this message translates to:
  /// **'Daten importieren'**
  String get dataImportTitle;

  /// No description provided for @dataImportFile.
  ///
  /// In de, this message translates to:
  /// **'Datei wählen'**
  String get dataImportFile;

  /// No description provided for @dataImportConfirm.
  ///
  /// In de, this message translates to:
  /// **'Der Import ersetzt den gesamten lokalen Datenbestand. Fortfahren?'**
  String get dataImportConfirm;

  /// No description provided for @dataImportReplace.
  ///
  /// In de, this message translates to:
  /// **'Bestand ersetzen'**
  String get dataImportReplace;

  /// No description provided for @dataImportDone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Datensatz übernommen} other{{count} Datensätze übernommen}}'**
  String dataImportDone(int count);

  /// No description provided for @dataImportRejected.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Datensatz abgelehnt} other{{count} Datensätze abgelehnt}}'**
  String dataImportRejected(int count);

  /// No description provided for @dataImportWarnings.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Hinweis} other{{count} Hinweise}}'**
  String dataImportWarnings(int count);

  /// No description provided for @dataImportCancelled.
  ///
  /// In de, this message translates to:
  /// **'Import abgebrochen.'**
  String get dataImportCancelled;

  /// No description provided for @dataImportWorking.
  ///
  /// In de, this message translates to:
  /// **'Import läuft …'**
  String get dataImportWorking;

  /// No description provided for @dataImportSelected.
  ///
  /// In de, this message translates to:
  /// **'Gewählt: {name}'**
  String dataImportSelected(String name);

  /// No description provided for @dataImportSummary.
  ///
  /// In de, this message translates to:
  /// **'Ergebnis des Imports'**
  String get dataImportSummary;

  /// No description provided for @dataBackupTitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherung erstellen'**
  String get dataBackupTitle;

  /// No description provided for @dataBackupPassphrase.
  ///
  /// In de, this message translates to:
  /// **'Passphrase'**
  String get dataBackupPassphrase;

  /// No description provided for @dataBackupPassphraseConfirm.
  ///
  /// In de, this message translates to:
  /// **'Passphrase wiederholen'**
  String get dataBackupPassphraseConfirm;

  /// No description provided for @dataBackupPassphraseHint.
  ///
  /// In de, this message translates to:
  /// **'Mindestens 8 Zeichen. Ohne die Passphrase lässt sich die Sicherung nicht wiederherstellen.'**
  String get dataBackupPassphraseHint;

  /// No description provided for @dataBackupPassphraseMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrasen stimmen nicht überein.'**
  String get dataBackupPassphraseMismatch;

  /// No description provided for @dataBackupPassphraseShort.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrase muss mindestens 8 Zeichen lang sein.'**
  String get dataBackupPassphraseShort;

  /// No description provided for @dataBackupWorking.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wird erstellt …'**
  String get dataBackupWorking;

  /// No description provided for @dataBackupDone.
  ///
  /// In de, this message translates to:
  /// **'Sicherung gespeichert: {name}'**
  String dataBackupDone(String name);

  /// No description provided for @dataBackupCancelled.
  ///
  /// In de, this message translates to:
  /// **'Sicherung abgebrochen.'**
  String get dataBackupCancelled;

  /// No description provided for @dataBackupAction.
  ///
  /// In de, this message translates to:
  /// **'Sicherung speichern'**
  String get dataBackupAction;

  /// No description provided for @dataRestoreTitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wiederherstellen'**
  String get dataRestoreTitle;

  /// No description provided for @dataRestorePassphrase.
  ///
  /// In de, this message translates to:
  /// **'Passphrase der Sicherung'**
  String get dataRestorePassphrase;

  /// No description provided for @dataRestoreWorking.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wird geprüft …'**
  String get dataRestoreWorking;

  /// No description provided for @dataRestoreDone.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wiederhergestellt: {count, plural, =1{1 Datensatz} other{{count} Datensätze}}'**
  String dataRestoreDone(int count);

  /// No description provided for @dataRestoreWrongPassphrase.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrase ist falsch oder die Sicherung wurde verändert.'**
  String get dataRestoreWrongPassphrase;

  /// No description provided for @dataRestoreInvalid.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist keine gültige MorphHealth-Sicherung.'**
  String get dataRestoreInvalid;

  /// No description provided for @dataRestoreAction.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wiederherstellen'**
  String get dataRestoreAction;

  /// No description provided for @dataRestoreCancelled.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellung abgebrochen.'**
  String get dataRestoreCancelled;

  /// No description provided for @dataRestoreConfirm.
  ///
  /// In de, this message translates to:
  /// **'Die Wiederherstellung ersetzt den gesamten lokalen Datenbestand. Fortfahren?'**
  String get dataRestoreConfirm;

  /// No description provided for @dataDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten löschen'**
  String get dataDeleteTitle;

  /// No description provided for @dataDeleteWarning.
  ///
  /// In de, this message translates to:
  /// **'Alle Einträge, Lebensmittel, Perioden, Gewichte, Symptome und Einstellungen werden gelöscht. Der Datenschlüssel wird vernichtet. Das lässt sich nicht rückgängig machen.'**
  String get dataDeleteWarning;

  /// No description provided for @dataDeleteType.
  ///
  /// In de, this message translates to:
  /// **'Geben Sie {word} ein, um zu bestätigen.'**
  String dataDeleteType(String word);

  /// No description provided for @dataDeleteWord.
  ///
  /// In de, this message translates to:
  /// **'LÖSCHEN'**
  String get dataDeleteWord;

  /// No description provided for @dataDeleteDone.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten wurden gelöscht.'**
  String get dataDeleteDone;

  /// No description provided for @dataDeleteWorking.
  ///
  /// In de, this message translates to:
  /// **'Daten werden gelöscht …'**
  String get dataDeleteWorking;

  /// No description provided for @dataDeleteAction.
  ///
  /// In de, this message translates to:
  /// **'Endgültig löschen'**
  String get dataDeleteAction;

  /// No description provided for @errorTitle.
  ///
  /// In de, this message translates to:
  /// **'Fehler'**
  String get errorTitle;

  /// No description provided for @errorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Es ist ein Fehler aufgetreten.'**
  String get errorGeneric;

  /// No description provided for @errorInvalidInput.
  ///
  /// In de, this message translates to:
  /// **'Die Eingabe ist ungültig.'**
  String get errorInvalidInput;

  /// No description provided for @errorNotFound.
  ///
  /// In de, this message translates to:
  /// **'Der Eintrag wurde nicht gefunden.'**
  String get errorNotFound;

  /// No description provided for @errorDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Ein solcher Eintrag existiert bereits.'**
  String get errorDuplicate;

  /// No description provided for @errorOverlap.
  ///
  /// In de, this message translates to:
  /// **'Die Periode überschneidet sich mit einer bereits erfassten Periode.'**
  String get errorOverlap;

  /// No description provided for @errorStorage.
  ///
  /// In de, this message translates to:
  /// **'Der lokale Speicher meldet einen Fehler.'**
  String get errorStorage;

  /// No description provided for @errorWrongKey.
  ///
  /// In de, this message translates to:
  /// **'Der Datenschlüssel passt nicht zum Datenbestand.'**
  String get errorWrongKey;

  /// No description provided for @errorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Die Verbindung zur Lebensmitteldatenbank ist fehlgeschlagen.'**
  String get errorNetwork;

  /// No description provided for @errorApi.
  ///
  /// In de, this message translates to:
  /// **'Die Lebensmitteldatenbank hat einen Fehler gemeldet.'**
  String get errorApi;

  /// No description provided for @errorProductNotFound.
  ///
  /// In de, this message translates to:
  /// **'Das Produkt wurde nicht gefunden.'**
  String get errorProductNotFound;

  /// No description provided for @errorOnlineDisabled.
  ///
  /// In de, this message translates to:
  /// **'Die Online-Suche ist deaktiviert.'**
  String get errorOnlineDisabled;

  /// No description provided for @errorImportInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das Dokument ist kein gültiger MorphHealth-Export.'**
  String get errorImportInvalid;

  /// No description provided for @errorUnsupportedVersion.
  ///
  /// In de, this message translates to:
  /// **'Die Version des Dokuments wird nicht unterstützt.'**
  String get errorUnsupportedVersion;

  /// No description provided for @errorDocumentTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß.'**
  String get errorDocumentTooLarge;

  /// No description provided for @errorIo.
  ///
  /// In de, this message translates to:
  /// **'Beim Lesen oder Schreiben der Datei ist ein Fehler aufgetreten.'**
  String get errorIo;

  /// No description provided for @errorNoPicker.
  ///
  /// In de, this message translates to:
  /// **'Auf dem Gerät ist keine Dokumentauswahl verfügbar.'**
  String get errorNoPicker;

  /// No description provided for @errorKeyMissing.
  ///
  /// In de, this message translates to:
  /// **'Der Datenschlüssel fehlt, obwohl ein Datenbestand vorhanden ist.'**
  String get errorKeyMissing;

  /// No description provided for @errorKeyUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Der Schlüssel des Android Keystore ist nicht verfügbar.'**
  String get errorKeyUnavailable;

  /// No description provided for @errorKeyUnwrapFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Datenschlüssel konnte nicht entschlüsselt werden.'**
  String get errorKeyUnwrapFailed;

  /// No description provided for @errorKeystoreUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Der Android Keystore konnte keinen Schlüssel erzeugen.'**
  String get errorKeystoreUnavailable;

  /// No description provided for @errorBackupInvalid.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist keine gültige MorphHealth-Sicherung.'**
  String get errorBackupInvalid;

  /// No description provided for @errorBackupWrongPassphrase.
  ///
  /// In de, this message translates to:
  /// **'Die Passphrase ist falsch oder die Sicherung wurde verändert.'**
  String get errorBackupWrongPassphrase;

  /// No description provided for @errorStartTitle.
  ///
  /// In de, this message translates to:
  /// **'MorphHealth konnte nicht starten'**
  String get errorStartTitle;

  /// No description provided for @errorStartHint.
  ///
  /// In de, this message translates to:
  /// **'Der lokale Datenbestand lässt sich nicht öffnen. Wenn Sie keine Sicherung haben, können Sie neu beginnen. Der vorhandene Bestand wird dabei gelöscht.'**
  String get errorStartHint;

  /// No description provided for @errorStartFresh.
  ///
  /// In de, this message translates to:
  /// **'Daten löschen und neu beginnen'**
  String get errorStartFresh;

  /// No description provided for @errorStartFreshConfirm.
  ///
  /// In de, this message translates to:
  /// **'Der vorhandene Datenbestand wird endgültig gelöscht. Fortfahren?'**
  String get errorStartFreshConfirm;

  /// No description provided for @errorDetails.
  ///
  /// In de, this message translates to:
  /// **'Technische Details'**
  String get errorDetails;

  /// No description provided for @recoveryWarningsTitle.
  ///
  /// In de, this message translates to:
  /// **'Hinweise zur Datenwiederherstellung'**
  String get recoveryWarningsTitle;

  /// No description provided for @recoveryWarningsHint.
  ///
  /// In de, this message translates to:
  /// **'Beim Öffnen des Datenbestands wurden beschädigte Zeilen entfernt.'**
  String get recoveryWarningsHint;

  /// No description provided for @bootOpening.
  ///
  /// In de, this message translates to:
  /// **'Datenbestand wird geöffnet …'**
  String get bootOpening;

  /// No description provided for @bootPreparingKey.
  ///
  /// In de, this message translates to:
  /// **'Datenschlüssel wird vorbereitet …'**
  String get bootPreparingKey;

  /// No description provided for @licenseOff.
  ///
  /// In de, this message translates to:
  /// **'Lebensmitteldaten stammen aus Open Food Facts (Open Database License, ODbL).'**
  String get licenseOff;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
