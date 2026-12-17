import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../l10n/app_localizations.dart';

/// Übersetzt Fehler der Kernbibliothek und der Plattform in eine
/// verständliche Meldung der eingestellten Sprache.
String describeError(BuildContext context, Object error) {
  final l10n = AppLocalizations.of(context);
  if (error is MorphHealthException) {
    switch (error.code) {
      case ErrorCodes.invalidInput:
        return l10n.errorInvalidInput;
      case ErrorCodes.notFound:
        return l10n.errorNotFound;
      case ErrorCodes.duplicate:
        return l10n.errorDuplicate;
      case ErrorCodes.overlap:
        return l10n.errorOverlap;
      case ErrorCodes.storageError:
        return l10n.errorStorage;
      case ErrorCodes.wrongKey:
        return l10n.errorWrongKey;
      case ErrorCodes.networkError:
        return l10n.errorNetwork;
      case ErrorCodes.apiError:
        return l10n.errorApi;
      case ErrorCodes.productNotFound:
        return l10n.errorProductNotFound;
      case ErrorCodes.onlineDisabled:
        return l10n.errorOnlineDisabled;
      case ErrorCodes.importInvalid:
        return l10n.errorImportInvalid;
      case ErrorCodes.unsupportedVersion:
        return l10n.errorUnsupportedVersion;
      case ErrorCodes.backupInvalid:
        return l10n.errorBackupInvalid;
      case ErrorCodes.backupWrongPassphrase:
        return l10n.errorBackupWrongPassphrase;
      case ErrorCodes.ioError:
        return l10n.errorIo;
      case 'document_too_large':
        return l10n.errorDocumentTooLarge;
      case 'no_picker':
        return l10n.errorNoPicker;
      case 'key_missing':
        return l10n.errorKeyMissing;
      case 'key_unavailable':
        return l10n.errorKeyUnavailable;
      case 'key_unwrap_failed':
        return l10n.errorKeyUnwrapFailed;
      case 'keystore_unavailable':
        return l10n.errorKeystoreUnavailable;
      default:
        return l10n.errorGeneric;
    }
  }
  return l10n.errorGeneric;
}

/// Technische Einzelheiten für Fehlerdialoge.
String errorDetails(Object error) {
  if (error is MorphHealthException) {
    return '${error.code}: ${error.message}';
  }
  return error.toString();
}
