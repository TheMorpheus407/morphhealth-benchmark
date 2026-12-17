/// MorphHealth-Kernbibliothek.
///
/// Enthält das Datenmodell, den verschlüsselten lokalen Speicher, die
/// Nährstofflogik, die Zykluseinschätzung, die Open-Food-Facts-Anbindung und
/// den Wartungszugang. Die Flutter-App und `mh` verwenden ausschließlich
/// diese Bibliothek; es gibt keine zweite Implementierung der Fachlogik.
library;

export 'src/cli/mh_cli.dart';
export 'src/crypto/backup.dart';
export 'src/crypto/crypto.dart';
export 'src/food/off_client.dart';
export 'src/model/cycle.dart';
export 'src/model/diary.dart';
export 'src/model/food.dart';
export 'src/model/hydration.dart';
export 'src/model/nutrients.dart';
export 'src/model/record.dart';
export 'src/model/settings.dart';
export 'src/model/symptom.dart';
export 'src/model/weight.dart';
export 'src/morphhealth.dart' show MorphHealth, kCoreVersion;
export 'src/nutrition/calc.dart';
export 'src/nutrition/off_normalizer.dart';
export 'src/nutrition/off_nutrients.dart';
export 'src/service/cycle_service.dart';
export 'src/service/export_service.dart';
export 'src/service/food_search_service.dart';
export 'src/service/history_service.dart';
export 'src/service/nutrition_service.dart';
export 'src/service/settings_service.dart';
export 'src/service/symptom_service.dart';
export 'src/service/weight_service.dart';
export 'src/storage/journal_store.dart';
export 'src/storage/record_codec.dart';
export 'src/util/clock.dart';
export 'src/util/dates.dart';
export 'src/util/errors.dart';
export 'src/util/ids.dart';
export 'src/util/json.dart';
export 'src/util/notifier.dart';
