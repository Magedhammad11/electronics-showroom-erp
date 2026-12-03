// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'نظام إدارة المعرض';

  @override
  String get account => 'الحساب';

  @override
  String get accountInfo => 'بيانات الحساب';

  @override
  String get action => 'الإجراء';

  @override
  String get actionApprove => 'موافقة';

  @override
  String get actionAssignDelivery => 'إسناد للمندوب';

  @override
  String get actionCancel => 'إلغاء الطلب';

  @override
  String get actionConfirmDelivery => 'تأكيد التسليم';

  @override
  String get actionCreateInvoice => 'إنشاء فاتورة';

  @override
  String get actionMarkArrived => 'الوصول للعميل';

  @override
  String get actionMarkOutForDelivery => 'خرج للتوصيل';

  @override
  String get actionMarkReceived => 'تأكيد الاستلام';

  @override
  String get actionPrepare => 'بدء التجهيز';

  @override
  String get actionReady => 'جاهز للاستلام';

  @override
  String get actionReject => 'رفض';

  @override
  String get activate => 'تفعيل';

  @override
  String get activeProduct => 'منتج نشط';

  @override
  String get activeProductHint =>
      'المنتجات غير النشطة لا تظهر للفنيين ولا في نقطة البيع';

  @override
  String get addCategory => 'إضافة تصنيف';

  @override
  String get addProduct => 'إضافة منتج';

  @override
  String get address => 'العنوان';

  @override
  String get addRole => 'إضافة دور';

  @override
  String get addToCart => 'أضف للسلة';

  @override
  String get addUser => 'إضافة مستخدم';

  @override
  String get adjustStock => 'تسوية المخزون';

  @override
  String get all => 'الكل';

  @override
  String get allProducts => 'كل المنتجات';

  @override
  String get approveConfirm =>
      'الموافقة ستحجز الكميات لهذا الطلب. هل تريد المتابعة؟';

  @override
  String get approvedBy => 'وافق عليه';

  @override
  String get area => 'المنطقة';

  @override
  String get assignDeliveryTitle => 'اختر مندوب التوصيل';

  @override
  String get assignedTotal => 'المسندة';

  @override
  String get available => 'المتاح';

  @override
  String get avgDeliveryTime => 'متوسط وقت التوصيل';

  @override
  String get barcode => 'الباركود';

  @override
  String get basicInfo => 'البيانات الأساسية';

  @override
  String get browseCatalog => 'تصفح المنتجات';

  @override
  String get byDay => 'يومي';

  @override
  String get byMonth => 'شهري';

  @override
  String byUser(String name) {
    return 'بواسطة $name';
  }

  @override
  String get call => 'اتصال';

  @override
  String get camera => 'الكاميرا';

  @override
  String get cameraUnavailable => 'الكاميرا غير متاحة. اكتب الكود بالأسفل.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get cancelInvoice => 'إلغاء الفاتورة';

  @override
  String get cancellationReason => 'سبب الإلغاء';

  @override
  String get cancelOrder => 'إلغاء الطلب';

  @override
  String get cancelReason => 'سبب الإلغاء';

  @override
  String get cartEmpty => 'السلة فارغة';

  @override
  String cartWithCount(int count) {
    return 'السلة ($count)';
  }

  @override
  String get cashier => 'الكاشير';

  @override
  String get category => 'التصنيف';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get changePhoto => 'تغيير الصورة';

  @override
  String get checkout => 'إتمام البيع';

  @override
  String get chooseImage => 'اختيار صورة';

  @override
  String get city => 'المدينة';

  @override
  String get clear => 'مسح';

  @override
  String get clearCart => 'تفريغ السلة';

  @override
  String get code => 'الكود';

  @override
  String get codes => 'رمز QR والباركود';

  @override
  String get confirm => 'تأكيد';

  @override
  String confirmDeleteNamed(String name) {
    return 'حذف \"$name\"؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get confirmPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get continueToOrder => 'متابعة';

  @override
  String get createdAt => 'تاريخ الإنشاء';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get customer => 'العميل';

  @override
  String get customerName => 'اسم العميل';

  @override
  String get customerSignature => 'توقيع العميل';

  @override
  String get darkMode => 'الوضع الداكن';

  @override
  String get dateRange => 'الفترة';

  @override
  String get deactivate => 'تعطيل';

  @override
  String get delete => 'حذف';

  @override
  String get deleteCategory => 'حذف التصنيف';

  @override
  String get deletedSuccessfully => 'تم الحذف بنجاح';

  @override
  String get deleteProduct => 'حذف المنتج';

  @override
  String get deleteRole => 'حذف الدور';

  @override
  String get deleteUser => 'حذف المستخدم';

  @override
  String get deliveredAt => 'تاريخ التسليم';

  @override
  String get deliveredOrdersValue => 'قيمة الطلبات المسلّمة';

  @override
  String get deliveredToday => 'تم تسليمها اليوم';

  @override
  String deliveryAssigned(String name) {
    return 'تم الإسناد إلى $name';
  }

  @override
  String get deliveryConfirmed => 'تم تأكيد التسليم';

  @override
  String get deliveryProof => 'صورة إثبات التسليم';

  @override
  String get deliveryProofRequired => 'إلزام إثبات التسليم';

  @override
  String get deliveryProofRequiredHint =>
      'يجب على المندوب إرفاق صورة وتوقيع العميل';

  @override
  String get deliveryRep => 'مندوب التوصيل';

  @override
  String get description => 'الوصف';

  @override
  String get detailedAddress => 'العنوان التفصيلي';

  @override
  String get discount => 'الخصم';

  @override
  String get discountTooHigh => 'الخصم لا يمكن أن يتجاوز الإجمالي';

  @override
  String get discountTotal => 'إجمالي الخصومات';

  @override
  String get downloadCsv => 'تحميل CSV';

  @override
  String get edit => 'تعديل';

  @override
  String get editCategory => 'تعديل التصنيف';

  @override
  String get editProduct => 'تعديل المنتج';

  @override
  String get editRole => 'تعديل الدور';

  @override
  String get editUser => 'تعديل المستخدم';

  @override
  String get email => 'البريد الإلكتروني';

  @override
  String get emptyList => 'لا توجد بيانات بعد';

  @override
  String get enterCodeManually => 'أو اكتب الكود';

  @override
  String get entityType => 'نوع السجل';

  @override
  String get errorAccountInactive => 'حسابك معطّل';

  @override
  String get errorForbidden => 'لا تملك صلاحية لهذا الإجراء';

  @override
  String get errorInProgress => 'هذا الطلب قيد التنفيذ، انتظر قليلاً';

  @override
  String get errorInsufficientStock => 'الكمية المتاحة غير كافية';

  @override
  String get errorInvalidTransition =>
      'هذا الإجراء غير مسموح في الحالة الحالية';

  @override
  String get errorNetwork =>
      'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get errorNotFound => 'غير موجود';

  @override
  String get errorServer => 'خطأ في الخادم، حاول لاحقاً';

  @override
  String get errorTimeout => 'انتهت مهلة الاتصال بالخادم';

  @override
  String get errorTitle => 'حدث خطأ';

  @override
  String get errorTooManyRequests => 'محاولات كثيرة، انتظر دقيقة';

  @override
  String get errorUnauthenticated => 'انتهت الجلسة، سجّل الدخول مرة أخرى';

  @override
  String get errorUnknown => 'خطأ غير متوقع';

  @override
  String get errorValidation => 'يرجى مراجعة البيانات المدخلة';

  @override
  String get estimatedTotal => 'الإجمالي التقديري';

  @override
  String exportedFile(String name) {
    return 'تم حفظ $name';
  }

  @override
  String get fieldRequired => 'مطلوب';

  @override
  String get finalPriceNote => 'الأسعار النهائية يحددها النظام';

  @override
  String get flash => 'الفلاش';

  @override
  String get gallery => 'المعرض';

  @override
  String get goHome => 'الرئيسية';

  @override
  String get governorate => 'المحافظة';

  @override
  String get hidePassword => 'إخفاء كلمة المرور';

  @override
  String get history => 'السجل';

  @override
  String get imageTooLarge => 'حجم الصورة أكبر من 4 ميجابايت';

  @override
  String inCartCount(int count) {
    return '$count في السلة';
  }

  @override
  String get initialQuantity => 'الكمية الافتتاحية';

  @override
  String get inProgress => 'قيد التنفيذ';

  @override
  String get insufficientStockTitle => 'الكمية غير كافية';

  @override
  String get invalidNumber => 'رقم غير صالح';

  @override
  String get invoice => 'فاتورة';

  @override
  String get invoiceCancelled => 'تم إلغاء الفاتورة';

  @override
  String get invoiceCreated => 'تم إنشاء الفاتورة';

  @override
  String get invoicesCount => 'عدد الفواتير';

  @override
  String get invoiceStatusCancelled => 'ملغاة';

  @override
  String get invoiceStatusPaid => 'مدفوعة';

  @override
  String invoicesTodayCount(int count) {
    return '$count فاتورة اليوم';
  }

  @override
  String get items => 'الأصناف';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنف',
      many: '$count صنفاً',
      few: '$count أصناف',
      two: 'صنفان',
      one: 'صنف واحد',
      zero: 'لا أصناف',
    );
    return '$_temp0';
  }

  @override
  String get itemsLabel => 'الأصناف';

  @override
  String get kpiInDelivery => 'قيد التوصيل';

  @override
  String get kpiNewOrders => 'طلبات جديدة';

  @override
  String get kpiPreparing => 'قيد التجهيز';

  @override
  String get kpiPreparingHint => 'موافق عليها + تجهيز + جاهزة';

  @override
  String get kpiProducts => 'المنتجات';

  @override
  String get label => 'الاسم الظاهر';

  @override
  String get language => 'اللغة';

  @override
  String get latitude => 'خط العرض';

  @override
  String get lightMode => 'الوضع الفاتح';

  @override
  String get live => 'مباشر';

  @override
  String get liveConnected => 'التحديثات المباشرة متصلة';

  @override
  String get liveDisconnected => 'التحديثات المباشرة غير متصلة';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get loginField => 'البريد الإلكتروني أو الهاتف';

  @override
  String get loginSubtitle => 'سجّل دخولك للمتابعة';

  @override
  String get loginTitle => 'مرحباً بعودتك';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get logoutConfirm => 'هل تريد تسجيل الخروج؟';

  @override
  String get longitude => 'خط الطول';

  @override
  String get lowStock => 'مخزون منخفض';

  @override
  String get lowStockAlerts => 'تنبيهات المخزون المنخفض';

  @override
  String get lowStockAlertsHint => 'إشعار المديرين عند وصول المنتج للحد الأدنى';

  @override
  String get lowStockProducts => 'منتجات مخزونها منخفض';

  @override
  String get markAllRead => 'تعليم الكل كمقروء';

  @override
  String get markRead => 'تعليم كمقروء';

  @override
  String get memberSince => 'عضو منذ';

  @override
  String get minimumStock => 'الحد الأدنى للمخزون';

  @override
  String minValue(String value) {
    return 'يجب ألا يقل عن $value';
  }

  @override
  String get more => 'المزيد';

  @override
  String get myOrdersOverview => 'طلباتي';

  @override
  String get name => 'الاسم';

  @override
  String get navAuditLogs => 'سجل التدقيق';

  @override
  String get navCart => 'السلة';

  @override
  String get navCatalog => 'المنتجات';

  @override
  String get navCategories => 'التصنيفات';

  @override
  String get navDashboard => 'لوحة التحكم';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navInventory => 'المخزون';

  @override
  String get navInvoices => 'الفواتير';

  @override
  String get navMyDeliveries => 'توصيلاتي';

  @override
  String get navMyOrders => 'طلباتي';

  @override
  String get navOrders => 'الطلبات';

  @override
  String get navPos => 'نقطة البيع';

  @override
  String get navProducts => 'المنتجات';

  @override
  String get navReports => 'التقارير';

  @override
  String get navRoles => 'الأدوار والصلاحيات';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get navUsers => 'المستخدمون';

  @override
  String get newAvailableQuantity => 'الكمية المتاحة الجديدة';

  @override
  String get newOrder => 'طلب جديد';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get newValues => 'القيم الجديدة';

  @override
  String get noAccessArea => 'لا توجد شاشات متاحة لحسابك. تواصل مع المسؤول.';

  @override
  String get noData => 'لا توجد بيانات لهذه الفترة';

  @override
  String get noDeliveryReps => 'لا يوجد مندوبون نشطون';

  @override
  String get noHistory => 'لا يوجد سجل بعد';

  @override
  String get noInvoices => 'لا توجد فواتير';

  @override
  String get noLowStock => 'كل المنتجات فوق الحد الأدنى';

  @override
  String get noNotifications => 'لا توجد إشعارات';

  @override
  String get noOrders => 'لا توجد طلبات';

  @override
  String get noProducts => 'لا توجد منتجات';

  @override
  String get notes => 'ملاحظات';

  @override
  String get notFoundMessage => 'الصفحة المطلوبة غير موجودة.';

  @override
  String get notFoundTitle => 'الصفحة غير موجودة';

  @override
  String get notifications => 'الإشعارات';

  @override
  String get noTransactions => 'لا توجد حركات';

  @override
  String get offline => 'غير متصل';

  @override
  String get ok => 'حسناً';

  @override
  String get oldValues => 'القيم السابقة';

  @override
  String get openMap => 'فتح الخريطة';

  @override
  String get operations => 'التشغيل';

  @override
  String get optional => 'اختياري';

  @override
  String get order => 'الطلب';

  @override
  String get orderApproved => 'تمت الموافقة وحجز المخزون';

  @override
  String get orderCancelled => 'تم إلغاء الطلب';

  @override
  String orderCreated(String number) {
    return 'تم إرسال الطلب $number للموافقة';
  }

  @override
  String get orderDetails => 'تفاصيل الطلب';

  @override
  String get orderRejected => 'تم رفض الطلب';

  @override
  String get ordersOverview => 'ملخص الطلبات';

  @override
  String get ordersTotal => 'إجمالي الطلبات';

  @override
  String get orderSummary => 'ملخص الطلب';

  @override
  String get orderUpdated => 'تم تحديث الطلب';

  @override
  String get outOfStock => 'نفدت الكمية';

  @override
  String get password => 'كلمة المرور';

  @override
  String get passwordChanged => 'تم تغيير كلمة المرور';

  @override
  String get passwordKeepHint => 'اتركها فارغة للإبقاء على كلمة المرور الحالية';

  @override
  String get passwordsDontMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get passwordTooShort => '8 أحرف على الأقل';

  @override
  String get payment => 'الدفع';

  @override
  String get paymentCash => 'نقدي';

  @override
  String get paymentInstapay => 'إنستاباي';

  @override
  String get paymentMethod => 'طريقة الدفع';

  @override
  String get period => 'الفترة';

  @override
  String get permissions => 'الصلاحيات';

  @override
  String permissionsCount(int count) {
    return '$count صلاحية';
  }

  @override
  String get phone => 'الهاتف';

  @override
  String get posEmptyHint => 'امسح باركود أو اضغط على منتج لإضافته';

  @override
  String get posSearchHint => 'امسح الباركود أو ابحث عن منتج…';

  @override
  String get preferences => 'التفضيلات';

  @override
  String get pricingAndStock => 'السعر والمخزون';

  @override
  String get print => 'طباعة';

  @override
  String get printCountLabel => 'عدد مرات الطباعة';

  @override
  String get printLabel => 'طباعة ملصق';

  @override
  String get product => 'المنتج';

  @override
  String productAdded(String name) {
    return 'تمت إضافة $name';
  }

  @override
  String get productImage => 'صورة المنتج';

  @override
  String productNotFoundCode(String code) {
    return 'لا يوجد منتج بالكود \"$code\"';
  }

  @override
  String get products => 'المنتجات';

  @override
  String productsCount(int count) {
    return '$count منتج';
  }

  @override
  String get profile => 'الملف الشخصي';

  @override
  String get proofRequiredError => 'صورة الإثبات وتوقيع العميل مطلوبان';

  @override
  String get purchasePrice => 'سعر الشراء';

  @override
  String get qrCode => 'رمز QR';

  @override
  String qtyAvailable(int count) {
    return 'المتاح: $count';
  }

  @override
  String get quantity => 'الكمية';

  @override
  String get reason => 'السبب';

  @override
  String get recentOrders => 'أحدث الطلبات';

  @override
  String get recipient => 'المستلم';

  @override
  String get recipientName => 'اسم المستلم';

  @override
  String get refresh => 'تحديث';

  @override
  String get rejectionReason => 'سبب الرفض';

  @override
  String get remove => 'إزالة';

  @override
  String get reportBestSelling => 'الأكثر مبيعاً';

  @override
  String get reportDelivery => 'أداء المندوبين';

  @override
  String get reportInventoryMovement => 'حركة المخزون';

  @override
  String get reportLowStock => 'المخزون المنخفض';

  @override
  String get reportSummary => 'الملخص';

  @override
  String get reportTechnicians => 'أداء الفنيين';

  @override
  String get reprint => 'إعادة طباعة';

  @override
  String get reserved => 'المحجوز';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get retrySameOrderHint =>
      'انقطع الاتصال. اضغط إعادة المحاولة — لن يتكرر الطلب.';

  @override
  String get revenue => 'الإيراد';

  @override
  String get role => 'الدور';

  @override
  String get roleDelivery => 'مندوب توصيل';

  @override
  String get roleKey => 'مفتاح الدور (إنجليزي بدون مسافات)';

  @override
  String get roleManager => 'مدير';

  @override
  String get roleSuperAdmin => 'مدير عام';

  @override
  String get roleTechnician => 'فني';

  @override
  String get saleCompleted => 'تمت عملية البيع';

  @override
  String get salesChart => 'المبيعات';

  @override
  String get salesToday => 'مبيعات اليوم';

  @override
  String get salesTotal => 'إجمالي المبيعات';

  @override
  String get save => 'حفظ';

  @override
  String get savedSuccessfully => 'تم الحفظ بنجاح';

  @override
  String get scanCode => 'مسح الكود';

  @override
  String get search => 'بحث';

  @override
  String get searchInvoices => 'رقم الفاتورة أو العميل أو الهاتف';

  @override
  String get searchOrders => 'رقم الطلب أو العميل أو الهاتف';

  @override
  String get searchProducts => 'الاسم أو الكود أو SKU أو الباركود';

  @override
  String get searchUsers => 'الاسم أو البريد أو الهاتف';

  @override
  String get selectProduct => 'اختر منتجاً';

  @override
  String get sellingPrice => 'سعر البيع';

  @override
  String get share => 'مشاركة';

  @override
  String get showPassword => 'إظهار كلمة المرور';

  @override
  String get signature => 'التوقيع';

  @override
  String get signHere => 'اطلب من العميل التوقيع داخل المربع';

  @override
  String get sku => 'SKU';

  @override
  String get sold => 'المباع';

  @override
  String get source => 'المصدر';

  @override
  String get sourceOrder => 'طلب';

  @override
  String get sourcePos => 'بيع مباشر';

  @override
  String get status => 'الحالة';

  @override
  String get statusActive => 'نشط';

  @override
  String get statusApproved => 'تمت الموافقة';

  @override
  String get statusArrived => 'وصل للعميل';

  @override
  String get statusAssigned => 'مسند للمندوب';

  @override
  String get statusCancelled => 'ملغي';

  @override
  String get statusDelivered => 'تم التسليم';

  @override
  String get statusInactive => 'غير نشط';

  @override
  String get statusOutForDelivery => 'خرج للتوصيل';

  @override
  String get statusPendingApproval => 'بانتظار الموافقة';

  @override
  String get statusPreparing => 'قيد التجهيز';

  @override
  String get statusReadyForPickup => 'جاهز للاستلام';

  @override
  String get statusReceived => 'استلمه المندوب';

  @override
  String get statusRejected => 'مرفوض';

  @override
  String get statusTimeline => 'مراحل الطلب';

  @override
  String get stockAdded => 'تمت إضافة المخزون';

  @override
  String get stockAdjusted => 'تمت تسوية المخزون';

  @override
  String get stockIn => 'إضافة مخزون';

  @override
  String get storeAddress => 'عنوان المتجر';

  @override
  String get storeInfo => 'بيانات المتجر';

  @override
  String get storeName => 'اسم المتجر';

  @override
  String get storePhone => 'هاتف المتجر';

  @override
  String get submitOrder => 'إرسال الطلب';

  @override
  String get subtotal => 'الإجمالي قبل الخصم';

  @override
  String get switchCamera => 'تبديل الكاميرا';

  @override
  String get systemMode => 'حسب النظام';

  @override
  String get tabActive => 'جارية';

  @override
  String get tabClosed => 'مرفوضة / ملغاة';

  @override
  String get tabHistory => 'السجل';

  @override
  String get tabInDelivery => 'قيد التوصيل';

  @override
  String get tabNew => 'جديدة';

  @override
  String get tabNewAssigned => 'مسندة جديدة';

  @override
  String get tabProcessing => 'قيد التنفيذ';

  @override
  String get takePhoto => 'التقاط صورة';

  @override
  String get taxNumber => 'الرقم الضريبي';

  @override
  String get technician => 'الفني';

  @override
  String get thankYou => 'شكراً لتعاملكم معنا';

  @override
  String get theme => 'المظهر';

  @override
  String get total => 'الإجمالي';

  @override
  String totalCount(int count) {
    return 'الإجمالي: $count';
  }

  @override
  String get totalQuantity => 'إجمالي الكمية';

  @override
  String get transactions => 'الحركات';

  @override
  String get transactionsCount => 'عدد الحركات';

  @override
  String get txAdjustment => 'تسوية';

  @override
  String get txDeliver => 'تسليم';

  @override
  String get txRelease => 'فك حجز';

  @override
  String get txReserve => 'حجز';

  @override
  String get txSale => 'بيع';

  @override
  String get txSaleReversal => 'مرتجع بيع';

  @override
  String get txStockIn => 'إضافة مخزون';

  @override
  String get type => 'النوع';

  @override
  String get unitPrice => 'سعر الوحدة';

  @override
  String get unread => 'غير مقروءة';

  @override
  String get updatedAt => 'آخر تحديث';

  @override
  String get view => 'عرض';

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get viewOrder => 'عرض الطلب';

  @override
  String get walkInCustomer => 'عميل نقدي';

  @override
  String welcomeUser(String name) {
    return 'أهلاً، $name';
  }

  @override
  String get workDescription => 'وصف العمل';

  @override
  String get workDetails => 'تفاصيل العمل';
}
