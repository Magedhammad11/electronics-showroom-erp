// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Showroom ERP';

  @override
  String get account => 'Account';

  @override
  String get accountInfo => 'Account information';

  @override
  String get action => 'Action';

  @override
  String get actionApprove => 'Approve';

  @override
  String get actionAssignDelivery => 'Assign delivery';

  @override
  String get actionCancel => 'Cancel order';

  @override
  String get actionConfirmDelivery => 'Confirm delivery';

  @override
  String get actionCreateInvoice => 'Create invoice';

  @override
  String get actionMarkArrived => 'Arrived at customer';

  @override
  String get actionMarkOutForDelivery => 'Out for delivery';

  @override
  String get actionMarkReceived => 'Mark received';

  @override
  String get actionPrepare => 'Start preparing';

  @override
  String get actionReady => 'Ready for pickup';

  @override
  String get actionReject => 'Reject';

  @override
  String get activate => 'Activate';

  @override
  String get activeProduct => 'Active product';

  @override
  String get activeProductHint =>
      'Inactive products are hidden from technicians and the POS';

  @override
  String get addCategory => 'Add category';

  @override
  String get addProduct => 'Add product';

  @override
  String get address => 'Address';

  @override
  String get addRole => 'Add role';

  @override
  String get addToCart => 'Add to cart';

  @override
  String get addUser => 'Add user';

  @override
  String get adjustStock => 'Adjust stock';

  @override
  String get all => 'All';

  @override
  String get allProducts => 'All products';

  @override
  String get approveConfirm =>
      'Approving reserves the stock for this order. Continue?';

  @override
  String get approvedBy => 'Approved by';

  @override
  String get area => 'Area';

  @override
  String get assignDeliveryTitle => 'Choose a delivery representative';

  @override
  String get assignedTotal => 'Assigned';

  @override
  String get available => 'Available';

  @override
  String get avgDeliveryTime => 'Avg. delivery time';

  @override
  String get barcode => 'Barcode';

  @override
  String get basicInfo => 'Basic information';

  @override
  String get browseCatalog => 'Browse catalog';

  @override
  String get byDay => 'By day';

  @override
  String get byMonth => 'By month';

  @override
  String byUser(String name) {
    return 'by $name';
  }

  @override
  String get call => 'Call';

  @override
  String get camera => 'Camera';

  @override
  String get cameraUnavailable =>
      'The camera is not available. Type the code below instead.';

  @override
  String get cancel => 'Cancel';

  @override
  String get cancelInvoice => 'Cancel invoice';

  @override
  String get cancellationReason => 'Cancellation reason';

  @override
  String get cancelOrder => 'Cancel order';

  @override
  String get cancelReason => 'Cancel reason';

  @override
  String get cartEmpty => 'Your cart is empty';

  @override
  String cartWithCount(int count) {
    return 'Cart ($count)';
  }

  @override
  String get cashier => 'Cashier';

  @override
  String get category => 'Category';

  @override
  String get changePassword => 'Change password';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get checkout => 'Checkout';

  @override
  String get chooseImage => 'Choose image';

  @override
  String get city => 'City';

  @override
  String get clear => 'Clear';

  @override
  String get clearCart => 'Clear cart';

  @override
  String get code => 'Code';

  @override
  String get codes => 'QR & barcode';

  @override
  String get confirm => 'Confirm';

  @override
  String confirmDeleteNamed(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String get confirmPassword => 'Confirm new password';

  @override
  String get continueToOrder => 'Continue';

  @override
  String get createdAt => 'Created at';

  @override
  String get currentPassword => 'Current password';

  @override
  String get customer => 'Customer';

  @override
  String get customerName => 'Customer name';

  @override
  String get customerSignature => 'Customer signature';

  @override
  String get darkMode => 'Dark mode';

  @override
  String get dateRange => 'Date range';

  @override
  String get deactivate => 'Deactivate';

  @override
  String get delete => 'Delete';

  @override
  String get deleteCategory => 'Delete category';

  @override
  String get deletedSuccessfully => 'Deleted successfully';

  @override
  String get deleteProduct => 'Delete product';

  @override
  String get deleteRole => 'Delete role';

  @override
  String get deleteUser => 'Delete user';

  @override
  String get deliveredAt => 'Delivered at';

  @override
  String get deliveredOrdersValue => 'Delivered orders value';

  @override
  String get deliveredToday => 'Delivered today';

  @override
  String deliveryAssigned(String name) {
    return 'Assigned to $name';
  }

  @override
  String get deliveryConfirmed => 'Delivery confirmed';

  @override
  String get deliveryProof => 'Delivery proof photo';

  @override
  String get deliveryProofRequired => 'Require delivery proof';

  @override
  String get deliveryProofRequiredHint =>
      'Delivery reps must attach a photo and the customer signature';

  @override
  String get deliveryRep => 'Delivery representative';

  @override
  String get description => 'Description';

  @override
  String get detailedAddress => 'Detailed address';

  @override
  String get discount => 'Discount';

  @override
  String get discountTooHigh => 'The discount cannot exceed the subtotal';

  @override
  String get discountTotal => 'Total discounts';

  @override
  String get downloadCsv => 'Download CSV';

  @override
  String get edit => 'Edit';

  @override
  String get editCategory => 'Edit category';

  @override
  String get editProduct => 'Edit product';

  @override
  String get editRole => 'Edit role';

  @override
  String get editUser => 'Edit user';

  @override
  String get email => 'Email';

  @override
  String get emptyList => 'Nothing here yet';

  @override
  String get enterCodeManually => 'Or type the code';

  @override
  String get entityType => 'Entity type';

  @override
  String get errorAccountInactive => 'Your account is inactive';

  @override
  String get errorForbidden => 'You don\'t have permission for this action';

  @override
  String get errorInProgress =>
      'This request is already being processed, please wait';

  @override
  String get errorInsufficientStock => 'Insufficient stock';

  @override
  String get errorInvalidTransition =>
      'This action is not allowed in the current status';

  @override
  String get errorNetwork =>
      'Cannot reach the server. Check your connection and try again.';

  @override
  String get errorNotFound => 'Not found';

  @override
  String get errorServer => 'Server error, please try again later';

  @override
  String get errorTimeout => 'The server took too long to respond';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get errorTooManyRequests => 'Too many attempts, please wait a minute';

  @override
  String get errorUnauthenticated =>
      'Your session has expired, please log in again';

  @override
  String get errorUnknown => 'Unexpected error';

  @override
  String get errorValidation => 'Please check the entered data';

  @override
  String get estimatedTotal => 'Estimated total';

  @override
  String exportedFile(String name) {
    return 'Saved $name';
  }

  @override
  String get fieldRequired => 'Required';

  @override
  String get finalPriceNote => 'Final prices are confirmed by the system';

  @override
  String get flash => 'Flash';

  @override
  String get gallery => 'Gallery';

  @override
  String get goHome => 'Go home';

  @override
  String get governorate => 'Governorate';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get history => 'History';

  @override
  String get imageTooLarge => 'The image is larger than 4 MB';

  @override
  String inCartCount(int count) {
    return '$count in cart';
  }

  @override
  String get initialQuantity => 'Initial quantity';

  @override
  String get inProgress => 'In progress';

  @override
  String get insufficientStockTitle => 'Insufficient stock';

  @override
  String get invalidNumber => 'Invalid number';

  @override
  String get invoice => 'Invoice';

  @override
  String get invoiceCancelled => 'Invoice cancelled';

  @override
  String get invoiceCreated => 'Invoice created';

  @override
  String get invoicesCount => 'Invoices';

  @override
  String get invoiceStatusCancelled => 'Cancelled';

  @override
  String get invoiceStatusPaid => 'Paid';

  @override
  String invoicesTodayCount(int count) {
    return '$count invoices today';
  }

  @override
  String get items => 'Items';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No items',
    );
    return '$_temp0';
  }

  @override
  String get itemsLabel => 'Items';

  @override
  String get kpiInDelivery => 'In delivery';

  @override
  String get kpiNewOrders => 'New orders';

  @override
  String get kpiPreparing => 'Preparing';

  @override
  String get kpiPreparingHint => 'Approved + preparing + ready';

  @override
  String get kpiProducts => 'Products';

  @override
  String get label => 'Label';

  @override
  String get language => 'Language';

  @override
  String get latitude => 'Latitude';

  @override
  String get lightMode => 'Light mode';

  @override
  String get live => 'Live';

  @override
  String get liveConnected => 'Live updates connected';

  @override
  String get liveDisconnected => 'Live updates disconnected';

  @override
  String get login => 'Log in';

  @override
  String get loginField => 'Email or phone';

  @override
  String get loginSubtitle => 'Sign in to continue';

  @override
  String get loginTitle => 'Welcome back';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Do you want to log out?';

  @override
  String get longitude => 'Longitude';

  @override
  String get lowStock => 'Low stock';

  @override
  String get lowStockAlerts => 'Low stock alerts';

  @override
  String get lowStockAlertsHint =>
      'Notify managers when a product reaches its minimum stock';

  @override
  String get lowStockProducts => 'Low stock products';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get markRead => 'Mark as read';

  @override
  String get memberSince => 'Member since';

  @override
  String get minimumStock => 'Minimum stock';

  @override
  String minValue(String value) {
    return 'Must be at least $value';
  }

  @override
  String get more => 'More';

  @override
  String get myOrdersOverview => 'My orders';

  @override
  String get name => 'Name';

  @override
  String get navAuditLogs => 'Audit logs';

  @override
  String get navCart => 'Cart';

  @override
  String get navCatalog => 'Catalog';

  @override
  String get navCategories => 'Categories';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navHome => 'Home';

  @override
  String get navInventory => 'Inventory';

  @override
  String get navInvoices => 'Invoices';

  @override
  String get navMyDeliveries => 'My deliveries';

  @override
  String get navMyOrders => 'My orders';

  @override
  String get navOrders => 'Orders';

  @override
  String get navPos => 'POS';

  @override
  String get navProducts => 'Products';

  @override
  String get navReports => 'Reports';

  @override
  String get navRoles => 'Roles & permissions';

  @override
  String get navSettings => 'Settings';

  @override
  String get navUsers => 'Users';

  @override
  String get newAvailableQuantity => 'New available quantity';

  @override
  String get newOrder => 'New order';

  @override
  String get newPassword => 'New password';

  @override
  String get newValues => 'New values';

  @override
  String get noAccessArea =>
      'Your account has no screens assigned. Contact the administrator.';

  @override
  String get noData => 'No data for this period';

  @override
  String get noDeliveryReps => 'No active delivery representatives';

  @override
  String get noHistory => 'No history yet';

  @override
  String get noInvoices => 'No invoices';

  @override
  String get noLowStock => 'All products are above minimum stock';

  @override
  String get noNotifications => 'No notifications';

  @override
  String get noOrders => 'No orders';

  @override
  String get noProducts => 'No products';

  @override
  String get notes => 'Notes';

  @override
  String get notFoundMessage => 'The page you requested does not exist.';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notifications => 'Notifications';

  @override
  String get noTransactions => 'No transactions';

  @override
  String get offline => 'Offline';

  @override
  String get ok => 'OK';

  @override
  String get oldValues => 'Old values';

  @override
  String get openMap => 'Open in maps';

  @override
  String get operations => 'Operations';

  @override
  String get optional => 'Optional';

  @override
  String get order => 'Order';

  @override
  String get orderApproved => 'Order approved and stock reserved';

  @override
  String get orderCancelled => 'Order cancelled';

  @override
  String orderCreated(String number) {
    return 'Order $number sent for approval';
  }

  @override
  String get orderDetails => 'Order details';

  @override
  String get orderRejected => 'Order rejected';

  @override
  String get ordersOverview => 'Orders overview';

  @override
  String get ordersTotal => 'Total orders';

  @override
  String get orderSummary => 'Order summary';

  @override
  String get orderUpdated => 'Order updated';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String get password => 'Password';

  @override
  String get passwordChanged => 'Password changed';

  @override
  String get passwordKeepHint => 'Leave empty to keep the current password';

  @override
  String get passwordsDontMatch => 'Passwords do not match';

  @override
  String get passwordTooShort => 'At least 8 characters';

  @override
  String get payment => 'Payment';

  @override
  String get paymentCash => 'Cash';

  @override
  String get paymentInstapay => 'InstaPay';

  @override
  String get paymentMethod => 'Payment method';

  @override
  String get period => 'Period';

  @override
  String get permissions => 'Permissions';

  @override
  String permissionsCount(int count) {
    return '$count permissions';
  }

  @override
  String get phone => 'Phone';

  @override
  String get posEmptyHint => 'Scan a barcode or tap a product to add it';

  @override
  String get posSearchHint => 'Scan a barcode or search products…';

  @override
  String get preferences => 'Preferences';

  @override
  String get pricingAndStock => 'Pricing & stock';

  @override
  String get print => 'Print';

  @override
  String get printCountLabel => 'Print count';

  @override
  String get printLabel => 'Print label';

  @override
  String get product => 'Product';

  @override
  String productAdded(String name) {
    return '$name added';
  }

  @override
  String get productImage => 'Product image';

  @override
  String productNotFoundCode(String code) {
    return 'No product found for \"$code\"';
  }

  @override
  String get products => 'Products';

  @override
  String productsCount(int count) {
    return '$count products';
  }

  @override
  String get profile => 'Profile';

  @override
  String get proofRequiredError =>
      'A proof photo and the customer signature are required';

  @override
  String get purchasePrice => 'Purchase price';

  @override
  String get qrCode => 'QR code';

  @override
  String qtyAvailable(int count) {
    return 'Available: $count';
  }

  @override
  String get quantity => 'Quantity';

  @override
  String get reason => 'Reason';

  @override
  String get recentOrders => 'Recent orders';

  @override
  String get recipient => 'Recipient';

  @override
  String get recipientName => 'Recipient name';

  @override
  String get refresh => 'Refresh';

  @override
  String get rejectionReason => 'Rejection reason';

  @override
  String get remove => 'Remove';

  @override
  String get reportBestSelling => 'Best selling';

  @override
  String get reportDelivery => 'Delivery performance';

  @override
  String get reportInventoryMovement => 'Inventory movement';

  @override
  String get reportLowStock => 'Low stock';

  @override
  String get reportSummary => 'Summary';

  @override
  String get reportTechnicians => 'Technician performance';

  @override
  String get reprint => 'Reprint';

  @override
  String get reserved => 'Reserved';

  @override
  String get retry => 'Retry';

  @override
  String get retrySameOrderHint =>
      'Connection lost. Tap Retry — the same order will not be duplicated.';

  @override
  String get revenue => 'Revenue';

  @override
  String get role => 'Role';

  @override
  String get roleDelivery => 'Delivery representative';

  @override
  String get roleKey => 'Role key (English, no spaces)';

  @override
  String get roleManager => 'Manager';

  @override
  String get roleSuperAdmin => 'Super Admin';

  @override
  String get roleTechnician => 'Technician';

  @override
  String get saleCompleted => 'Sale completed';

  @override
  String get salesChart => 'Sales';

  @override
  String get salesToday => 'Sales today';

  @override
  String get salesTotal => 'Total sales';

  @override
  String get save => 'Save';

  @override
  String get savedSuccessfully => 'Saved successfully';

  @override
  String get scanCode => 'Scan code';

  @override
  String get search => 'Search';

  @override
  String get searchInvoices => 'Invoice no., customer or phone';

  @override
  String get searchOrders => 'Order no., customer or phone';

  @override
  String get searchProducts => 'Name, code, SKU or barcode';

  @override
  String get searchUsers => 'Name, email or phone';

  @override
  String get selectProduct => 'Select product';

  @override
  String get sellingPrice => 'Selling price';

  @override
  String get share => 'Share';

  @override
  String get showPassword => 'Show password';

  @override
  String get signature => 'Signature';

  @override
  String get signHere => 'Ask the customer to sign inside the box';

  @override
  String get sku => 'SKU';

  @override
  String get sold => 'Sold';

  @override
  String get source => 'Source';

  @override
  String get sourceOrder => 'Order';

  @override
  String get sourcePos => 'POS sale';

  @override
  String get status => 'Status';

  @override
  String get statusActive => 'Active';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusArrived => 'Arrived';

  @override
  String get statusAssigned => 'Assigned';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusInactive => 'Inactive';

  @override
  String get statusOutForDelivery => 'Out for delivery';

  @override
  String get statusPendingApproval => 'Pending approval';

  @override
  String get statusPreparing => 'Preparing';

  @override
  String get statusReadyForPickup => 'Ready for pickup';

  @override
  String get statusReceived => 'Received by rep';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusTimeline => 'Status timeline';

  @override
  String get stockAdded => 'Stock added';

  @override
  String get stockAdjusted => 'Stock adjusted';

  @override
  String get stockIn => 'Stock in';

  @override
  String get storeAddress => 'Store address';

  @override
  String get storeInfo => 'Store information';

  @override
  String get storeName => 'Store name';

  @override
  String get storePhone => 'Store phone';

  @override
  String get submitOrder => 'Submit order';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get switchCamera => 'Switch camera';

  @override
  String get systemMode => 'System';

  @override
  String get tabActive => 'Active';

  @override
  String get tabClosed => 'Rejected / cancelled';

  @override
  String get tabHistory => 'History';

  @override
  String get tabInDelivery => 'In delivery';

  @override
  String get tabNew => 'New';

  @override
  String get tabNewAssigned => 'New assigned';

  @override
  String get tabProcessing => 'Processing';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get taxNumber => 'Tax number';

  @override
  String get technician => 'Technician';

  @override
  String get thankYou => 'Thank you for your business';

  @override
  String get theme => 'Theme';

  @override
  String get total => 'Total';

  @override
  String totalCount(int count) {
    return 'Total: $count';
  }

  @override
  String get totalQuantity => 'Total quantity';

  @override
  String get transactions => 'Transactions';

  @override
  String get transactionsCount => 'Transactions';

  @override
  String get txAdjustment => 'Adjustment';

  @override
  String get txDeliver => 'Delivered';

  @override
  String get txRelease => 'Release';

  @override
  String get txReserve => 'Reserve';

  @override
  String get txSale => 'Sale';

  @override
  String get txSaleReversal => 'Sale reversal';

  @override
  String get txStockIn => 'Stock in';

  @override
  String get type => 'Type';

  @override
  String get unitPrice => 'Unit price';

  @override
  String get unread => 'Unread';

  @override
  String get updatedAt => 'Last updated';

  @override
  String get view => 'View';

  @override
  String get viewAll => 'View all';

  @override
  String get viewOrder => 'View order';

  @override
  String get walkInCustomer => 'Walk-in customer';

  @override
  String welcomeUser(String name) {
    return 'Welcome, $name';
  }

  @override
  String get workDescription => 'Work description';

  @override
  String get workDetails => 'Work details';
}
