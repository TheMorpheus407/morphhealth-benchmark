// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'MorphHealth';

  @override
  String get commonSave => 'Save';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonClose => 'Close';

  @override
  String get commonBack => 'Back';

  @override
  String get commonDone => 'Done';

  @override
  String get commonToday => 'Today';

  @override
  String get commonYesterday => 'Yesterday';

  @override
  String get commonTomorrow => 'Tomorrow';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonOk => 'OK';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonClear => 'Reset';

  @override
  String get commonNone => 'None';

  @override
  String get commonUnknown => 'Unknown';

  @override
  String get commonNote => 'Note';

  @override
  String get commonNotes => 'Notes';

  @override
  String get commonDate => 'Date';

  @override
  String get commonTime => 'Time';

  @override
  String get commonTimeNone => 'No time';

  @override
  String get commonAll => 'All';

  @override
  String get commonMore => 'More';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonOpen => 'Open';

  @override
  String get commonDetails => 'Details';

  @override
  String get commonChange => 'Change';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonApply => 'Apply';

  @override
  String get commonNotSet => 'Not set';

  @override
  String get commonOptional => 'optional';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonNoEntries => 'No entries yet';

  @override
  String get commonNothingFound => 'Nothing found';

  @override
  String get commonPreviousDay => 'Previous day';

  @override
  String get commonNextDay => 'Next day';

  @override
  String get commonPickDate => 'Pick date';

  @override
  String get commonPickTime => 'Pick time';

  @override
  String get commonDeleteConfirmTitle => 'Delete entry?';

  @override
  String get commonDeleteConfirmMessage =>
      'This entry will be permanently removed.';

  @override
  String get commonSaved => 'Saved';

  @override
  String get commonDeleted => 'Deleted';

  @override
  String get commonError => 'Error';

  @override
  String get commonWarning => 'Note';

  @override
  String get commonRequired => 'Required field';

  @override
  String get commonInvalidNumber => 'Please enter a valid number.';

  @override
  String get commonInvalidDate => 'Please enter a valid date.';

  @override
  String get commonUnitGram => 'g';

  @override
  String get commonUnitMilliliter => 'ml';

  @override
  String get commonUnitPortion => 'portion';

  @override
  String get commonUnitPortions => 'portions';

  @override
  String get commonPer100g => 'per 100 g';

  @override
  String get commonPer100ml => 'per 100 ml';

  @override
  String get commonPerPortion => 'per portion';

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
  String get commonDay => 'day';

  @override
  String get commonDays => 'days';

  @override
  String get commonWeek => 'week';

  @override
  String get commonMonth => 'month';

  @override
  String get commonYear => 'year';

  @override
  String get commonNoData => 'No data';

  @override
  String get commonShowMore => 'Show more';

  @override
  String get commonShowLess => 'Show less';

  @override
  String get commonMenu => 'Menu';

  @override
  String get navOverview => 'Overview';

  @override
  String get navNutrition => 'Nutrition';

  @override
  String get navCycle => 'Cycle';

  @override
  String get navWeight => 'Weight';

  @override
  String get navSymptoms => 'Symptoms';

  @override
  String get navHistory => 'History';

  @override
  String get navSettings => 'Settings';

  @override
  String get navTrends => 'Trends';

  @override
  String get navDayDetail => 'Day detail';

  @override
  String get areaNutrition => 'Nutrition';

  @override
  String get areaCycle => 'Cycle';

  @override
  String get areaWeight => 'Weight';

  @override
  String get areaSymptoms => 'Symptoms';

  @override
  String get areaNutritionDesc => 'Food diary with Open Food Facts';

  @override
  String get areaCycleDesc => 'Periods, bleeding and personal estimate';

  @override
  String get areaWeightDesc => 'Weight in kg or lb';

  @override
  String get areaSymptomsDesc => 'Symptoms with intensity from 0 to 10';

  @override
  String get overviewTitle => 'Overview';

  @override
  String get overviewDayDetail => 'Open day detail';

  @override
  String get overviewTrends => 'View trends';

  @override
  String get overviewNoAreas => 'No area shown';

  @override
  String get overviewNoAreasHint =>
      'Choose in the settings which areas appear here.';

  @override
  String get overviewOpenArea => 'Open area';

  @override
  String overviewEntriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'No entries',
    );
    return '$_temp0';
  }

  @override
  String get overviewWater => 'Water';

  @override
  String get overviewCaffeine => 'Caffeine';

  @override
  String get overviewWeightLatest => 'Last recorded';

  @override
  String get overviewWeightNone => 'No weight recorded for this day.';

  @override
  String get overviewWeightNoneAtAll => 'No weight recorded yet.';

  @override
  String get overviewSymptomsNone => 'No symptoms recorded for this day.';

  @override
  String get overviewCycleNone => 'No period recorded yet.';

  @override
  String overviewCycleDay(String day) {
    return 'Cycle day $day';
  }

  @override
  String overviewPeriodDay(String day) {
    return 'Period day $day';
  }

  @override
  String overviewExpectedIn(String days) {
    return 'Expected in $days';
  }

  @override
  String get overviewExpectedToday => 'Expected today';

  @override
  String get overviewOverdue => 'Window passed';

  @override
  String get overviewPeriodOngoing => 'Period ongoing';

  @override
  String get overviewQuickWater => 'Record water';

  @override
  String get overviewAddEntry => 'Add entry';

  @override
  String get overviewAddWeight => 'Record weight';

  @override
  String get overviewAddSymptom => 'Record symptom';

  @override
  String get nutritionTitle => 'Nutrition';

  @override
  String get nutritionAddEntry => 'Add entry';

  @override
  String get nutritionSummary => 'Daily summary';

  @override
  String get nutritionEnergy => 'Calories';

  @override
  String get nutritionProtein => 'Protein';

  @override
  String get nutritionCarbohydrates => 'Carbohydrates';

  @override
  String get nutritionFat => 'Fat';

  @override
  String nutritionGoalOf(String goal) {
    return 'of $goal';
  }

  @override
  String get nutritionNoGoal => 'No goal set';

  @override
  String get nutritionMeals => 'Meals';

  @override
  String get nutritionNoEntries => 'No entries recorded for this day yet.';

  @override
  String nutritionAddToMeal(String meal) {
    return 'Add entry to $meal';
  }

  @override
  String get nutritionNutrients => 'Nutrients';

  @override
  String get nutritionNutrientsFull => 'All nutrients';

  @override
  String nutritionCoverage(String known, String total) {
    return 'known for $known of $total entries';
  }

  @override
  String get nutritionCoverageComplete => 'complete';

  @override
  String get nutritionUnknown => 'unknown';

  @override
  String get nutritionWater => 'Water';

  @override
  String get nutritionWaterQuick => 'Quick capture';

  @override
  String get nutritionWaterCustom => 'Other amount';

  @override
  String get nutritionWaterAmount => 'Water amount (ml)';

  @override
  String get nutritionWaterAdd => 'Record water';

  @override
  String get nutritionWaterEmpty => 'No water recorded for this day yet.';

  @override
  String get nutritionCaffeine => 'Caffeine (additional)';

  @override
  String get nutritionCaffeineAdd => 'Record caffeine';

  @override
  String get nutritionCaffeineAmount => 'Caffeine amount (mg)';

  @override
  String get nutritionCaffeineLabel => 'Label (optional)';

  @override
  String get nutritionCaffeineLabelHint => 'e.g. filter coffee';

  @override
  String get nutritionCaffeineEmpty =>
      'No additional caffeine recorded for this day.';

  @override
  String get nutritionCaffeineFromFood => 'from food';

  @override
  String get nutritionCaffeineExtra => 'additional';

  @override
  String get nutritionCaffeineTotal => 'total';

  @override
  String get nutritionEntryRepeat => 'Repeat';

  @override
  String get nutritionEntryRepeatTitle => 'Repeat entry';

  @override
  String nutritionEntryRepeatMessage(String date) {
    return 'The entry will be added for $date.';
  }

  @override
  String nutritionEntryRepeatDone(String date) {
    return 'Repeated for $date.';
  }

  @override
  String get nutritionEntryApproximate => 'Approximate value';

  @override
  String get nutritionEntryNoNutrients =>
      'No nutrient data available for this food.';

  @override
  String get nutritionEntryMissingFood =>
      'The food was deleted. The nutrients come from the entry\'s snapshot.';

  @override
  String get nutritionEntryDetails => 'Nutrients of this entry';

  @override
  String nutritionEntryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'No entries',
    );
    return '$_temp0';
  }

  @override
  String get nutritionMealEmpty => 'Nothing recorded yet';

  @override
  String get nutritionWaterEdit => 'Edit water';

  @override
  String get nutritionCaffeineEdit => 'Edit caffeine';

  @override
  String get nutritionWaterSaved => 'Water recorded';

  @override
  String get nutritionWaterDeleted => 'Water entry deleted';

  @override
  String get nutritionCaffeineSaved => 'Caffeine recorded';

  @override
  String get nutritionCaffeineDeleted => 'Caffeine entry deleted';

  @override
  String get mealBreakfast => 'Breakfast';

  @override
  String get mealLunch => 'Lunch';

  @override
  String get mealDinner => 'Dinner';

  @override
  String get mealSnack => 'Snack';

  @override
  String get foodSearchTitle => 'Search food';

  @override
  String get foodSearchHint => 'Name or brand';

  @override
  String get foodSearchAction => 'Search';

  @override
  String get foodSearchLocal => 'Local foods';

  @override
  String get foodSearchRemote => 'Open Food Facts';

  @override
  String get foodSearchNoResults => 'No results.';

  @override
  String get foodSearchOnlineDisabled => 'Online search is disabled.';

  @override
  String get foodSearchOnlineDisabledHint =>
      'You can re-enable the search in the settings. Custom foods remain available.';

  @override
  String get foodSearchOffline => 'No connection to the food database.';

  @override
  String get foodSearchLoadMore => 'More results';

  @override
  String foodSearchPage(String page, String pages) {
    return 'Page $page of $pages';
  }

  @override
  String get foodSearchTotalOne => '1 result';

  @override
  String foodSearchTotal(String count) {
    return '$count results';
  }

  @override
  String get foodSearchFavorites => 'Favorites';

  @override
  String get foodSearchCustom => 'Custom foods';

  @override
  String get foodSearchRecent => 'Recently used';

  @override
  String get foodSearchBarcode => 'Barcode';

  @override
  String get foodSearchBarcodeHint => 'Enter barcode number';

  @override
  String get foodSearchBarcodeAction => 'Look up product';

  @override
  String get foodSearchBarcodeInvalid => 'Please enter 4 to 18 digits.';

  @override
  String get foodSearchBarcodeNotFound => 'No product found for this barcode.';

  @override
  String get foodSearchBarcodeFound => 'Product found';

  @override
  String foodSearchOrigin(String origin) {
    return 'Source: $origin';
  }

  @override
  String get foodSearchNoNutrients => 'No nutrient data';

  @override
  String foodSearchNutrientCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nutrients',
      one: '1 nutrient',
    );
    return '$_temp0';
  }

  @override
  String get foodSearchOpenDetails => 'Show details';

  @override
  String get foodSearchAddToDiary => 'Add to diary';

  @override
  String get foodSearchNewCustom => 'Create custom food';

  @override
  String get foodSearchLocalOnly => 'Local search only';

  @override
  String get foodSearchSearching => 'Searching…';

  @override
  String get foodSearchEmptyHint =>
      'Enter a search term or pick a food from the suggestions.';

  @override
  String get foodSearchPickMode => 'Choose a food for the entry';

  @override
  String get foodSearchAdopting => 'Adopting product…';

  @override
  String get foodSearchOnlineToggle => 'Use online search';

  @override
  String get foodSearchTabSearch => 'Search';

  @override
  String get foodSearchTabBarcode => 'Barcode';

  @override
  String get foodDetailTitle => 'Food';

  @override
  String get foodSourceOff => 'Open Food Facts';

  @override
  String get foodSourceCustom => 'Custom food';

  @override
  String get foodBrand => 'Brand';

  @override
  String get foodBarcode => 'Barcode';

  @override
  String get foodPortion => 'Portion';

  @override
  String get foodPortionSize => 'Portion size';

  @override
  String get foodPortionLabel => 'Portion label';

  @override
  String get foodPortionLabelHint => 'e.g. 1 glass';

  @override
  String get foodPortionGrams => 'Portion size (g)';

  @override
  String get foodPortionMilliliters => 'Portion size (ml)';

  @override
  String get foodFavorite => 'Favorite';

  @override
  String get foodFavoriteAdd => 'Mark as favorite';

  @override
  String get foodFavoriteRemove => 'Remove from favorites';

  @override
  String get foodEdit => 'Edit food';

  @override
  String get foodCopyAsCustom => 'Copy as custom food';

  @override
  String get foodDeleteConfirmTitle => 'Delete food?';

  @override
  String get foodDeleteConfirmMessage =>
      'Already recorded entries keep their nutrients.';

  @override
  String get foodValueNotes => 'Notes on data provenance';

  @override
  String get foodNoteOffReadonly =>
      'Products from Open Food Facts cannot be edited. Copy the product to adjust it.';

  @override
  String get foodBasis => 'Basis';

  @override
  String get foodBasis100g => '100 g';

  @override
  String get foodBasis100ml => '100 ml';

  @override
  String get foodBasisPortion => 'Portion';

  @override
  String foodBasisUse(String basis) {
    return 'Provide values for $basis';
  }

  @override
  String get foodName => 'Name';

  @override
  String get foodNameRequired => 'Please enter a name.';

  @override
  String get foodEditorNew => 'Create custom food';

  @override
  String get foodEditorEdit => 'Edit food';

  @override
  String foodNutrientValues(String basis) {
    return 'Nutrients $basis';
  }

  @override
  String foodNutrientHint(String unit) {
    return 'Value in $unit';
  }

  @override
  String get foodLeaveEmpty => 'Leaving a field empty means “unknown”.';

  @override
  String get foodNoBasisSelected => 'Select at least one basis.';

  @override
  String get foodSaved => 'Food saved';

  @override
  String get foodDeleted => 'Food deleted';

  @override
  String get foodCopied => 'Copied as custom food';

  @override
  String foodUsedInEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Used in $count entries',
      one: 'Used in 1 entry',
    );
    return '$_temp0';
  }

  @override
  String get foodNoNutrientData => 'No nutrient data is stored for this food.';

  @override
  String get foodBasisAvailable => 'Available';

  @override
  String get foodBasisNotAvailable => 'Not provided';

  @override
  String get entryTitleNew => 'Add entry';

  @override
  String get entryTitleEdit => 'Edit entry';

  @override
  String get entryFood => 'Food';

  @override
  String get entryFoodChange => 'Change food';

  @override
  String get entryQuantity => 'Amount';

  @override
  String get entryUnit => 'Unit';

  @override
  String get entryMeal => 'Meal';

  @override
  String get entryPreview => 'Nutrients for this amount';

  @override
  String get entrySave => 'Save entry';

  @override
  String get entryDelete => 'Delete entry';

  @override
  String get entryQuantityInvalid => 'Please enter an amount greater than 0.';

  @override
  String get entrySaved => 'Entry saved';

  @override
  String get entryDeleted => 'Entry deleted';

  @override
  String entryPortionInfo(String size, String unit) {
    return '1 portion = $size $unit';
  }

  @override
  String entryUnitNotAvailable(String unit) {
    return 'The unit $unit is not available for this food.';
  }

  @override
  String get entryNoFood => 'No food was selected.';

  @override
  String get nutrient_energy_kcal => 'Calories';

  @override
  String get nutrient_protein => 'Protein';

  @override
  String get nutrient_carbohydrates => 'Carbohydrates';

  @override
  String get nutrient_fat => 'Fat';

  @override
  String get nutrient_saturated_fat => 'Saturated fat';

  @override
  String get nutrient_sugar => 'Sugar';

  @override
  String get nutrient_fiber => 'Fiber';

  @override
  String get nutrient_salt => 'Salt';

  @override
  String get nutrient_sodium => 'Sodium';

  @override
  String get nutrient_caffeine => 'Caffeine';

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
  String get nutrient_calcium => 'Calcium';

  @override
  String get nutrient_iron => 'Iron';

  @override
  String get nutrient_magnesium => 'Magnesium';

  @override
  String get nutrient_potassium => 'Potassium';

  @override
  String get nutrient_zinc => 'Zinc';

  @override
  String get nutrient_selenium => 'Selenium';

  @override
  String get nutrient_iodine => 'Iodine';

  @override
  String get nutrient_phosphorus => 'Phosphorus';

  @override
  String get nutrientGroup_energy => 'Energy';

  @override
  String get nutrientGroup_macros => 'Macronutrients';

  @override
  String get nutrientGroup_details => 'Other nutrients';

  @override
  String get nutrientGroup_vitamins => 'Vitamins';

  @override
  String get nutrientGroup_minerals => 'Minerals';

  @override
  String get valueNote_prepared => 'The values apply to the prepared product.';

  @override
  String get valueNote_serving_values => 'The values refer to one portion.';

  @override
  String get valueNote_basis_assumed_100g =>
      'The basis was assumed to be 100 g.';

  @override
  String get valueNote_basis_maybe_100ml => 'The basis might be 100 ml.';

  @override
  String get valueNote_serving_converted =>
      'The portion values were converted.';

  @override
  String get valueNote_per_100ml => 'Only values per 100 ml are available.';

  @override
  String get valueNote_partly_estimated => 'Some values were estimated.';

  @override
  String get valueNote_density_approx =>
      'The portion size was converted using an assumed density (1 g ≈ 1 ml).';

  @override
  String valueNote_skipped_unknown_unit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count values with an unknown unit were skipped.',
      one: '1 value with an unknown unit was skipped.',
    );
    return '$_temp0';
  }

  @override
  String valueNote_skipped_implausible(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count implausible values were skipped.',
      one: '1 implausible value was skipped.',
    );
    return '$_temp0';
  }

  @override
  String valueNote_unknown(String code) {
    return 'Note: $code';
  }

  @override
  String get cycleTitle => 'Cycle';

  @override
  String get cycleCalendar => 'Calendar';

  @override
  String get cycleForecast => 'Personal estimate';

  @override
  String get cycleForecastDisabled =>
      'The estimate is disabled. The tracker is used as a diary only.';

  @override
  String get cycleForecastDisclaimer =>
      'Personal documentation and planning – not a diagnosis, not ovulation calculation and not a contraceptive method.';

  @override
  String get cycleStatus => 'Status';

  @override
  String get cycleExpectedStart => 'Expected start';

  @override
  String get cycleWindow => 'Window';

  @override
  String cycleDaysUntil(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get cycleToday => 'today';

  @override
  String get cycleOverdue => 'Window passed';

  @override
  String get cycleDayLabel => 'Cycle day';

  @override
  String cycleDay(String day) {
    return 'Cycle day $day';
  }

  @override
  String get cycleMedianLength => 'Typical cycle length';

  @override
  String get cycleMedianPeriod => 'Typical period length';

  @override
  String get cycleRegularity => 'Regularity';

  @override
  String get cycleConfidence => 'Confidence';

  @override
  String cyclePeriodsRecorded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count periods recorded',
      one: '1 period recorded',
    );
    return '$_temp0';
  }

  @override
  String cycleCyclesAnalyzed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cycles analyzed',
      one: '1 cycle analyzed',
    );
    return '$_temp0';
  }

  @override
  String cycleCyclesExcluded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cycles excluded',
      one: '1 cycle excluded',
    );
    return '$_temp0';
  }

  @override
  String get cycleExplanation => 'Explanation';

  @override
  String get cycleWhy => 'How is this estimate derived?';

  @override
  String get cycleHistory => 'History';

  @override
  String get cycleHistoryEmpty => 'No periods recorded yet.';

  @override
  String cyclePeriodLength(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get cyclePeriodOngoing => 'ongoing';

  @override
  String get cyclePeriodStart => 'Start';

  @override
  String get cyclePeriodEnd => 'End';

  @override
  String get cyclePeriodOngoingSwitch => 'Period is still ongoing';

  @override
  String get cyclePeriodNotes => 'Notes';

  @override
  String get cyclePeriodNew => 'Add period';

  @override
  String get cyclePeriodEdit => 'Edit period';

  @override
  String get cyclePeriodSave => 'Save period';

  @override
  String get cyclePeriodDelete => 'Delete period';

  @override
  String get cyclePeriodDeleteConfirm =>
      'The period and its bleeding days will be removed.';

  @override
  String get cyclePeriodSaved => 'Period saved';

  @override
  String get cyclePeriodDeleted => 'Period deleted';

  @override
  String get cycleStartHere => 'Period starts here';

  @override
  String get cycleEndHere => 'Period ends here';

  @override
  String get cycleBleeding => 'Bleeding';

  @override
  String get cycleBleedingAdd => 'Record bleeding';

  @override
  String get cycleBleedingEdit => 'Edit bleeding';

  @override
  String get cycleBleedingClear => 'Remove bleeding';

  @override
  String get cycleBleedingIntensity => 'Flow intensity';

  @override
  String get cycleBleedingNotes => 'Notes on bleeding';

  @override
  String get cycleBleedingSaved => 'Bleeding saved';

  @override
  String get cycleBleedingCleared => 'Bleeding removed';

  @override
  String get cycleFlowNone => 'Not specified';

  @override
  String get flow_spotting => 'Spotting';

  @override
  String get flow_light => 'Light';

  @override
  String get flow_medium => 'Medium';

  @override
  String get flow_heavy => 'Heavy';

  @override
  String get cycleLegendPeriod => 'Period';

  @override
  String get cycleLegendWindow => 'Expected window';

  @override
  String get cycleLegendExpected => 'Expected start';

  @override
  String get cycleLegendToday => 'Today';

  @override
  String get cycleSelectedDay => 'Selected day';

  @override
  String get cycleNoPeriodOnDay => 'No period recorded on this day.';

  @override
  String get cycleSymptomsOnDay => 'Symptoms on this day';

  @override
  String get cycleOpenDay => 'Open day detail';

  @override
  String get cycleMonthPrevious => 'Previous month';

  @override
  String get cycleMonthNext => 'Next month';

  @override
  String get cycleMonthCurrent => 'Current month';

  @override
  String get cyclePeriodOverlap => 'This period overlaps an existing period.';

  @override
  String get cycleFlowApply => 'Apply flow intensity to all days';

  @override
  String get cycleFlowApplyHint =>
      'Optional. Existing daily records are overwritten.';

  @override
  String cycleDayInfo(String day) {
    return 'Day $day';
  }

  @override
  String cycleExpectedOn(String date) {
    return 'Expected on $date';
  }

  @override
  String cycleWindowRange(String from, String to) {
    return '$from to $to';
  }

  @override
  String get cycleLastPeriod => 'Last period';

  @override
  String cycleCalendarDayLabel(String date, String state) {
    return '$date: $state';
  }

  @override
  String get cycleStatePeriod => 'period';

  @override
  String get cycleStateWindow => 'expected window';

  @override
  String get cycleStateExpected => 'expected start';

  @override
  String get cycleStateNone => 'no record';

  @override
  String get forecastStatus_no_data => 'No data';

  @override
  String get forecastStatus_insufficient_data => 'Insufficient data';

  @override
  String get forecastStatus_ok => 'Within window';

  @override
  String get forecastStatus_overdue => 'Window passed';

  @override
  String get regularity_unknown => 'unknown';

  @override
  String get regularity_regular => 'regular';

  @override
  String get regularity_somewhat_variable => 'somewhat variable';

  @override
  String get regularity_irregular => 'irregular';

  @override
  String get confidence_none => 'none';

  @override
  String get confidence_low => 'low';

  @override
  String get confidence_medium => 'medium';

  @override
  String get confidence_high => 'high';

  @override
  String get weightTitle => 'Weight';

  @override
  String get weightLatest => 'Current';

  @override
  String get weightChange7 => 'Change (7 days)';

  @override
  String get weightChange28 => 'Change (28 days)';

  @override
  String get weightAdd => 'Record weight';

  @override
  String get weightEdit => 'Edit weight';

  @override
  String get weightValue => 'Weight';

  @override
  String get weightUnit => 'Unit';

  @override
  String get weightList => 'Entries';

  @override
  String get weightEmpty => 'No weight entries yet.';

  @override
  String get weightTrend => 'Trend';

  @override
  String get weightSaved => 'Weight saved';

  @override
  String get weightDeleted => 'Weight entry deleted';

  @override
  String get weightDuplicate => 'An entry already exists for this date.';

  @override
  String get weightDuplicateEdit => 'Edit existing entry';

  @override
  String get weightInvalid => 'Please enter a weight greater than 0.';

  @override
  String get weightNoneForRange => 'No data in this range.';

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
    return 'Weight on $date';
  }

  @override
  String get weightAverage => 'Average in range';

  @override
  String get symptomTitle => 'Symptoms';

  @override
  String get symptomAdd => 'Record symptom';

  @override
  String get symptomEdit => 'Edit symptom';

  @override
  String get symptomName => 'Symptom name';

  @override
  String get symptomNameHint => 'e.g. headache';

  @override
  String get symptomIntensity => 'Intensity';

  @override
  String symptomIntensityValue(String value) {
    return '$value of 10';
  }

  @override
  String get symptomIntensity0 => '0 – not present';

  @override
  String get symptomIntensity10 => '10 – very strong';

  @override
  String get symptomList => 'Entries';

  @override
  String get symptomEmpty => 'No symptoms recorded yet.';

  @override
  String get symptomFilter => 'Symptom';

  @override
  String get symptomFilterAll => 'All symptoms';

  @override
  String symptomTrend(String name) {
    return 'Trend for $name';
  }

  @override
  String get symptomKnownNames => 'Known symptoms';

  @override
  String get symptomSaved => 'Symptom saved';

  @override
  String get symptomDeleted => 'Symptom deleted';

  @override
  String get symptomNameRequired => 'Please enter a name.';

  @override
  String symptomIntensityLabel(String value) {
    return 'Intensity $value/10';
  }

  @override
  String get historyTitle => 'History';

  @override
  String get historySearchHint => 'Free text';

  @override
  String get historyFilterArea => 'Area';

  @override
  String get historyFilterFrom => 'From';

  @override
  String get historyFilterTo => 'To';

  @override
  String historyResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String historyLoadMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count more results',
      one: 'Show 1 more result',
    );
    return '$_temp0';
  }

  @override
  String get historyEmpty => 'No entries in the selected range.';

  @override
  String get historyOpenDay => 'Open day detail';

  @override
  String get historyEditEntry => 'Edit entry';

  @override
  String get historyClearFilters => 'Reset filters';

  @override
  String historyFilterActive(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filters active',
      one: '1 filter active',
    );
    return '$_temp0';
  }

  @override
  String get historySearchHintLong => 'Search term, e.g. food or symptom';

  @override
  String get historyDateRange => 'Date range';

  @override
  String get historyDateRangeNone => 'Entire range';

  @override
  String get historyKindDiary => 'Food entry';

  @override
  String get historyKindWater => 'Water';

  @override
  String get historyKindCaffeine => 'Caffeine';

  @override
  String get historyKindPeriod => 'Period';

  @override
  String get historyKindBleeding => 'Bleeding';

  @override
  String get historyKindWeight => 'Weight';

  @override
  String get historyKindSymptom => 'Symptom';

  @override
  String get dayDetailTitle => 'Day detail';

  @override
  String get dayDetailNutrition => 'Nutrition';

  @override
  String get dayDetailHydration => 'Water and caffeine';

  @override
  String get dayDetailWeight => 'Weight';

  @override
  String get dayDetailCycle => 'Period and bleeding';

  @override
  String get dayDetailSymptoms => 'Symptoms';

  @override
  String get dayDetailNothing => 'Nothing recorded for this day.';

  @override
  String get trendTitle => 'Trends';

  @override
  String get trendRange7 => '7 days';

  @override
  String get trendRange28 => '28 days';

  @override
  String get trendMetric => 'Metric';

  @override
  String get trendMetricNutrient => 'Nutrient';

  @override
  String get trendMetricWater => 'Water';

  @override
  String get trendMetricCaffeine => 'Caffeine';

  @override
  String get trendMetricWeight => 'Weight';

  @override
  String get trendMetricSymptom => 'Symptom';

  @override
  String get trendAverage => 'Average';

  @override
  String get trendMin => 'Minimum';

  @override
  String get trendMax => 'Maximum';

  @override
  String get trendSum => 'Total';

  @override
  String trendDaysWithData(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days with data',
      one: '1 day with data',
    );
    return '$_temp0';
  }

  @override
  String get trendNoData => 'No data in this range.';

  @override
  String get trendGoal => 'Goal';

  @override
  String trendChartLabel(String metric, String days) {
    return 'Trend: $metric over $days days';
  }

  @override
  String get trendValues => 'Daily values';

  @override
  String trendIncomplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Values are missing on $count days.',
      one: 'Values are missing on 1 day.',
    );
    return '$_temp0';
  }

  @override
  String get trendSelectSymptom => 'Select symptom';

  @override
  String get trendSelectNutrient => 'Select nutrient';

  @override
  String trendValueOn(String date, String value) {
    return '$date: $value';
  }

  @override
  String get trendNoValue => 'no data';

  @override
  String get trendEndDate => 'End date';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageDe => 'Deutsch';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsAreas => 'Areas in the overview';

  @override
  String get settingsAreasHint =>
      'Hidden areas remain reachable via navigation.';

  @override
  String get settingsWeightUnit => 'Weight unit';

  @override
  String get settingsGoals => 'Daily goals';

  @override
  String get settingsGoalsEdit => 'Edit goals';

  @override
  String get settingsGoalsHint =>
      'Goals are optional. Without a goal the app shows no progress.';

  @override
  String get settingsOnlineSearch => 'Online food search';

  @override
  String get settingsOnlineSearchHint =>
      'Allows requests to Open Food Facts. Without this setting the diary works locally only.';

  @override
  String get settingsForecast => 'Show cycle estimate';

  @override
  String get settingsForecastHint =>
      'The estimate only evaluates your own history.';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsExport => 'Export data';

  @override
  String get settingsExportHint => 'Complete export as JSON in plain text.';

  @override
  String get settingsImport => 'Import data';

  @override
  String get settingsImportHint =>
      'Replaces the local data with an export document.';

  @override
  String get settingsBackup => 'Create backup';

  @override
  String get settingsBackupHint => 'Encrypted and passphrase-protected.';

  @override
  String get settingsRestore => 'Restore backup';

  @override
  String get settingsRestoreHint => 'Replaces the local data with a backup.';

  @override
  String get settingsDeleteAll => 'Delete all data';

  @override
  String get settingsDeleteAllHint =>
      'Removes all local data and the data key.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsRecords => 'Records';

  @override
  String get settingsStorage => 'Storage';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get settingsSecurityText =>
      'All local health data is encrypted with AES-256-GCM. The data key is protected by an Android Keystore key and is never stored in plain text on the device.';

  @override
  String get settingsNoAccount =>
      'No account, no ads, no telemetry, no runtime AI.';

  @override
  String get settingsOffLicense =>
      'Food data: Open Food Facts, Open Database License (ODbL).';

  @override
  String settingsJournalSize(String size) {
    return 'Journal: $size';
  }

  @override
  String settingsRecordsTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '1 record',
    );
    return '$_temp0';
  }

  @override
  String get settingsFoodOrigin => 'Food API origin';

  @override
  String get settingsFoodOriginNone => 'Not configured';

  @override
  String get settingsRecoveryWarnings => 'Notes on data recovery';

  @override
  String get settingsDataDir => 'Data directory';

  @override
  String get settingsKeyWrap => 'Key envelope present';

  @override
  String get settingsKeystore => 'Keystore';

  @override
  String get goalsTitle => 'Daily goals';

  @override
  String get goalsWater => 'Water (ml)';

  @override
  String get goalsEnergy => 'Calories (kcal)';

  @override
  String get goalsProtein => 'Protein (g)';

  @override
  String get goalsCarbohydrates => 'Carbohydrates (g)';

  @override
  String get goalsFat => 'Fat (g)';

  @override
  String get goalsClear => 'Remove goal';

  @override
  String get goalsSaved => 'Goals saved';

  @override
  String get goalsInvalid =>
      'Please enter a number greater than 0 or leave the field empty.';

  @override
  String get goalsHint =>
      'Without a goal no progress is shown. Goals are not a recommendation by the app.';

  @override
  String get dataExportTitle => 'Export data';

  @override
  String get dataExportConfirm =>
      'The export contains all data in plain text. Store the file in a safe place.';

  @override
  String get dataExportAction => 'Save export';

  @override
  String dataExportDone(String name) {
    return 'Export saved: $name';
  }

  @override
  String get dataExportCancelled => 'Export cancelled.';

  @override
  String get dataExportWorking => 'Creating export…';

  @override
  String get dataImportTitle => 'Import data';

  @override
  String get dataImportFile => 'Choose file';

  @override
  String get dataImportConfirm =>
      'The import replaces all local data. Continue?';

  @override
  String get dataImportReplace => 'Replace data';

  @override
  String dataImportDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records imported',
      one: '1 record imported',
    );
    return '$_temp0';
  }

  @override
  String dataImportRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records rejected',
      one: '1 record rejected',
    );
    return '$_temp0';
  }

  @override
  String dataImportWarnings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count warnings',
      one: '1 warning',
    );
    return '$_temp0';
  }

  @override
  String get dataImportCancelled => 'Import cancelled.';

  @override
  String get dataImportWorking => 'Import running…';

  @override
  String dataImportSelected(String name) {
    return 'Selected: $name';
  }

  @override
  String get dataImportSummary => 'Import result';

  @override
  String get dataBackupTitle => 'Create backup';

  @override
  String get dataBackupPassphrase => 'Passphrase';

  @override
  String get dataBackupPassphraseConfirm => 'Repeat passphrase';

  @override
  String get dataBackupPassphraseHint =>
      'At least 8 characters. Without the passphrase the backup cannot be restored.';

  @override
  String get dataBackupPassphraseMismatch => 'The passphrases do not match.';

  @override
  String get dataBackupPassphraseShort =>
      'The passphrase must be at least 8 characters long.';

  @override
  String get dataBackupWorking => 'Creating backup…';

  @override
  String dataBackupDone(String name) {
    return 'Backup saved: $name';
  }

  @override
  String get dataBackupCancelled => 'Backup cancelled.';

  @override
  String get dataBackupAction => 'Save backup';

  @override
  String get dataRestoreTitle => 'Restore backup';

  @override
  String get dataRestorePassphrase => 'Passphrase of the backup';

  @override
  String get dataRestoreWorking => 'Checking backup…';

  @override
  String dataRestoreDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '1 record',
    );
    return 'Backup restored: $_temp0';
  }

  @override
  String get dataRestoreWrongPassphrase =>
      'The passphrase is wrong or the backup was modified.';

  @override
  String get dataRestoreInvalid =>
      'The file is not a valid MorphHealth backup.';

  @override
  String get dataRestoreAction => 'Restore backup';

  @override
  String get dataRestoreCancelled => 'Restore cancelled.';

  @override
  String get dataRestoreConfirm =>
      'The restore replaces all local data. Continue?';

  @override
  String get dataDeleteTitle => 'Delete all data';

  @override
  String get dataDeleteWarning =>
      'All entries, foods, periods, weights, symptoms and settings will be deleted. The data key is destroyed. This cannot be undone.';

  @override
  String dataDeleteType(String word) {
    return 'Type $word to confirm.';
  }

  @override
  String get dataDeleteWord => 'DELETE';

  @override
  String get dataDeleteDone => 'All data has been deleted.';

  @override
  String get dataDeleteWorking => 'Deleting data…';

  @override
  String get dataDeleteAction => 'Delete permanently';

  @override
  String get errorTitle => 'Error';

  @override
  String get errorGeneric => 'An error occurred.';

  @override
  String get errorInvalidInput => 'The input is invalid.';

  @override
  String get errorNotFound => 'The entry was not found.';

  @override
  String get errorDuplicate => 'Such an entry already exists.';

  @override
  String get errorOverlap => 'The period overlaps an existing period.';

  @override
  String get errorStorage => 'The local store reported an error.';

  @override
  String get errorWrongKey => 'The data key does not match the store.';

  @override
  String get errorNetwork => 'The connection to the food database failed.';

  @override
  String get errorApi => 'The food database reported an error.';

  @override
  String get errorProductNotFound => 'The product was not found.';

  @override
  String get errorOnlineDisabled => 'Online search is disabled.';

  @override
  String get errorImportInvalid =>
      'The document is not a valid MorphHealth export.';

  @override
  String get errorUnsupportedVersion =>
      'The document version is not supported.';

  @override
  String get errorDocumentTooLarge => 'The file is too large.';

  @override
  String get errorIo => 'An error occurred while reading or writing the file.';

  @override
  String get errorNoPicker => 'No document picker is available on this device.';

  @override
  String get errorKeyMissing =>
      'The data key is missing although a data store exists.';

  @override
  String get errorKeyUnavailable =>
      'The Android Keystore key is not available.';

  @override
  String get errorKeyUnwrapFailed => 'The data key could not be decrypted.';

  @override
  String get errorKeystoreUnavailable =>
      'The Android Keystore could not create a key.';

  @override
  String get errorBackupInvalid =>
      'The file is not a valid MorphHealth backup.';

  @override
  String get errorBackupWrongPassphrase =>
      'The passphrase is wrong or the backup was modified.';

  @override
  String get errorStartTitle => 'MorphHealth could not start';

  @override
  String get errorStartHint =>
      'The local data store cannot be opened. If you do not have a backup you can start over. The existing data will be deleted.';

  @override
  String get errorStartFresh => 'Delete data and start over';

  @override
  String get errorStartFreshConfirm =>
      'The existing data will be permanently deleted. Continue?';

  @override
  String get errorDetails => 'Technical details';

  @override
  String get recoveryWarningsTitle => 'Notes on data recovery';

  @override
  String get recoveryWarningsHint =>
      'Damaged lines were removed while opening the data store.';

  @override
  String get bootOpening => 'Opening data…';

  @override
  String get bootPreparingKey => 'Preparing data key…';

  @override
  String get licenseOff =>
      'Food data comes from Open Food Facts (Open Database License, ODbL).';
}
