import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../config/theme/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/permissions.dart';
import '../../core/utils/formatters.dart';
import '../../localization/l10n.dart';
import '../../models/product.dart';
import '../../providers/auth_provider.dart';
import '../../providers/realtime_providers.dart';
import '../../providers/repository_providers.dart';
import '../../router/route_paths.dart';
import '../../services/pdf/product_label_pdf.dart';
import '../../shared/utils/image_pick.dart';
import '../../shared/widgets/app_page.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/dialogs.dart';
import '../../shared/widgets/feedback.dart';
import '../../shared/widgets/state_views.dart';
import '../inventory/widgets/stock_dialogs.dart';
import 'product_providers.dart';

/// Product detail: QR + barcode, quantities, label printing, stock actions.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final value = ref.watch(productDetailProvider(productId));
    ref.listenRealtime((e) {
      if (e.inventory?.productId == productId) ref.invalidate(productDetailProvider(productId));
    });
    return AppPage(
      title: value.value?.name ?? l.product,
      body: AsyncValueView<Product>(
        value: value,
        onRetry: () => ref.invalidate(productDetailProvider(productId)),
        data: (p) => _ProductDetailBody(product: p),
      ),
    );
  }
}

class _ProductDetailBody extends ConsumerStatefulWidget {
  const _ProductDetailBody({required this.product});

  final Product product;

  @override
  ConsumerState<_ProductDetailBody> createState() => _ProductDetailBodyState();
}

class _ProductDetailBodyState extends ConsumerState<_ProductDetailBody> {
  bool _busy = false;

  Product get p => widget.product;

  void _reload() => ref.invalidate(productDetailProvider(p.id));

  Future<void> _guard(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      _reload();
      if (mounted) showSuccessSnack(context, success);
    } catch (e) {
      if (mounted) await showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changeImage() async {
    final img = await pickImageFile(context);
    if (img == null || !mounted) return;
    await _guard(() => ref.read(productRepositoryProvider).uploadImage(p.id, img), context.l10n.savedSuccessfully);
  }

  Future<void> _toggleActive() async {
    final l = context.l10n;
    final next = p.isActive ? RecordStatus.inactive : RecordStatus.active;
    final input = ProductInput(
      categoryId: p.categoryId ?? p.category?.id ?? 0,
      name: p.name,
      code: p.code,
      sku: p.sku ?? p.code,
      barcode: p.barcode,
      description: p.description,
      purchasePrice: p.purchasePrice ?? 0,
      sellingPrice: p.sellingPrice,
      minimumStock: p.minimumStock,
      status: next,
    );
    await _guard(() => ref.read(productRepositoryProvider).update(p.id, input), l.savedSuccessfully);
  }

  Future<void> _delete() async {
    final l = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l.deleteProduct,
      message: l.confirmDeleteNamed(p.name),
      destructive: true,
      confirmLabel: l.delete,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(productRepositoryProvider).delete(p.id);
      if (!mounted) return;
      showSuccessSnack(context, l.deletedSuccessfully);
      context.go(RoutePaths.managerProducts);
    } catch (e) {
      if (mounted) await showApiError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _printLabel() async {
    final locale = Localizations.localeOf(context).languageCode;
    try {
      await Printing.layoutPdf(
        name: 'label-${p.code}',
        onLayout: (_) => buildProductLabelPdf(p, locale: locale),
      );
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = Formatters.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    final canManage = user?.can(Permissions.productsManage) ?? false;
    final canStockIn = user?.can(Permissions.inventoryManage) ?? false;
    final canAdjust = user?.can(Permissions.inventoryAdjust) ?? false;
    final qr = (p.qrCode?.isNotEmpty ?? false) ? p.qrCode! : p.code;
    final barcodeData = (p.barcode?.isNotEmpty ?? false) ? p.barcode! : p.code;

    final actions = Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (canManage)
          FilledButton.icon(
            onPressed: _busy ? null : () => context.push(RoutePaths.productEdit(p.id)).then((_) => _reload()),
            icon: const Icon(Icons.edit_outlined),
            label: Text(l.edit),
          ),
        OutlinedButton.icon(
          onPressed: _printLabel,
          icon: const Icon(Icons.print_outlined),
          label: Text(l.printLabel),
        ),
        if (canStockIn)
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    if (await showStockInDialog(context, p)) _reload();
                  },
            icon: const Icon(Icons.add_box_outlined),
            label: Text(l.stockIn),
          ),
        if (canAdjust)
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    if (await showAdjustDialog(context, p)) _reload();
                  },
            icon: const Icon(Icons.tune),
            label: Text(l.adjustStock),
          ),
        if (canManage)
          OutlinedButton.icon(
            onPressed: _busy ? null : _toggleActive,
            icon: Icon(p.isActive ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            label: Text(p.isActive ? l.deactivate : l.activate),
          ),
        if (canManage)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: _busy ? null : _delete,
            icon: const Icon(Icons.delete_outline),
            label: Text(l.delete),
          ),
      ],
    );

    final info = SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  NetImage(url: p.imageUrl, size: 120),
                  if (canManage)
                    PositionedDirectional(
                      bottom: 4,
                      end: 4,
                      child: IconButton.filled(
                        tooltip: l.chooseImage,
                        iconSize: 18,
                        onPressed: _busy ? null : _changeImage,
                        icon: const Icon(Icons.photo_camera_outlined),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    if (p.category != null) Text(p.category!.name),
                    const SizedBox(height: 8),
                    Text(
                      f.money(p.sellingPrice),
                      style: theme.textTheme.headlineSmall?.copyWith(color: AppColors.gold, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        Pill(
                          label: l.recordStatusLabel(p.status),
                          color: p.isActive ? AppColors.success : const Color(0xFF9E9E9E),
                        ),
                        if (p.isLowStock) Pill(label: l.lowStock, color: AppColors.danger, icon: Icons.warning_amber_rounded),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InfoRow(label: l.code, value: p.code),
          InfoRow(label: l.sku, value: p.sku ?? ''),
          InfoRow(label: l.barcode, value: p.barcode ?? ''),
          InfoRow(label: l.qrCode, value: p.qrCode ?? ''),
          if (p.purchasePrice != null) InfoRow(label: l.purchasePrice, value: f.money(p.purchasePrice)),
          InfoRow(label: l.minimumStock, value: '${p.minimumStock}'),
          if (p.description != null && p.description!.isNotEmpty) InfoRow(label: l.description, value: p.description!),
          InfoRow(label: l.updatedAt, value: f.dateTime(p.updatedAt)),
        ],
      ),
    );

    final stock = KpiGrid(
      minTileWidth: 170,
      children: [
        KpiCard(label: l.available, value: f.number(p.availableQuantity), icon: Icons.inventory_2_outlined, color: AppColors.success),
        if (p.reservedQuantity != null)
          KpiCard(label: l.reserved, value: f.number(p.reservedQuantity), icon: Icons.lock_clock_outlined, color: AppColors.warning),
        if (p.soldQuantity != null)
          KpiCard(label: l.sold, value: f.number(p.soldQuantity), icon: Icons.sell_outlined, color: AppColors.iceBlue),
      ],
    );

    final codes = SectionCard(
      title: l.codes,
      icon: Icons.qr_code_2,
      child: Wrap(
        spacing: 24,
        runSpacing: 16,
        alignment: WrapAlignment.center,
        children: [
          Container(
            color: const Color(0xFFFFFFFF),
            padding: const EdgeInsets.all(8),
            child: QrImageView(data: qr, size: 150, backgroundColor: const Color(0xFFFFFFFF)),
          ),
          Container(
            color: const Color(0xFFFFFFFF),
            padding: const EdgeInsets.all(12),
            child: BarcodeWidget(
              barcode: Barcode.code128(),
              data: barcodeData,
              width: 240,
              height: 110,
              style: const TextStyle(color: Color(0xFF000000), fontSize: 12),
            ),
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        ContentWidth(
          maxWidth: 1000,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              actions,
              const SizedBox(height: 12),
              info,
              const SizedBox(height: 12),
              stock,
              const SizedBox(height: 12),
              codes,
              const SizedBox(height: 40),
            ],
          ),
        ),
      ],
    );
  }
}
