import '../../../localization/l10n.dart';

/// Localized label of an order list tab key.
String orderTabLabel(AppLocalizations l, String key) => switch (key) {
  'all' => l.all,
  'new' => l.tabNew,
  'processing' => l.tabProcessing,
  'in_delivery' => l.tabInDelivery,
  'delivered' => l.statusDelivered,
  'closed' => l.tabClosed,
  'active' => l.tabActive,
  'history' => l.tabHistory,
  'assigned' => l.tabNewAssigned,
  'received' => l.statusReceived,
  'on_the_way' => l.statusOutForDelivery,
  _ => key,
};
