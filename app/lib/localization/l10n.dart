import 'package:flutter/widgets.dart';

import '../constants/app_constants.dart';
import '../constants/order_actions.dart';
import '../constants/order_status.dart';
import '../constants/roles.dart';
import '../network/api_exception.dart';
import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Labels for API enum-like values.
extension DomainLabels on AppLocalizations {
  String orderStatusLabel(String status) => switch (status) {
    OrderStatus.pendingApproval => statusPendingApproval,
    OrderStatus.approved => statusApproved,
    OrderStatus.preparing => statusPreparing,
    OrderStatus.readyForPickup => statusReadyForPickup,
    OrderStatus.assigned => statusAssigned,
    OrderStatus.received => statusReceived,
    OrderStatus.outForDelivery => statusOutForDelivery,
    OrderStatus.arrived => statusArrived,
    OrderStatus.delivered => statusDelivered,
    OrderStatus.rejected => statusRejected,
    OrderStatus.cancelled => statusCancelled,
    _ => status,
  };

  String orderActionLabel(String action) => switch (action) {
    OrderAction.approve => actionApprove,
    OrderAction.reject => actionReject,
    OrderAction.prepare => actionPrepare,
    OrderAction.ready => actionReady,
    OrderAction.assignDelivery => actionAssignDelivery,
    OrderAction.markReceived => actionMarkReceived,
    OrderAction.markOutForDelivery => actionMarkOutForDelivery,
    OrderAction.markArrived => actionMarkArrived,
    OrderAction.confirmDelivery => actionConfirmDelivery,
    OrderAction.cancel => actionCancel,
    OrderAction.createInvoice => actionCreateInvoice,
    _ => action,
  };

  String txTypeLabel(String type) => switch (type) {
    InventoryTxType.stockIn => txStockIn,
    InventoryTxType.adjustment => txAdjustment,
    InventoryTxType.reserve => txReserve,
    InventoryTxType.release => txRelease,
    InventoryTxType.deliver => txDeliver,
    InventoryTxType.sale => txSale,
    InventoryTxType.saleReversal => txSaleReversal,
    _ => type,
  };

  String paymentLabel(String method) => switch (method) {
    PaymentMethod.cash => paymentCash,
    PaymentMethod.instapay => paymentInstapay,
    _ => method,
  };

  String invoiceStatusLabel(String status) => switch (status) {
    InvoiceStatus.paid => invoiceStatusPaid,
    InvoiceStatus.cancelled => invoiceStatusCancelled,
    _ => status,
  };

  String invoiceSourceLabel(String source) => switch (source) {
    InvoiceSource.pos => sourcePos,
    InvoiceSource.order => sourceOrder,
    _ => source,
  };

  String recordStatusLabel(String status) => switch (status) {
    RecordStatus.active => statusActive,
    RecordStatus.inactive => statusInactive,
    _ => status,
  };

  String roleLabel(String name, [String? fallback]) => switch (name) {
    RoleNames.superAdmin => roleSuperAdmin,
    RoleNames.manager => roleManager,
    RoleNames.technician => roleTechnician,
    RoleNames.delivery => roleDelivery,
    _ => (fallback == null || fallback.isEmpty) ? name : fallback,
  };

  /// User-facing message for any error (server message first).
  String errorMessage(Object? error) {
    if (error is ApiException) {
      if (error.message.trim().isNotEmpty) return error.message;
      return switch (error.code) {
        ApiErrorCode.network => errorNetwork,
        ApiErrorCode.timeout => errorTimeout,
        ApiErrorCode.unauthenticated => errorUnauthenticated,
        ApiErrorCode.forbidden => errorForbidden,
        ApiErrorCode.accountInactive => errorAccountInactive,
        ApiErrorCode.notFound => errorNotFound,
        ApiErrorCode.invalidTransition => errorInvalidTransition,
        ApiErrorCode.insufficientStock => errorInsufficientStock,
        ApiErrorCode.idempotencyInProgress => errorInProgress,
        ApiErrorCode.validation => errorValidation,
        ApiErrorCode.tooManyRequests => errorTooManyRequests,
        ApiErrorCode.serverError => errorServer,
        _ => errorUnknown,
      };
    }
    return errorUnknown;
  }
}
