import 'package:material_ui/material_ui.dart';

import '../../config/theme/app_colors.dart';
import '../../localization/l10n.dart';
import '../../network/api_exception.dart';
import 'dialogs.dart';

/// Global messenger so realtime banners can be shown from anywhere.
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

void showSuccessSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFFFFFFFF)),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: AppColors.success,
    ),
  );
}

void showErrorSnack(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(context.l10n.errorMessage(error)),
      backgroundColor: Theme.of(context).colorScheme.error,
    ),
  );
}

/// Errors with details (insufficient stock, validation lists) get a dialog;
/// others a snackbar.
Future<void> showApiError(BuildContext context, Object error) async {
  if (error is ApiException &&
      (error.isInsufficientStock || (error.errors.isNotEmpty && !error.isValidation))) {
    await showApiErrorDialog(context, error);
  } else if (error is ApiException && error.isValidation && error.errors.length > 1) {
    await showApiErrorDialog(context, error);
  } else {
    showErrorSnack(context, error);
  }
}
