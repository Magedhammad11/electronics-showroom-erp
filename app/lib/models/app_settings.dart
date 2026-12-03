import '../core/utils/json_utils.dart';

/// `GET /settings` / `PUT /settings`.
class AppSettings {
  const AppSettings({
    this.storeName = '',
    this.storePhone,
    this.storeAddress,
    this.taxNumber,
    this.deliveryProofRequired = false,
    this.lowStockAlerts = true,
  });

  factory AppSettings.fromJson(Json json) => AppSettings(
    storeName: asString(json['store_name']),
    storePhone: asStringOrNull(json['store_phone']),
    storeAddress: asStringOrNull(json['store_address']),
    taxNumber: asStringOrNull(json['tax_number']),
    deliveryProofRequired: asBool(json['delivery_proof_required']),
    lowStockAlerts: asBool(json['low_stock_alerts'], true),
  );

  final String storeName;
  final String? storePhone;
  final String? storeAddress;
  final String? taxNumber;
  final bool deliveryProofRequired;
  final bool lowStockAlerts;

  Json toJson() => {
    'store_name': storeName,
    'store_phone': storePhone,
    'store_address': storeAddress,
    'tax_number': taxNumber,
    'delivery_proof_required': deliveryProofRequired,
    'low_stock_alerts': lowStockAlerts,
  };
}
