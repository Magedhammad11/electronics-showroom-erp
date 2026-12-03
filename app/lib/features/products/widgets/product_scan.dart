import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../localization/l10n.dart';
import '../../../models/product.dart';
import '../../../network/api_exception.dart';
import '../../../providers/repository_providers.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/scanner_page.dart';

/// Looks up a product by exact code (GET /products/lookup). Shows a
/// friendly message when not found.
Future<Product?> lookupProductByCode(BuildContext context, WidgetRef ref, String code) async {
  final l = context.l10n;
  if (code.trim().isEmpty) return null;
  try {
    return await ref.read(productRepositoryProvider).lookup(code);
  } on ApiException catch (e) {
    if (!context.mounted) return null;
    if (e.code == ApiErrorCode.notFound) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.productNotFoundCode(code))));
    } else {
      showErrorSnack(context, e);
    }
    return null;
  }
}

/// Opens the camera scanner then looks the code up.
Future<Product?> scanAndLookupProduct(BuildContext context, WidgetRef ref) async {
  final code = await scanBarcode(context);
  if (code == null || !context.mounted) return null;
  return lookupProductByCode(context, ref, code);
}
