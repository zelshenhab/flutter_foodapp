import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('ru'),
    Locale('en'),
    Locale('ar'),
    Locale('tt'),
    Locale('es'),
  ];

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  String get _code => locale.languageCode;

  String _t(Map<String, String> values) =>
      values[_code] ?? values['ru'] ?? values.values.first;

  // —— Common / brand ——
  String get appName => _t({
    'ru': 'Адам и Ева',
    'en': 'Adam & Eve',
    'ar': 'آدم وحواء',
    'tt': 'Адам һәм Һава',
    'es': 'Adam & Eve',
  });

  String get retry => _t({
    'ru': 'Повторить',
    'en': 'Retry',
    'ar': 'إعادة المحاولة',
    'tt': 'Кабатлау',
    'es': 'Reintentar',
  });

  String get save => _t({
    'ru': 'Сохранить',
    'en': 'Save',
    'ar': 'حفظ',
    'tt': 'Саклау',
    'es': 'Guardar',
  });

  String get cancel => _t({
    'ru': 'Отмена',
    'en': 'Cancel',
    'ar': 'إلغاء',
    'tt': 'Баш тарту',
    'es': 'Cancelar',
  });

  String get undo => _t({
    'ru': 'Отменить',
    'en': 'Undo',
    'ar': 'تراجع',
    'tt': 'Кире кайтару',
    'es': 'Deshacer',
  });

  String get language => _t({
    'ru': 'Язык',
    'en': 'Language',
    'ar': 'اللغة',
    'tt': 'Тел',
    'es': 'Idioma',
  });

  String get russian => 'Русский';
  String get english => 'English';
  String get arabic => 'العربية';
  String get tatar => 'Татарча';
  String get spanish => 'Español';

  String languageName(String code) {
    switch (code) {
      case 'en':
        return english;
      case 'ar':
        return arabic;
      case 'tt':
        return tatar;
      case 'es':
        return spanish;
      default:
        return russian;
    }
  }

  // —— Nav ——
  String get navMenu => _t({
    'ru': 'Меню',
    'en': 'Menu',
    'ar': 'القائمة',
    'tt': 'Меню',
    'es': 'Menú',
  });

  String get navCart => _t({
    'ru': 'Корзина',
    'en': 'Cart',
    'ar': 'السلة',
    'tt': 'Кәрзин',
    'es': 'Carrito',
  });

  String get navProfile => _t({
    'ru': 'Профиль',
    'en': 'Profile',
    'ar': 'الملف',
    'tt': 'Профиль',
    'es': 'Perfil',
  });

  // —— Auth / Login ——
  String get welcome => _t({
    'ru': 'Добро пожаловать!',
    'en': 'Welcome!',
    'ar': 'مرحباً!',
    'tt': 'Рәхим итегез!',
    'es': '¡Bienvenido!',
  });

  String get welcomeBack => _t({
    'ru': 'С возвращением!',
    'en': 'Welcome back!',
    'ar': 'أهلاً بعودتك!',
    'tt': 'Кабат рәхим итегез!',
    'es': '¡Bienvenido de nuevo!',
  });

  String get alreadyHaveAccount => _t({
    'ru': 'Уже есть аккаунт? Войти по email',
    'en': 'Already have an account? Sign in with email',
    'ar': 'عندك حساب؟ سجّل دخول بالإيميل',
    'tt': 'Аккаунтыгыз бармы? Email белән керегез',
    'es': '¿Ya tienes una cuenta? Inicia sesión con tu email',
  });

  String get createNewAccount => _t({
    'ru': 'Новый пользователь? Создать аккаунт',
    'en': 'New here? Create an account',
    'ar': 'مستخدم جديد؟ أنشئ حساباً',
    'tt': 'Яңа кулланучы? Аккаунт булдыру',
    'es': '¿Eres nuevo? Crea una cuenta',
  });

  String get signInWithEmailHint => _t({
    'ru': 'Введите email — мы отправим код для входа',
    'en': 'Enter your email — we will send a sign-in code',
    'ar': 'أدخل إيميلك — سنرسل رمز الدخول',
    'tt': 'Email кертегез — керү кодын җибәрәбез',
    'es': 'Introduce tu email: te enviaremos un código de acceso',
  });

  String get name => _t({
    'ru': 'Имя',
    'en': 'Name',
    'ar': 'الاسم',
    'tt': 'Исем',
    'es': 'Nombre',
  });

  String get email => _t({
    'ru': 'Email',
    'en': 'Email',
    'ar': 'البريد الإلكتروني',
    'tt': 'Email',
    'es': 'Email',
  });

  String get getCode => _t({
    'ru': 'Получить код',
    'en': 'Get code',
    'ar': 'الحصول على الرمز',
    'tt': 'Код алу',
    'es': 'Obtener código',
  });

  String get agreeHint => _t({
    'ru': 'Чтобы продолжить, подтвердите согласие с документами.',
    'en': 'To continue, please accept the documents.',
    'ar': 'للمتابعة، يرجى الموافقة على المستندات.',
    'tt': 'Дәвам итү өчен документларга ризалыгызны раслагыз.',
    'es': 'Para continuar, acepta los documentos.',
  });

  String get iAccept => _t({
    'ru': 'Я принимаю ',
    'en': 'I accept the ',
    'ar': 'أوافق على ',
    'tt': 'Мин кабул итәм ',
    'es': 'Acepto los ',
  });

  String get andWord => _t({
    'ru': ' и ',
    'en': ' and ',
    'ar': ' و',
    'tt': ' һәм ',
    'es': ' y la ',
  });

  String get termsOfUse => _t({
    'ru': 'Условия использования',
    'en': 'Terms of Use',
    'ar': 'شروط الاستخدام',
    'tt': 'Куллану шартлары',
    'es': 'Términos de uso',
  });

  String get privacyPolicy => _t({
    'ru': 'Политику конфиденциальности',
    'en': 'Privacy Policy',
    'ar': 'سياسة الخصوصية',
    'tt': 'Конфиденциальлек сәясәтен',
    'es': 'Política de privacidad',
  });

  String get privacyPolicyTitle => _t({
    'ru': 'Политика конфиденциальности',
    'en': 'Privacy Policy',
    'ar': 'سياسة الخصوصية',
    'tt': 'Конфиденциальлек сәясәте',
    'es': 'Política de privacidad',
  });

  String get enterOtp => _t({
    'ru': 'Введите код подтверждения',
    'en': 'Enter verification code',
    'ar': 'أدخل رمز التحقق',
    'tt': 'Раслау кодын кертегез',
    'es': 'Introduce el código de verificación',
  });

  String codeSentTo(String email) => _t({
    'ru': 'Код отправлен на $email',
    'en': 'Code sent to $email',
    'ar': 'تم إرسال الرمز إلى $email',
    'tt': 'Код $email адресына җибәрелде',
    'es': 'Código enviado a $email',
  });

  String get verify => _t({
    'ru': 'Подтвердить',
    'en': 'Verify',
    'ar': 'تأكيد',
    'tt': 'Раслау',
    'es': 'Verificar',
  });

  String get didNotGetCode => _t({
    'ru': 'Не получили код?',
    'en': "Didn't get the code?",
    'ar': 'لم يصلك الرمز؟',
    'tt': 'Код килмәдеме?',
    'es': '¿No recibiste el código?',
  });

  String get resendCode => _t({
    'ru': 'Отправить повторно',
    'en': 'Resend',
    'ar': 'إعادة الإرسال',
    'tt': 'Кабат җибәрү',
    'es': 'Reenviar',
  });

  String resendIn(int sec) => _t({
    'ru': 'Отправить повторно через $sec сек.',
    'en': 'Resend in $sec sec.',
    'ar': 'إعادة الإرسال خلال $sec ث.',
    'tt': '$sec сек. соң кабат җибәрү',
    'es': 'Reenviar en $sec s',
  });

  // —— Menu ——
  String get categories => _t({
    'ru': 'Категории',
    'en': 'Categories',
    'ar': 'التصنيفات',
    'tt': 'Категорияләр',
    'es': 'Categorías',
  });

  // —— Menu: header, banners, badges, cart bar ——
  /// "Good morning" etc. by the hour; with the customer's first name if known.
  String greeting(int hour, String? name) {
    final String g;
    if (hour >= 5 && hour < 12) {
      g = _t({
        'ru': 'Доброе утро',
        'en': 'Good morning',
        'ar': 'صباح الخير',
        'tt': 'Хәерле иртә',
        'es': 'Buenos días',
      });
    } else if (hour >= 12 && hour < 17) {
      g = _t({
        'ru': 'Добрый день',
        'en': 'Good afternoon',
        'ar': 'مساء الخير',
        'tt': 'Хәерле көн',
        'es': 'Buenas tardes',
      });
    } else if (hour >= 17 && hour < 23) {
      g = _t({
        'ru': 'Добрый вечер',
        'en': 'Good evening',
        'ar': 'مساء الخير',
        'tt': 'Хәерле кич',
        'es': 'Buenas tardes',
      });
    } else {
      g = _t({
        'ru': 'Доброй ночи',
        'en': 'Good night',
        'ar': 'مساء الخير',
        'tt': 'Хәерле төн',
        'es': 'Buenas noches',
      });
    }
    final n = name?.trim().split(RegExp(r'\s+')).first ?? '';
    return n.isEmpty ? g : '$g, $n';
  }

  String get menuHeadline => _t({
    'ru': 'Что порадует вас сегодня?',
    'en': 'What would you like today?',
    'ar': 'ماذا تحب أن تتذوق اليوم؟',
    'tt': 'Бүген сезне нәрсә шатландыра?',
    'es': '¿Qué te apetece hoy?',
  });

  String get bestseller => _t({
    'ru': 'Хит',
    'en': 'Bestseller',
    'ar': 'الأكثر مبيعًا',
    'tt': 'Хит',
    'es': 'Más vendido',
  });

  String get recentSearches => _t({
    'ru': 'Вы искали',
    'en': 'Recent searches',
    'ar': 'عمليات البحث الأخيرة',
    'tt': 'Сез эзләгән',
    'es': 'Búsquedas recientes',
  });

  String get clearHistory => _t({
    'ru': 'Очистить',
    'en': 'Clear',
    'ar': 'مسح',
    'tt': 'Чистарту',
    'es': 'Borrar',
  });

  /// "3 товара" — with the right Russian plural.
  String cartBarItems(int n) {
    final m10 = n % 10, m100 = n % 100;
    final ru = (m10 == 1 && m100 != 11)
        ? 'товар'
        : (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14))
        ? 'товара'
        : 'товаров';
    return _t({
      'ru': '$n $ru',
      'en': n == 1 ? '1 item' : '$n items',
      'ar': n == 1
          ? 'منتج واحد'
          : n == 2
          ? 'منتجان'
          : (n <= 10 ? '$n منتجات' : '$n منتجًا'),
      'tt': '$n товар',
      'es': n == 1 ? '1 producto' : '$n productos',
    });
  }

  String get viewCart => _t({
    'ru': 'В корзину',
    'en': 'View cart',
    'ar': 'عرض السلة',
    'tt': 'Кәрзингә',
    'es': 'Ver carrito',
  });

  String get searchHint => _t({
    'ru': 'Поиск блюд или категорий',
    'en': 'Search dishes or categories',
    'ar': 'ابحث عن أطباق أو تصنيفات',
    'tt': 'Ашамлыклар яки категорияләр эзләү',
    'es': 'Buscar platos o categorías',
  });

  String get nothingFound => _t({
    'ru': 'Ничего не найдено',
    'en': 'Nothing found',
    'ar': 'لا توجد نتائج',
    'tt': 'Бернәрсә дә табылмады',
    'es': 'No se encontró nada',
  });

  String get menuLoadError => _t({
    'ru': 'Ошибка при загрузке меню',
    'en': 'Failed to load menu',
    'ar': 'فشل تحميل القائمة',
    'tt': 'Менюны йөкләгәндә хата',
    'es': 'No se pudo cargar el menú',
  });

  String itemUnavailable(String id) => _t({
    'ru': 'Товар недоступен для заказа (id: $id)',
    'en': 'Item unavailable for order (id: $id)',
    'ar': 'المنتج غير متاح للطلب (id: $id)',
    'tt': 'Товар заказ өчен мөмкин түгел (id: $id)',
    'es': 'Producto no disponible para pedir (id: $id)',
  });

  String get promoDiscount30 => _t({
    'ru': 'Скидка 30%',
    'en': '30% off',
    'ar': 'خصم 30٪',
    'tt': '30% ташлама',
    'es': '30% de descuento',
  });

  String get promoFirstOrder => _t({
    'ru': 'На первый заказ от 3000₽',
    'en': 'On first order from 3000₽',
    'ar': 'على أول طلب من 3000₽',
    'tt': 'Беренче заказга 3000₽ дан',
    'es': 'En el primer pedido desde 3000₽',
  });

  String get orderNow => _t({
    'ru': 'Заказать',
    'en': 'Order',
    'ar': 'اطلب',
    'tt': 'Заказ бирергә',
    'es': 'Pedir',
  });

  String get locationKazan => _t({
    'ru': 'Казань, Россия',
    'en': 'Kazan, Russia',
    'ar': 'قازان، روسيا',
    'tt': 'Казан, Россия',
    'es': 'Kazán, Rusia',
  });

  String get selectRestaurantAddress => _t({
    'ru': 'Адрес ресторана',
    'en': 'Restaurant address',
    'ar': 'عنوان المطعم',
    'tt': 'Ресторан адресы',
    'es': 'Dirección del restaurante',
  });

  String get openInMaps => _t({
    'ru': 'Открыть на карте',
    'en': 'Open in maps',
    'ar': 'فتح على الخريطة',
    'tt': 'Харитада ачу',
    'es': 'Abrir en mapas',
  });

  String get restaurantAddress => _t({
    'ru': 'Адрес ресторана',
    'en': 'Restaurant address',
    'ar': 'عنوان المطعم',
    'tt': 'Ресторан адресы',
    'es': 'Dirección del restaurante',
  });

  // —— Cart ——
  String get cart => _t({
    'ru': 'Корзина',
    'en': 'Cart',
    'ar': 'السلة',
    'tt': 'Кәрзин',
    'es': 'Carrito',
  });

  String get cartEmpty => _t({
    'ru': 'Корзина пуста',
    'en': 'Cart is empty',
    'ar': 'السلة فارغة',
    'tt': 'Кәрзин буш',
    'es': 'El carrito está vacío',
  });

  String get pickup => _t({
    'ru': 'Самовывоз',
    'en': 'Pickup',
    'ar': 'استلام',
    'tt': 'Үзең алып китү',
    'es': 'Recogida',
  });

  String removedItem(String name) => _t({
    'ru': 'Удалено: $name',
    'en': 'Removed: $name',
    'ar': 'تم الحذف: $name',
    'tt': 'Бетерелде: $name',
    'es': 'Eliminado: $name',
  });

  String get enterPromo => _t({
    'ru': 'Введите промокод',
    'en': 'Enter promo code',
    'ar': 'أدخل رمز الخصم',
    'tt': 'Промокодны кертегез',
    'es': 'Introduce el código promocional',
  });

  String get apply => _t({
    'ru': 'Применить',
    'en': 'Apply',
    'ar': 'تطبيق',
    'tt': 'Кулланырга',
    'es': 'Aplicar',
  });

  String get payOnlineCard => _t({
    'ru': 'Оплата онлайн (банковская карта)',
    'en': 'Online payment (bank card)',
    'ar': 'دفع إلكتروني (بطاقة بنكية)',
    'tt': 'Онлайн түләү (банк картасы)',
    'es': 'Pago online (tarjeta bancaria)',
  });

  String pickupAt(String address) => _t({
    'ru': 'Самовывоз — $address',
    'en': 'Pickup — $address',
    'ar': 'استلام — $address',
    'tt': 'Үзең алып китү — $address',
    'es': 'Recogida — $address',
  });

  String get orderSum => _t({
    'ru': 'Сумма заказа',
    'en': 'Order subtotal',
    'ar': 'مجموع الطلب',
    'tt': 'Заказ суммасы',
    'es': 'Subtotal del pedido',
  });

  String get discount => _t({
    'ru': 'Скидка',
    'en': 'Discount',
    'ar': 'الخصم',
    'tt': 'Ташлама',
    'es': 'Descuento',
  });

  String get serviceFee => _t({
    'ru': 'Сервис',
    'en': 'Service',
    'ar': 'رسوم الخدمة',
    'tt': 'Сервис',
    'es': 'Servicio',
  });

  String get total => _t({
    'ru': 'Итого',
    'en': 'Total',
    'ar': 'الإجمالي',
    'tt': 'Барлыгы',
    'es': 'Total',
  });

  String get checkoutPickup => _t({
    'ru': 'Оформить самовывоз',
    'en': 'Checkout pickup',
    'ar': 'إتمام الاستلام',
    'tt': 'Үзең алып китүне рәсмиләштерү',
    'es': 'Pedir para recoger',
  });

  String get checkoutOrder => _t({
    'ru': 'Оформить заказ',
    'en': 'Place order',
    'ar': 'تأكيد الطلب',
    'tt': 'Заказны рәсмиләштерү',
    'es': 'Realizar pedido',
  });

  String get cartCheckoutDescription => _t({
    'ru': 'Самовывоз: заказ из корзины',
    'en': 'Pickup: cart order',
    'ar': 'استلام: طلب من السلة',
    'tt': 'Үзең алып китү: кәрзиннән заказ',
    'es': 'Recogida: pedido del carrito',
  });

  // —— Profile ——
  String get profile => _t({
    'ru': 'Профиль',
    'en': 'Profile',
    'ar': 'الملف الشخصي',
    'tt': 'Профиль',
    'es': 'Perfil',
  });

  String get myData => _t({
    'ru': 'Мои данные',
    'en': 'My details',
    'ar': 'بياناتي',
    'tt': 'Минем мәгълүматлар',
    'es': 'Mis datos',
  });

  String nameLabel(String name) => _t({
    'ru': 'Имя: $name',
    'en': 'Name: $name',
    'ar': 'الاسم: $name',
    'tt': 'Исем: $name',
    'es': 'Nombre: $name',
  });

  String emailLabel(String email) => _t({
    'ru': 'Элек.почта: $email',
    'en': 'Email: $email',
    'ar': 'البريد: $email',
    'tt': 'Эл.почта: $email',
    'es': 'Email: $email',
  });

  String get edit => _t({
    'ru': 'Редактировать',
    'en': 'Edit',
    'ar': 'تعديل',
    'tt': 'Үзгәртү',
    'es': 'Editar',
  });

  String get myOrders => _t({
    'ru': 'Мои заказы',
    'en': 'My orders',
    'ar': 'طلباتي',
    'tt': 'Минем заказлар',
    'es': 'Mis pedidos',
  });

  String get viewOrders => _t({
    'ru': 'Посмотреть заказы',
    'en': 'View orders',
    'ar': 'عرض الطلبات',
    'tt': 'Заказларны карау',
    'es': 'Ver pedidos',
  });

  /// Kept for compatibility; same as restaurant address title.
  String get deliveryAddress => restaurantAddress;

  String get settings => _t({
    'ru': 'Настройки',
    'en': 'Settings',
    'ar': 'الإعدادات',
    'tt': 'Көйләүләр',
    'es': 'Ajustes',
  });

  String get notifications => _t({
    'ru': 'Уведомления',
    'en': 'Notifications',
    'ar': 'الإشعارات',
    'tt': 'Хәбәрнамәләр',
    'es': 'Notificaciones',
  });

  String get support => _t({
    'ru': 'Поддержка',
    'en': 'Support',
    'ar': 'الدعم',
    'tt': 'Ярдәм',
    'es': 'Soporte',
  });

  String get contactSupport => _t({
    'ru': 'Связаться с поддержкой',
    'en': 'Contact support',
    'ar': 'التواصل مع الدعم',
    'tt': 'Ярдәм белән элемтә',
    'es': 'Contactar con soporte',
  });

  String get nameSheetSub => _t({
    'ru': 'Так мы будем обращаться к вам в заказах и поддержке',
    'en': 'This is how we\'ll address you in orders and support',
    'ar': 'ده الاسم اللي هيظهر في طلباتك والدعم',
    'tt': 'Заказларда һәм ярдәмдә сезгә шулай мөрәҗәгать итәрбез',
    'es': 'Así te llamaremos en los pedidos y el soporte',
  });

  String get emailLockedHint => _t({
    'ru': 'Email нужен для входа и не меняется',
    'en': 'Your email is used to sign in and can\'t be changed',
    'ar': 'الإيميل بيستخدم لتسجيل الدخول ومينفعش يتغير',
    'tt': 'Email керү өчен кирәк һәм үзгәрми',
    'es': 'Tu email se usa para entrar y no se puede cambiar',
  });

  String get editData => _t({
    'ru': 'Редактировать данные',
    'en': 'Edit details',
    'ar': 'تعديل البيانات',
    'tt': 'Мәгълүматларны үзгәртү',
    'es': 'Editar datos',
  });

  String get enterName => _t({
    'ru': 'Введите имя',
    'en': 'Enter name',
    'ar': 'أدخل الاسم',
    'tt': 'Исемне кертегез',
    'es': 'Introduce tu nombre',
  });

  String get fillNameEmail => _t({
    'ru': 'Заполните имя и email',
    'en': 'Fill in name and email',
    'ar': 'أدخل الاسم والبريد',
    'tt': 'Исем һәм email тутырыгыз',
    'es': 'Rellena el nombre y el email',
  });

  String get camera => _t({
    'ru': 'Камера',
    'en': 'Camera',
    'ar': 'الكاميرا',
    'tt': 'Камера',
    'es': 'Cámara',
  });

  String get gallery => _t({
    'ru': 'Галерея',
    'en': 'Gallery',
    'ar': 'المعرض',
    'tt': 'Галерея',
    'es': 'Galería',
  });

  String get imagePickFailed => _t({
    'ru': 'Не удалось выбрать изображение',
    'en': 'Could not select image',
    'ar': 'تعذر اختيار الصورة',
    'tt': 'Рәсемне сайлап булмады',
    'es': 'No se pudo seleccionar la imagen',
  });

  String get yourBonuses => _t({
    'ru': 'Ваши бонусы',
    'en': 'Your bonuses',
    'ar': 'بونصاتك',
    'tt': 'Сезнең бонуслар',
    'es': 'Tus bonos',
  });

  String get viewPromos => _t({
    'ru': 'Посмотреть акции',
    'en': 'View promos',
    'ar': 'عرض العروض',
    'tt': 'Акцияләрне карау',
    'es': 'Ver promociones',
  });

  // —— Orders ——
  String get ordersNow => _t({
    'ru': 'Сейчас',
    'en': 'In progress',
    'ar': 'دلوقتي',
    'tt': 'Хәзер',
    'es': 'En curso',
  });

  String get ordersHistory => _t({
    'ru': 'История',
    'en': 'History',
    'ar': 'السابقة',
    'tt': 'Тарих',
    'es': 'Historial',
  });

  String get noOrdersSub => _t({
    'ru':
        'Выберите сладости в меню — заказ будет готов через несколько минут, а здесь появится его история.',
    'en':
        'Pick some sweets from the menu — your order will be ready in minutes, and it will show up here.',
    'ar': 'اختار حلوياتك من المنيو، الطلب بيجهز في دقايق، وهيظهر هنا.',
    'tt':
        'Менюдан татлылар сайлагыз — заказ берничә минутта әзер булыр, ә монда аның тарихы күренер.',
    'es':
        'Elige unos dulces del menú: tu pedido estará listo en minutos y aparecerá aquí.',
  });

  String get stepAccepted => _t({
    'ru': 'Принят',
    'en': 'Received',
    'ar': 'اتستلم',
    'tt': 'Кабул ителде',
    'es': 'Recibido',
  });

  String get stepPreparing => _t({
    'ru': 'Готовится',
    'en': 'Preparing',
    'ar': 'بيتجهز',
    'tt': 'Әзерләнә',
    'es': 'En preparación',
  });

  String get stepReady => _t({
    'ru': 'Готов',
    'en': 'Ready',
    'ar': 'جاهز',
    'tt': 'Әзер',
    'es': 'Listo',
  });

  String get noOrdersYet => _t({
    'ru': 'У вас пока нет заказов',
    'en': 'You have no orders yet',
    'ar': 'لا توجد طلبات بعد',
    'tt': 'Әлегә заказларыгыз юк',
    'es': 'Todavía no tienes pedidos',
  });

  String orderNumber(Object id) => _t({
    'ru': 'Заказ №$id',
    'en': 'Order #$id',
    'ar': 'طلب رقم $id',
    'tt': 'Заказ №$id',
    'es': 'Pedido #$id',
  });

  String get brandPickup => _t({
    'ru': 'Адам и Ева — Самовывоз',
    'en': 'Adam & Eve — Pickup',
    'ar': 'آدم وحواء — استلام',
    'tt': 'Адам һәм Һава — Үзең алып китү',
    'es': 'Adam & Eve — Recogida',
  });

  String get orderComposition => _t({
    'ru': 'Состав заказа',
    'en': 'Order items',
    'ar': 'محتويات الطلب',
    'tt': 'Заказ составы',
    'es': 'Productos del pedido',
  });

  String get noItemsInOrder => _t({
    'ru': 'Нет товаров в заказе',
    'en': 'No items in order',
    'ar': 'لا توجد منتجات في الطلب',
    'tt': 'Заказда товарлар юк',
    'es': 'No hay productos en el pedido',
  });

  String get confirmPickup => _t({
    'ru': 'Подтвердить получение',
    'en': 'Confirm pickup',
    'ar': 'تأكيد الاستلام',
    'tt': 'Алуны раслау',
    'es': 'Confirmar recogida',
  });

  String get enjoyMeal => _t({
    'ru': 'Спасибо! Приятного аппетита.',
    'en': 'Thanks! Enjoy your meal.',
    'ar': 'شكراً! بالهناء والشفاء.',
    'tt': 'Рәхмәт! Тәмле булсын.',
    'es': '¡Gracias! Buen provecho.',
  });

  String get orderReadyTitle => _t({
    'ru': 'Заказ готов',
    'en': 'Order ready',
    'ar': 'الطلب جاهز',
    'tt': 'Заказ әзер',
    'es': 'Pedido listo',
  });

  String orderReadyBody(Object id) => _t({
    'ru': 'Заказ №$id готов к самовывозу',
    'en': 'Order #$id is ready for pickup',
    'ar': 'الطلب رقم $id جاهز للاستلام',
    'tt': 'Заказ №$id алуга әзер',
    'es': 'El pedido #$id está listo para recoger',
  });

  String get pickupLocation => _t({
    'ru': 'Адрес самовывоза',
    'en': 'Pickup location',
    'ar': 'مكان الاستلام',
    'tt': 'Алып китү адресы',
    'es': 'Lugar de recogida',
  });

  String promoCodeLabel(String code) => _t({
    'ru': 'Промокод: $code',
    'en': 'Promo: $code',
    'ar': 'رمز الخصم: $code',
    'tt': 'Промокод: $code',
    'es': 'Promo: $code',
  });

  String sumLabel(String value) => _t({
    'ru': 'Сумма: $value',
    'en': 'Subtotal: $value',
    'ar': 'المجموع: $value',
    'tt': 'Сумма: $value',
    'es': 'Subtotal: $value',
  });

  String discountLabel(String value) => _t({
    'ru': 'Скидка: -$value',
    'en': 'Discount: -$value',
    'ar': 'الخصم: -$value',
    'tt': 'Ташлама: -$value',
    'es': 'Descuento: -$value',
  });

  String serviceLabel(String value) => _t({
    'ru': 'Сервис: $value',
    'en': 'Service: $value',
    'ar': 'الخدمة: $value',
    'tt': 'Сервис: $value',
    'es': 'Servicio: $value',
  });

  String statusText(String status) {
    switch (status) {
      case 'pending':
        return _t({
          'ru': 'Ожидает',
          'en': 'Pending',
          'ar': 'قيد الانتظار',
          'tt': 'Көтә',
          'es': 'Pendiente',
        });
      case 'preparing':
        return _t({
          'ru': 'Готовится',
          'en': 'Preparing',
          'ar': 'قيد التحضير',
          'tt': 'Әзерләнә',
          'es': 'En preparación',
        });
      case 'ready':
        return _t({
          'ru': 'Готов к выдаче',
          'en': 'Ready for pickup',
          'ar': 'جاهز للاستلام',
          'tt': 'Тапшыруга әзер',
          'es': 'Listo para recoger',
        });
      case 'completed':
        return _t({
          'ru': 'Завершён',
          'en': 'Completed',
          'ar': 'مكتمل',
          'tt': 'Тәмамланган',
          'es': 'Completado',
        });
      case 'cancelled':
        return _t({
          'ru': 'Отменён',
          'en': 'Cancelled',
          'ar': 'ملغى',
          'tt': 'Бетерелгән',
          'es': 'Cancelado',
        });
      default:
        return status;
    }
  }

  // —— Payments ——
  String get onlinePayment => _t({
    'ru': 'Онлайн-оплата',
    'en': 'Online payment',
    'ar': 'الدفع الإلكتروني',
    'tt': 'Онлайн түләү',
    'es': 'Pago online',
  });

  String get payment => _t({
    'ru': 'Оплата',
    'en': 'Payment',
    'ar': 'الدفع',
    'tt': 'Түләү',
    'es': 'Pago',
  });

  String get amountDue => _t({
    'ru': 'К оплате',
    'en': 'Amount due',
    'ar': 'المبلغ المستحق',
    'tt': 'Түләүгә',
    'es': 'Importe a pagar',
  });

  String get onlineCardHint => _t({
    'ru': 'Онлайн-оплата банковской картой',
    'en': 'Online bank card payment',
    'ar': 'الدفع ببطاقة بنكية عبر الإنترنت',
    'tt': 'Банк картасы белән онлайн түләү',
    'es': 'Pago online con tarjeta bancaria',
  });

  String get paySecureNote => _t({
    'ru':
        'Безопасная оплата через ЮKassa. Данные карты мы не видим и не храним.',
    'en':
        'Secure payment via YooKassa. We never see or store your card details.',
    'ar': 'دفع آمن عبر YooKassa. لا نرى بيانات بطاقتك ولا نحفظها.',
    'tt':
        'ЮKassa аша куркынычсыз түләү. Карта мәгълүматларын без күрмибез һәм сакламыйбыз.',
    'es':
        'Pago seguro con YooKassa. Nunca vemos ni guardamos los datos de tu tarjeta.',
  });

  String get payStepCreating => _t({
    'ru': 'Оформляем заказ…',
    'en': 'Creating your order…',
    'ar': 'جارٍ إنشاء طلبك…',
    'tt': 'Заказ рәсмиләштерелә…',
    'es': 'Creando tu pedido…',
  });

  String get payStepOpening => _t({
    'ru': 'Открываем страницу оплаты…',
    'en': 'Opening the payment page…',
    'ar': 'جارٍ فتح صفحة الدفع…',
    'tt': 'Түләү бите ачыла…',
    'es': 'Abriendo la página de pago…',
  });

  String get payStepVerifying => _t({
    'ru': 'Проверяем оплату…',
    'en': 'Checking your payment…',
    'ar': 'جارٍ التحقق من الدفع…',
    'tt': 'Түләү тикшерелә…',
    'es': 'Comprobando el pago…',
  });

  String get payKeepOpen => _t({
    'ru': 'Пожалуйста, не закрывайте приложение',
    'en': 'Please keep the app open',
    'ar': 'من فضلك لا تغلق التطبيق',
    'tt': 'Зинһар, кушымтаны япмагыз',
    'es': 'Por favor, no cierres la app',
  });

  String get payMethodTitle => _t({
    'ru': 'Способ оплаты',
    'en': 'Payment method',
    'ar': 'طريقة الدفع',
    'tt': 'Түләү ысулы',
    'es': 'Método de pago',
  });

  String get payOrder => _t({
    'ru': 'Оплатить заказ',
    'en': 'Pay order',
    'ar': 'ادفع الطلب',
    'tt': 'Заказны түләү',
    'es': 'Pagar pedido',
  });

  String get paymentSuccess => _t({
    'ru': 'Оплата прошла успешно',
    'en': 'Payment successful',
    'ar': 'تم الدفع بنجاح',
    'tt': 'Түләү уңышлы үтте',
    'es': 'Pago realizado',
  });

  String paymentSuccessDetails(Object orderId, String amount) => _t({
    'ru': 'Заказ №$orderId оформлен.\nСумма: $amount',
    'en': 'Order #$orderId placed.\nAmount: $amount',
    'ar': 'تم إنشاء الطلب رقم $orderId.\nالمبلغ: $amount',
    'tt': 'Заказ №$orderId рәсмиләштерелде.\nСумма: $amount',
    'es': 'Pedido #$orderId realizado.\nImporte: $amount',
  });

  String get done => _t({
    'ru': 'Готово',
    'en': 'Done',
    'ar': 'تم',
    'tt': 'Әзер',
    'es': 'Listo',
  });

  String get paymentError => _t({
    'ru': 'Ошибка оплаты',
    'en': 'Payment error',
    'ar': 'خطأ في الدفع',
    'tt': 'Түләү хатасы',
    'es': 'Error de pago',
  });

  String get paymentDeclined => _t({
    'ru': 'Оплата отклонена',
    'en': 'Payment declined',
    'ar': 'تم رفض الدفع',
    'tt': 'Түләү кире кагылды',
    'es': 'Pago rechazado',
  });

  String get tryAgain => _t({
    'ru': 'Попробуйте ещё раз',
    'en': 'Please try again',
    'ar': 'حاول مرة أخرى',
    'tt': 'Тагын бер кат сынап карагыз',
    'es': 'Inténtalo de nuevo',
  });

  String get goBack => _t({
    'ru': 'Вернуться',
    'en': 'Go back',
    'ar': 'رجوع',
    'tt': 'Кире кайту',
    'es': 'Volver',
  });

  String get paymentRejected => _t({
    'ru': 'Платёж был отклонён.',
    'en': 'Payment was declined.',
    'ar': 'تم رفض عملية الدفع.',
    'tt': 'Түләү кире кагылды.',
    'es': 'El pago fue rechazado.',
  });

  String get authTagline => _t({
    'ru': 'Восточные сладости · заказ без очереди',
    'en': 'Oriental sweets · order ahead, skip the line',
    'ar': 'حلويات شرقية · اطلب واستلم من غير طابور',
    'tt': 'Көнчыгыш татлылары · чиратсыз заказ',
    'es': 'Dulces orientales · pide antes y evita la cola',
  });

  String get onbSkip => _t({
    'ru': 'Пропустить',
    'en': 'Skip',
    'ar': 'تخطي',
    'tt': 'Калдыру',
    'es': 'Saltar',
  });

  String get onbNext => _t({
    'ru': 'Далее',
    'en': 'Next',
    'ar': 'التالي',
    'tt': 'Алга',
    'es': 'Siguiente',
  });

  String get onbStart => _t({
    'ru': 'Начать',
    'en': 'Get started',
    'ar': 'يلا نبدأ',
    'tt': 'Башлау',
    'es': 'Empezar',
  });

  String get onb1Title => _t({
    'ru': 'Свежие сладости каждый день',
    'en': 'Fresh sweets every day',
    'ar': 'حلويات طازة كل يوم',
    'tt': 'Һәр көн яңа татлылар',
    'es': 'Dulces frescos cada día',
  });

  String get onb1Sub => _t({
    'ru': 'Восточные сладости ручной работы — пахлава, лукум и многое другое.',
    'en': 'Handmade oriental sweets — baklava, Turkish delight and more.',
    'ar': 'حلويات شرقية معمولة بإيدينا — بقلاوة وملبن وحاجات تانية كتير.',
    'tt': 'Кул белән ясалган көнчыгыш татлылары — пахлава, лукум һәм башкалар.',
    'es': 'Dulces orientales hechos a mano: baklava, delicias turcas y más.',
  });

  String get onb2Title => _t({
    'ru': 'Закажите за секунды',
    'en': 'Order in seconds',
    'ar': 'اطلب في ثواني',
    'tt': 'Секундлар эчендә заказ',
    'es': 'Pide en segundos',
  });

  String get onb2Sub => _t({
    'ru':
        'Выберите сладости, оплатите онлайн и заберите в филиале — без очереди.',
    'en': 'Pick your sweets, pay online and collect at the branch — no queue.',
    'ar': 'اختار حلوياتك، ادفع أونلاين واستلم من الفرع من غير طابور.',
    'tt':
        'Татлыларны сайлагыз, онлайн түләгез һәм филиалдан алыгыз — чиратсыз.',
    'es':
        'Elige tus dulces, paga online y recógelos en la sucursal, sin colas.',
  });

  String get onb3Title => _t({
    'ru': 'Копите баллы и экономьте',
    'en': 'Collect points, save more',
    'ar': 'اجمع نقاط ووفّر',
    'tt': 'Баллар җыегыз һәм экономиягез',
    'es': 'Acumula puntos y ahorra más',
  });

  String get onb3Sub => _t({
    'ru': 'Баллы за каждый заказ и промокоды на скидки.',
    'en': 'Points on every order, plus promo codes for discounts.',
    'ar': 'نقاط على كل طلب، وأكواد خصم توفّر عليك.',
    'tt': 'Һәр заказ өчен баллар һәм ташлама промокодлары.',
    'es': 'Puntos en cada pedido y códigos promocionales con descuentos.',
  });

  String get haveAccountQ => _t({
    'ru': 'Уже есть аккаунт?',
    'en': 'Already have an account?',
    'ar': 'عندك حساب؟',
    'tt': 'Аккаунтыгыз бармы?',
    'es': '¿Ya tienes una cuenta?',
  });

  String get signInLink => _t({
    'ru': 'Войти',
    'en': 'Sign in',
    'ar': 'سجّل دخول',
    'tt': 'Керү',
    'es': 'Iniciar sesión',
  });

  String get newHereQ => _t({
    'ru': 'Впервые у нас?',
    'en': 'New here?',
    'ar': 'أول مرة؟',
    'tt': 'Беренче тапкырмы?',
    'es': '¿Eres nuevo?',
  });

  String get createAccountLink => _t({
    'ru': 'Создать аккаунт',
    'en': 'Create an account',
    'ar': 'اعمل حساب',
    'tt': 'Аккаунт булдыру',
    'es': 'Crear una cuenta',
  });

  String get changeEmail => _t({
    'ru': 'Изменить',
    'en': 'Change',
    'ar': 'تغيير',
    'tt': 'Үзгәртү',
    'es': 'Cambiar',
  });

  String get checkSpamHint => _t({
    'ru': 'Письмо может прийти через минуту. Проверьте папку «Спам».',
    'en': 'The email can take a minute. Check your Spam folder too.',
    'ar': 'الإيميل ممكن ياخد دقيقة. بص كمان في الـ Spam.',
    'tt': 'Хат бер минуттан килергә мөмкин. «Спам» папкасын да карагыз.',
    'es': 'El email puede tardar un minuto. Revisa también la carpeta de spam.',
  });

  String get pasteCode => _t({
    'ru': 'Вставить код',
    'en': 'Paste code',
    'ar': 'الصق الكود',
    'tt': 'Кодны кую',
    'es': 'Pegar código',
  });

  String get noCodeInClipboard => _t({
    'ru': 'Скопируйте 6 цифр из письма и нажмите ещё раз.',
    'en': 'Copy the 6 digits from the email and tap again.',
    'ar': 'انسخ الـ 6 أرقام من الإيميل ودوس تاني.',
    'tt': 'Хаттагы 6 санны күчереп, тагын басыгыз.',
    'es': 'Copia los 6 dígitos del email y vuelve a tocar.',
  });

  String get offlineShort => _t({
    'ru': 'Нет подключения к интернету',
    'en': 'No internet connection',
    'ar': 'مفيش اتصال بالإنترنت',
    'tt': 'Интернетка тоташу юк',
    'es': 'Sin conexión a internet',
  });

  String get backOnline => _t({
    'ru': 'Снова онлайн',
    'en': 'Back online',
    'ar': 'رجع الاتصال',
    'tt': 'Яңадан онлайн',
    'es': 'Conexión restablecida',
  });

  String get myMessages => _t({
    'ru': 'Мои обращения',
    'en': 'My messages',
    'ar': 'رسايلي',
    'tt': 'Минем мөрәҗәгатьләрем',
    'es': 'Mis mensajes',
  });

  String get myMessagesHint => _t({
    'ru': 'Ответы поддержки и история переписки',
    'en': 'Answers from support and your conversations',
    'ar': 'ردود الدعم وكل رسايلك',
    'tt': 'Ярдәм җаваплары һәм хат алышу',
    'es': 'Respuestas del soporte y tus conversaciones',
  });

  String get noMessagesYet => _t({
    'ru': 'Вы ещё не писали в поддержку. Ответы появятся здесь.',
    'en': "You haven't written to support yet. Answers will appear here.",
    'ar': 'لسه ما بعتّش رسايل للدعم. الردود هتظهر هنا.',
    'tt': 'Сез әле ярдәмгә язмадыгыз. Җаваплар монда күренер.',
    'es': 'Aún no has escrito al soporte. Las respuestas aparecerán aquí.',
  });

  String get replied => _t({
    'ru': 'Есть ответ',
    'en': 'Answered',
    'ar': 'تم الرد',
    'tt': 'Җавап бар',
    'es': 'Respondido',
  });

  String get awaitingReply => _t({
    'ru': 'Ждёт ответа',
    'en': 'Waiting for reply',
    'ar': 'مستني رد',
    'tt': 'Җавап көтә',
    'es': 'Esperando respuesta',
  });

  String get ticketClosed => _t({
    'ru': 'Закрыто',
    'en': 'Closed',
    'ar': 'مقفولة',
    'tt': 'Ябык',
    'es': 'Cerrado',
  });

  String get chatToday => _t({
    'ru': 'Сегодня',
    'en': 'Today',
    'ar': 'النهارده',
    'tt': 'Бүген',
    'es': 'Hoy',
  });

  String get chatYesterday => _t({
    'ru': 'Вчера',
    'en': 'Yesterday',
    'ar': 'امبارح',
    'tt': 'Кичә',
    'es': 'Ayer',
  });

  String get chatClosedHint => _t({
    'ru': 'Обращение закрыто. Напишите — и мы откроем его снова.',
    'en': 'This chat is closed. Write to reopen it.',
    'ar': 'المحادثة مقفولة. ابعت رسالة وهتتفتح تاني.',
    'tt': 'Мөрәҗәгать ябык. Языгыз — без аны яңадан ачарбыз.',
    'es': 'Este chat está cerrado. Escribe para reabrirlo.',
  });

  String get chatTopic => _t({
    'ru': 'Тема',
    'en': 'Topic',
    'ar': 'الموضوع',
    'tt': 'Тема',
    'es': 'Tema',
  });

  String get supportHeroTitle => _t({
    'ru': 'Чем можем помочь?',
    'en': 'How can we help?',
    'ar': 'نقدر نساعدك إزاي؟',
    'tt': 'Ничек ярдәм итә алабыз?',
    'es': '¿Cómo podemos ayudarte?',
  });

  String get supportHeroSub => _t({
    'ru': 'Мы на связи и ответим как можно скорее.',
    'en': 'We are here and will reply as soon as we can.',
    'ar': 'إحنا موجودين وهنرد عليك في أسرع وقت.',
    'tt': 'Без элемтәдә һәм тиз арада җавап бирербез.',
    'es': 'Estamos aquí y responderemos lo antes posible.',
  });

  String get supportTeam => _t({
    'ru': 'Поддержка',
    'en': 'Support',
    'ar': 'الدعم',
    'tt': 'Ярдәм',
    'es': 'Soporte',
  });

  String get typeReply => _t({
    'ru': 'Написать ответ…',
    'en': 'Write a reply…',
    'ar': 'اكتب ردك…',
    'tt': 'Җавап язу…',
    'es': 'Escribe una respuesta…',
  });

  String get favorites => _t({
    'ru': 'Избранное',
    'en': 'Favorites',
    'ar': 'المفضلة',
    'tt': 'Сайланганнар',
    'es': 'Favoritos',
  });

  String get noFavorites => _t({
    'ru': 'Нажмите ♡ у любимых сладостей — они появятся здесь.',
    'en': 'Tap ♡ on the sweets you love and they will show up here.',
    'ar': 'دوس على ♡ جنب الحلويات ال بتحبها وهتلاقيها هنا.',
    'tt': 'Яраткан татлыларыгызга ♡ басыгыз — алар монда күренер.',
    'es': 'Toca ♡ en los dulces que te gusten y aparecerán aquí.',
  });

  String get addToFavorites => _t({
    'ru': 'Добавить в избранное',
    'en': 'Add to favorites',
    'ar': 'إضافة للمفضلة',
    'tt': 'Сайланганнарга өстәү',
    'es': 'Añadir a favoritos',
  });

  String get removeFromFavorites => _t({
    'ru': 'Убрать из избранного',
    'en': 'Remove from favorites',
    'ar': 'إزالة من المفضلة',
    'tt': 'Сайланганнардан алу',
    'es': 'Quitar de favoritos',
  });

  String get closedNow => _t({
    'ru': 'Сейчас закрыто',
    'en': 'Closed right now',
    'ar': 'مقفولين دلوقتي',
    'tt': 'Хәзер ябык',
    'es': 'Cerrado ahora',
  });

  String opensAtTime(String time) => _t({
    'ru': 'Откроемся в $time. Меню можно посмотреть уже сейчас.',
    'en': 'We open at $time. You can browse the menu meanwhile.',
    'ar': 'بنفتح الساعة $time. تقدر تتفرج على المنيو دلوقتي.',
    'tt': '$time ачылабыз. Менюны хәзер үк карый аласыз.',
    'es': 'Abrimos a las $time. Mientras tanto, puedes ver el menú.',
  });

  String get opensLater => _t({
    'ru': 'Скоро откроемся. Меню можно посмотреть уже сейчас.',
    'en': "We'll open soon. You can browse the menu meanwhile.",
    'ar': 'هنفتح قريب. تقدر تتفرج على المنيو دلوقتي.',
    'tt': 'Тиздән ачылабыз. Менюны хәзер үк карый аласыз.',
    'es': 'Abriremos pronto. Mientras tanto, puedes ver el menú.',
  });

  String closedCheckout(String? time) => time == null
      ? closedNow
      : _t({
          'ru': 'Закрыто · откроемся в $time',
          'en': 'Closed · opens at $time',
          'ar': 'مقفول · بنفتح $time',
          'tt': 'Ябык · $time ачылабыз',
          'es': 'Cerrado · abre a las $time',
        });

  String branchClosedError(String? time) => time == null
      ? _t({
          'ru': 'Этот филиал сейчас закрыт.',
          'en': 'This branch is closed right now.',
          'ar': 'الفرع ده مقفول دلوقتي.',
          'tt': 'Бу филиал хәзер ябык.',
          'es': 'Esta sucursal está cerrada ahora.',
        })
      : _t({
          'ru': 'Этот филиал сейчас закрыт. Откроемся в $time.',
          'en': 'This branch is closed right now. We open at $time.',
          'ar': 'الفرع ده مقفول دلوقتي. بنفتح الساعة $time.',
          'tt': 'Бу филиал хәзер ябык. $time ачылабыз.',
          'es': 'Esta sucursal está cerrada ahora. Abrimos a las $time.',
        });

  String get closedShort => _t({
    'ru': 'закрыто',
    'en': 'closed',
    'ar': 'مقفول',
    'tt': 'ябык',
    'es': 'cerrado',
  });

  String get retryPayment => _t({
    'ru': 'Попробовать снова',
    'en': 'Try again',
    'ar': 'جرّب تاني',
    'tt': 'Яңадан сынап карау',
    'es': 'Intentar de nuevo',
  });

  String get paymentMoneySafe => _t({
    'ru':
        'Если деньги списались, а заказ не появился — напишите нам, '
        'мы всё проверим и вернём средства.',
    'en':
        'If you were charged but no order appeared, message us — '
        "we'll check and refund you.",
    'ar': 'لو الفلوس اتخصمت والطلب ما ظهرش، ابعتلنا وهنراجع ونرجعلك فلوسك.',
    'tt':
        'Акча төшсә, ә заказ күренмәсә — языгыз, '
        'без тикшереп акчаны кайтарырбыз.',
    'es':
        'Si se te cobró pero no apareció el pedido, escríbenos: lo revisaremos y te devolveremos el dinero.',
  });

  String get paymentHistory => _t({
    'ru': 'История оплат',
    'en': 'Payment history',
    'ar': 'سجل المدفوعات',
    'tt': 'Түләү тарихы',
    'es': 'Historial de pagos',
  });

  // —— Promos ——
  String get promosTitle => _t({
    'ru': 'Акции и промокоды',
    'en': 'Promos & codes',
    'ar': 'العروض والأكواد',
    'tt': 'Акцияләр һәм промокодлар',
    'es': 'Promociones y códigos',
  });

  String get noPromos => _t({
    'ru': 'Акций пока нет',
    'en': 'No promos yet',
    'ar': 'لا توجد عروض بعد',
    'tt': 'Әлегә акцияләр юк',
    'es': 'Aún no hay promociones',
  });

  String get noPromosSub => _t({
    'ru': 'Загляните позже — мы скоро что-нибудь придумаем.',
    'en': "Check back soon — we'll have something for you.",
    'ar': 'ارجع بعدين، هيبقى فيه عروض قريب.',
    'tt': 'Соңрак кереп карагыз — тиздән нәрсә дә булса уйлап табарбыз.',
    'es': 'Vuelve pronto: tendremos algo para ti.',
  });

  String get promoOffLabel => _t({
    'ru': 'скидка',
    'en': 'off',
    'ar': 'خصم',
    'tt': 'ташлама',
    'es': 'dto.',
  });

  String get promoEndsSoon => _t({
    'ru': 'Скоро закончится',
    'en': 'Ends soon',
    'ar': 'قرّب يخلص',
    'tt': 'Тиздән бетә',
    'es': 'Termina pronto',
  });

  String get promoTapToCopy => _t({
    'ru': 'Нажмите на код, чтобы скопировать',
    'en': 'Tap a code to copy it',
    'ar': 'دوس على الكود عشان تنسخه',
    'tt': 'Күчерү өчен кодка басыгыз',
    'es': 'Toca un código para copiarlo',
  });

  String promoMinOrder(String amount) => _t({
    'ru': 'Заказ от $amount',
    'en': 'Orders from $amount',
    'ar': 'لطلب من $amount',
    'tt': '$amount дан заказ',
    'es': 'Pedidos desde $amount',
  });

  String promoUntil(String date) => _t({
    'ru': 'До $date',
    'en': 'Until $date',
    'ar': 'لحد $date',
    'tt': '$date га кадәр',
    'es': 'Hasta el $date',
  });

  String get usePromo => _t({
    'ru': 'Применить',
    'en': 'Use',
    'ar': 'استخدم',
    'tt': 'Куллану',
    'es': 'Usar',
  });

  String promoAddItemsFirst(String code) => _t({
    'ru': 'Код $code скопирован. Добавьте блюда в корзину и примените его.',
    'en': 'Code $code copied. Add items to your cart, then apply it.',
    'ar': 'الكود $code اتنسخ. ضيف أكل للسلة الأول وبعدين استخدمه.',
    'tt': '$code коды күчерелде. Кәрзингә ризык өстәп, аны кулланыгыз.',
    'es': 'Código $code copiado. Añade productos al carrito y luego aplícalo.',
  });

  String get copy => _t({
    'ru': 'Копировать',
    'en': 'Copy',
    'ar': 'نسخ',
    'tt': 'Күчереп алу',
    'es': 'Copiar',
  });

  String codeCopied(String code) => _t({
    'ru': 'Код $code скопирован',
    'en': 'Code $code copied',
    'ar': 'تم نسخ الرمز $code',
    'tt': '$code коды күчереп алынды',
    'es': 'Código $code copiado',
  });

  String validUntil(String date) => _t({
    'ru': ' · до $date',
    'en': ' · until $date',
    'ar': ' · حتى $date',
    'tt': ' · $date га кадәр',
    'es': ' · hasta el $date',
  });

  // —— Support ——
  String get contactUs => _t({
    'ru': 'Связаться с нами',
    'en': 'Contact us',
    'ar': 'تواصل معنا',
    'tt': 'Безнең белән элемтә',
    'es': 'Contáctanos',
  });

  String get callUs => _t({
    'ru': 'Позвонить',
    'en': 'Call',
    'ar': 'اتصال',
    'tt': 'Шалтырату',
    'es': 'Llamar',
  });

  String get whatsappHello => _t({
    'ru': 'Здравствуйте!',
    'en': 'Hello!',
    'ar': 'مرحباً!',
    'tt': 'Исәнмесез!',
    'es': '¡Hola!',
  });

  String get faq => _t({
    'ru': 'Частые вопросы',
    'en': 'FAQ',
    'ar': 'الأسئلة الشائعة',
    'tt': 'Еш бирелә торган сораулар',
    'es': 'Preguntas frecuentes',
  });

  String get writeToSupport => _t({
    'ru': 'Написать в поддержку',
    'en': 'Write to support',
    'ar': 'راسل الدعم',
    'tt': 'Ярдәмгә язу',
    'es': 'Escribir al soporte',
  });

  String get topic => _t({
    'ru': 'Тема',
    'en': 'Topic',
    'ar': 'الموضوع',
    'tt': 'Тема',
    'es': 'Tema',
  });

  String get orderNumberOptional => _t({
    'ru': 'Номер заказа (необязательно)',
    'en': 'Order number (optional)',
    'ar': 'رقم الطلب (اختياري)',
    'tt': 'Заказ номеры (мәҗбүри түгел)',
    'es': 'Número de pedido (opcional)',
  });

  String get orderNumberHint => _t({
    'ru': 'Например: 1027',
    'en': 'e.g. 1027',
    'ar': 'مثال: 1027',
    'tt': 'Мәсәлән: 1027',
    'es': 'p. ej., 1027',
  });

  String get message => _t({
    'ru': 'Сообщение',
    'en': 'Message',
    'ar': 'الرسالة',
    'tt': 'Хәбәр',
    'es': 'Mensaje',
  });

  String get describeProblem => _t({
    'ru': 'Опишите проблему...',
    'en': 'Describe the issue...',
    'ar': 'صف المشكلة...',
    'tt': 'Проблеманы тасвирлагыз...',
    'es': 'Describe el problema...',
  });

  String get send => _t({
    'ru': 'Отправить',
    'en': 'Send',
    'ar': 'إرسال',
    'tt': 'Җибәрү',
    'es': 'Enviar',
  });

  String get topicOrderIssue => _t({
    'ru': 'Проблема с заказом',
    'en': 'Order issue',
    'ar': 'مشكلة في الطلب',
    'tt': 'Заказ белән проблема',
    'es': 'Problema con el pedido',
  });

  String get topicRefund => _t({
    'ru': 'Возврат/компенсация',
    'en': 'Refund / compensation',
    'ar': 'استرجاع / تعويض',
    'tt': 'Кире кайтару/компенсация',
    'es': 'Reembolso / compensación',
  });

  String get topicPayment => _t({
    'ru': 'Проблема с оплатой',
    'en': 'Payment issue',
    'ar': 'مشكلة في الدفع',
    'tt': 'Түләү белән проблема',
    'es': 'Problema con el pago',
  });

  String get topicOther => _t({
    'ru': 'Другое',
    'en': 'Other',
    'ar': 'أخرى',
    'tt': 'Башка',
    'es': 'Otro',
  });

  List<String> get supportTopics => [
    topicOrderIssue,
    topicRefund,
    topicPayment,
    topicOther,
  ];

  String ticketSent(String id) => _t({
    'ru': 'Заявка отправлена • №$id',
    'en': 'Request sent • #$id',
    'ar': 'تم إرسال الطلب • رقم $id',
    'tt': 'Гариза җибәрелде • №$id',
    'es': 'Solicitud enviada • #$id',
  });

  String get ticketSendFailed => _t({
    'ru': 'Не удалось отправить заявку',
    'en': 'Failed to send request',
    'ar': 'تعذر إرسال الطلب',
    'tt': 'Гаризаны җибәреп булмады',
    'es': 'No se pudo enviar la solicitud',
  });

  String get faqChangeOrderQ => _t({
    'ru': 'Как изменить или отменить заказ?',
    'en': 'How do I change or cancel an order?',
    'ar': 'كيف أعدّل أو ألغي طلباً؟',
    'tt': 'Заказны ничек үзгәртергә яки бетерергә?',
    'es': '¿Cómo cambio o cancelo un pedido?',
  });

  String get faqChangeOrderA => _t({
    'ru':
        'Напишите в поддержку с номером заказа, пока статус «ожидает» или «готовится». После статуса «готов» изменить заказ уже нельзя.',
    'en':
        'Message support with your order number while status is Pending or Preparing. Once it is Ready, the order cannot be changed.',
    'ar':
        'راسل الدعم برقم الطلب طالما الحالة «قيد الانتظار» أو «قيد التحضير». بعد «جاهز» لا يمكن تعديل الطلب.',
    'tt':
        'Статус «көтә» яки «әзерләнә» вакытта заказ номеры белән ярдәмгә языгыз. «Әзер» булгач үзгәртеп булмый.',
    'es':
        'Escribe al soporte con tu número de pedido mientras el estado sea Pendiente o En preparación. Cuando esté Listo, el pedido ya no se puede cambiar.',
  });

  String get faqPaymentQ => _t({
    'ru': 'Какие способы оплаты доступны?',
    'en': 'What payment methods are available?',
    'ar': 'ما طرق الدفع المتاحة؟',
    'tt': 'Нининди түләү ысуллары бар?',
    'es': '¿Qué métodos de pago hay?',
  });

  String get faqPaymentA => _t({
    'ru':
        'Оплата онлайн банковской картой в приложении. После успешной оплаты заказ уходит на кухню.',
    'en':
        'Pay online with a bank card in the app. After successful payment, your order goes to the kitchen.',
    'ar':
        'الدفع أونلاين ببطاقة بنكية داخل التطبيق. بعد نجاح الدفع يذهب الطلب للمطبخ.',
    'tt':
        'Кушымтада банк картасы белән онлайн түләү. Түләү уңышлы булса, заказ кухняга китә.',
    'es':
        'Paga online con tarjeta bancaria en la app. Tras el pago, tu pedido pasa a la cocina.',
  });

  String get faqDeliveryQ => _t({
    'ru': 'Как работает самовывоз?',
    'en': 'How does pickup work?',
    'ar': 'كيف يعمل الاستلام؟',
    'tt': 'Үзең алып китү ничек эшли?',
    'es': '¿Cómo funciona la recogida?',
  });

  String get faqDeliveryA => _t({
    'ru':
        'Мы готовим заказ в выбранном филиале. Когда статус станет «готов», заберите его сами по адресу ресторана в приложении.',
    'en':
        'We prepare your order at the selected branch. When status becomes Ready, pick it up yourself at the restaurant address shown in the app.',
    'ar':
        'نحضّر طلبك في الفرع الذي اخترته. عندما تصبح الحالة «جاهز»، استلمه بنفسك من عنوان المطعم الظاهر في التطبيق.',
    'tt':
        'Без сез сайлаган филиалда әзерлибез. Статус «әзер» булгач, кушымтадагы ресторан адресыннан үзегез алып китегез.',
    'es':
        'Preparamos tu pedido en la sucursal elegida. Cuando el estado sea Listo, recógelo en la dirección del restaurante que aparece en la app.',
  });

  String get faqPromoQ => _t({
    'ru': 'У меня проблема с промокодом',
    'en': 'I have a promo code issue',
    'ar': 'لدي مشكلة مع رمز الخصم',
    'tt': 'Промокод белән проблема бар',
    'es': 'Tengo un problema con un código promocional',
  });

  String get faqPromoA => _t({
    'ru':
        'Проверьте срок действия и минимальную сумму. Если не сработало — напишите нам.',
    'en': 'Check expiry and minimum amount. If it fails — message us.',
    'ar': 'تحقق من الصلاحية والحد الأدنى. إن لم يعمل — راسلنا.',
    'tt':
        'Гамәлдә булу срогын һәм минималь сумманы тикшерегез. Эшләмәсә — безгә языгыз.',
    'es':
        'Comprueba la fecha de caducidad y el importe mínimo. Si no funciona, escríbenos.',
  });

  // —— Notifications ——
  String get loginNotificationBody => _t({
    'ru': 'Поздравляю, вы в системе 🎉',
    'en': "You're signed in 🎉",
    'ar': 'تم تسجيل دخولك 🎉',
    'tt': 'Котлыйбыз, сез системада 🎉',
    'es': 'Has iniciado sesión 🎉',
  });

  // —— VPN / splash ——
  String get vpnRequired => _t({
    'ru': 'Требуется VPN',
    'en': 'VPN required',
    'ar': 'مطلوب VPN',
    'tt': 'VPN кирәк',
    'es': 'Se necesita VPN',
  });

  String get vpnRequiredBody => _t({
    'ru': 'Для доступа к приложению необходимо включить VPN.',
    'en': 'You need to enable a VPN to access the app.',
    'ar': 'للوصول إلى التطبيق يجب تفعيل VPN.',
    'tt': 'Кушымтага керү өчен VPN кабызырга кирәк.',
    'es': 'Debes activar una VPN para acceder a la app.',
  });

  String get vpnCheckHint => _t({
    'ru': '📍 Убедитесь, что VPN работает, затем нажмите "Проверить снова".',
    'en': '📍 Make sure the VPN is working, then tap "Check again".',
    'ar': '📍 تأكد من عمل VPN ثم اضغط "تحقق مرة أخرى".',
    'tt': '📍 VPN эшләвен тикшерегез, аннары "Кабат тикшерү"не басыгыз.',
    'es': '📍 Asegúrate de que la VPN funciona y toca "Comprobar de nuevo".',
  });

  String get vpnCheckInternet => _t({
    'ru': 'Проверьте подключение к интернету',
    'en': 'Check your internet connection',
    'ar': 'تحقق من اتصال الإنترنت',
    'tt': 'Интернет тоташуын тикшерегез',
    'es': 'Comprueba tu conexión a internet',
  });

  String get vpnEnableRestart => _t({
    'ru': 'Включите VPN и перезапустите приложение',
    'en': 'Enable VPN and restart the app',
    'ar': 'فعّل VPN وأعد تشغيل التطبيق',
    'tt': 'VPN кабызыгыз һәм кушымтаны яңадан эшләтегез',
    'es': 'Activa la VPN y reinicia la app',
  });

  String get vpnTryLater => _t({
    'ru': 'Или попробуйте позже',
    'en': 'Or try again later',
    'ar': 'أو حاول لاحقاً',
    'tt': 'Яки соңрак сынап карагыз',
    'es': 'O inténtalo más tarde',
  });

  String get soldOutToday => _t({
    'ru': 'Сейчас нет',
    'en': 'Unavailable now',
    'ar': 'غير متاح الآن',
    'tt': 'Хәзер юк',
    'es': 'No disponible ahora',
  });

  String soldOutItems(String names) => _t({
    'ru': 'Сейчас нет в наличии: $names. Уберите из корзины, чтобы продолжить.',
    'en':
        'Not available right now: $names. Remove it from the cart to continue.',
    'ar': 'غير متاح حالياً: $names. احذفه من السلة للمتابعة.',
    'tt': 'Хәзер юк: $names. Дәвам итү өчен кәрзиннән алыгыз.',
    'es': 'No disponible ahora: $names. Quítalo del carrito para continuar.',
  });

  String pointsBannerTitle(int points) => _t({
    'ru': 'У вас $points баллов',
    'en': 'You have $points points',
    'ar': 'عندك $points نقطة',
    'tt': 'Сездә $points балл',
    'es': 'Tienes $points puntos',
  });

  String pointsBannerSub(String amount) => _t({
    'ru': 'Это $amount скидки на следующий заказ',
    'en': "That's $amount off your next order",
    'ar': 'يعني خصم $amount على طلبك الجاي',
    'tt': 'Бу киләсе заказга $amount ташлама',
    'es': 'Son $amount de descuento en tu próximo pedido',
  });

  String earnPointsHint(int points) => _t({
    'ru': 'За этот заказ вы получите +$points баллов',
    'en': "You'll earn +$points points with this order",
    'ar': 'هتكسب +$points نقطة من الطلب ده',
    'tt': 'Бу заказ өчен +$points балл аласыз',
    'es': 'Ganarás +$points puntos con este pedido',
  });

  String earnedPointsAfterPay(int points) => _t({
    'ru': '+$points баллов на ваш счёт',
    'en': '+$points points added to your balance',
    'ar': '+$points نقطة هتنزل في رصيدك',
    'tt': '+$points балл хисабыгызга',
    'es': '+$points puntos añadidos a tu saldo',
  });

  String readyInMinutes(int minutes) => _t({
    'ru': 'Будет готов примерно через $minutes мин',
    'en': 'Ready in about $minutes min',
    'ar': 'هيكون جاهز خلال حوالي $minutes دقيقة',
    'tt': 'Якынча $minutes минуттан әзер булачак',
    'es': 'Listo en unos $minutes min',
  });

  String get cartEmptyTitle => _t({
    'ru': 'Корзина пока пуста',
    'en': 'Your cart is empty',
    'ar': 'سلتك فاضية',
    'tt': 'Кәрзин әлегә буш',
    'es': 'Tu carrito está vacío',
  });

  String get cartEmptySub => _t({
    'ru': 'Загляните в меню — там пахлава, гнёзда и подарочные наборы',
    'en': 'Have a look at the menu — baklava, nests and gift boxes',
    'ar': 'بص على المنيو — بقلاوة وعش البلبل وعلب هدايا',
    'tt': 'Менюга карагыз — пахлава, оялар һәм бүләк җыелмалары',
    'es': 'Echa un vistazo al menú: baklava, nidos y cajas de regalo',
  });

  String get browseMenu => _t({
    'ru': 'Открыть меню',
    'en': 'Browse the menu',
    'ar': 'تصفّح المنيو',
    'tt': 'Менюны ачу',
    'es': 'Ver el menú',
  });

  String get youMayLike => _t({
    'ru': 'Добавить к заказу?',
    'en': 'You may also like',
    'ar': 'ممكن يعجبك كمان',
    'tt': 'Заказга өстәргәме?',
    'es': 'También te puede gustar',
  });

  String get popularPicks => _t({
    'ru': 'Популярное',
    'en': 'Popular picks',
    'ar': 'الأكثر طلباً',
    'tt': 'Популяр',
    'es': 'Los más populares',
  });

  String addToCartFor(String amount) => _t({
    'ru': 'В корзину · $amount',
    'en': 'Add to cart · $amount',
    'ar': 'أضف للسلة · $amount',
    'tt': 'Кәрзингә · $amount',
    'es': 'Añadir al carrito · $amount',
  });

  String inCartCount(int n) => _t({
    'ru': 'Уже в корзине: $n',
    'en': 'Already in cart: $n',
    'ar': 'في السلة: $n',
    'tt': 'Кәрзиндә: $n',
    'es': 'Ya en el carrito: $n',
  });

  String get unavailableLong => _t({
    'ru': 'Сейчас этой позиции нет. Загляните позже!',
    'en': "This item isn't available right now. Check back later!",
    'ar': 'الصنف ده مش متاح دلوقتي. جرّب تاني بعدين!',
    'tt': 'Бу позиция хәзер юк. Соңрак карагыз!',
    'es': 'Este producto no está disponible ahora. ¡Vuelve más tarde!',
  });

  String get orderAgain => _t({
    'ru': 'Повторить заказ',
    'en': 'Order again',
    'ar': 'اطلب تاني',
    'tt': 'Кабат заказ бирү',
    'es': 'Pedir de nuevo',
  });

  String get orderAgainDone => _t({
    'ru': 'Всё добавлено в корзину',
    'en': 'Everything was added to your cart',
    'ar': 'كل الأصناف اتضافت للسلة',
    'tt': 'Барысы да кәрзингә өстәлде',
    'es': 'Todo se añadió a tu carrito',
  });

  String orderAgainPartial(String names) => _t({
    'ru': 'Добавлено в корзину. Сейчас нет: $names',
    'en': 'Added to your cart. Not available now: $names',
    'ar': 'اتضافوا للسلة. مش متاح دلوقتي: $names',
    'tt': 'Кәрзингә өстәлде. Хәзер юк: $names',
    'es': 'Añadido a tu carrito. No disponible ahora: $names',
  });

  String get orderAgainNone => _t({
    'ru': 'Этих позиций сейчас нет в меню',
    'en': "None of these items are available right now",
    'ar': 'الأصناف دي مش متاحة دلوقتي',
    'tt': 'Бу позицияләр хәзер менюда юк',
    'es': 'Ninguno de estos productos está disponible ahora',
  });

  String pointsWorth(String amount) => _t({
    'ru': '= $amount скидки',
    'en': '= $amount off',
    'ar': '= خصم $amount',
    'tt': '= $amount ташлама',
    'es': '= $amount de descuento',
  });

  String get pointsHistory => _t({
    'ru': 'История баллов',
    'en': 'Points history',
    'ar': 'سجل النقاط',
    'tt': 'Баллар тарихы',
    'es': 'Historial de puntos',
  });

  String get pointsEarnedTotal => _t({
    'ru': 'Начислено',
    'en': 'Earned',
    'ar': 'اتضافلك',
    'tt': 'Өстәлде',
    'es': 'Ganados',
  });

  String get pointsSpentTotal => _t({
    'ru': 'Потрачено',
    'en': 'Spent',
    'ar': 'اتصرف',
    'tt': 'Тотылды',
    'es': 'Gastados',
  });

  String get pointsBalanceNow => _t({
    'ru': 'Доступно сейчас',
    'en': 'Available now',
    'ar': 'متاح دلوقتي',
    'tt': 'Хәзер бар',
    'es': 'Disponibles ahora',
  });

  String get pointsHistoryEmpty => _t({
    'ru': 'Пока нет операций. Баллы начисляются за каждый оплаченный заказ.',
    'en': 'Nothing here yet. You earn points with every paid order.',
    'ar': 'لسه مفيش حركات. بتكسب نقاط مع كل طلب مدفوع.',
    'tt': 'Әлегә юк. Һәр түләнгән заказ өчен балл бирелә.',
    'es': 'Aún no hay nada. Ganas puntos con cada pedido pagado.',
  });

  String howPointsWork(int percent) => _t({
    'ru': '1 балл = 1 ₽. Оплачивайте баллами до $percent% заказа.',
    'en': '1 point = 1 ₽. Pay up to $percent% of an order with points.',
    'ar': 'النقطة = 1 ₽. تقدر تدفع بالنقاط لحد $percent% من الطلب.',
    'tt': '1 балл = 1 ₽. Заказның $percent% кадәр баллар белән түләгез.',
    'es': '1 punto = 1 ₽. Paga hasta el $percent% de un pedido con puntos.',
  });

  String loyaltyTxTitle(String type, int? orderId) {
    final n = orderId == null ? '' : ' #$orderId';
    switch (type) {
      case 'welcome':
        return _t({
          'ru': 'Бонус за регистрацию',
          'en': 'Welcome bonus',
          'ar': 'هدية الترحيب',
          'tt': 'Теркәлү бонусы',
          'es': 'Bono de bienvenida',
        });
      case 'earned':
        return _t({
          'ru': 'За заказ$n',
          'en': 'Order$n',
          'ar': 'من طلب$n',
          'tt': 'Заказ өчен$n',
          'es': 'Pedido$n',
        });
      case 'redeemed':
        return _t({
          'ru': 'Оплата заказа$n',
          'en': 'Spent on order$n',
          'ar': 'اتصرفت في طلب$n',
          'tt': 'Заказ түләве$n',
          'es': 'Gastados en el pedido$n',
        });
      case 'earned_reversed':
        return _t({
          'ru': 'Отмена заказа$n',
          'en': 'Order$n cancelled',
          'ar': 'إلغاء طلب$n',
          'tt': 'Заказ кире кагылды$n',
          'es': 'Pedido$n cancelado',
        });
      case 'redeemed_refund':
        return _t({
          'ru': 'Возврат баллов за заказ$n',
          'en': 'Points returned, order$n',
          'ar': 'رجوع نقاط طلب$n',
          'tt': 'Баллар кайтарылды$n',
          'es': 'Puntos devueltos, pedido$n',
        });
      default:
        return _t({
          'ru': 'От ресторана',
          'en': 'From the restaurant',
          'ar': 'من المطعم',
          'tt': 'Рестораннан',
          'es': 'Del restaurante',
        });
    }
  }

  String get logoutTitle => _t({
    'ru': 'Выйти из аккаунта?',
    'en': 'Sign out?',
    'ar': 'تسجيل الخروج؟',
    'tt': 'Аккаунттан чыгаргамы?',
    'es': '¿Cerrar sesión?',
  });

  String get logoutBody => _t({
    'ru': 'Чтобы войти снова, мы отправим код на вашу почту.',
    'en': 'To sign back in, we\'ll send a code to your email.',
    'ar': 'عشان تدخل تاني هنبعتلك كود على الإيميل.',
    'tt': 'Кабат керү өчен почтагызга код җибәрәбез.',
    'es': 'Para volver a entrar, te enviaremos un código a tu email.',
  });

  String get logoutKeepNote => _t({
    'ru': 'Ваши заказы и баллы сохранятся',
    'en': 'Your orders and points stay saved',
    'ar': 'طلباتك ونقاطك هتفضل محفوظة',
    'tt': 'Заказларыгыз һәм баллар сакланып калачак',
    'es': 'Tus pedidos y puntos se quedan guardados',
  });

  String get logoutConfirm => _t({
    'ru': 'Выйти из аккаунта? Чтобы войти снова, понадобится код из письма.',
    'en': "Sign out? You'll need a code from your email to sign in again.",
    'ar': 'تسجيل الخروج؟ هتحتاج كود من الإيميل عشان تدخل تاني.',
    'tt': 'Аккаунттан чыгаргамы? Кабат керү өчен хаттагы код кирәк булачак.',
    'es':
        '¿Cerrar sesión? Necesitarás un código de tu email para volver a entrar.',
  });

  String get promosShort => _t({
    'ru': 'Акции',
    'en': 'Promos',
    'ar': 'العروض',
    'tt': 'Акцияләр',
    'es': 'Promociones',
  });

  String get branchLabel => _t({
    'ru': 'Филиал',
    'en': 'Branch',
    'ar': 'الفرع',
    'tt': 'Филиал',
    'es': 'Sucursal',
  });

  String get checkAgain => _t({
    'ru': 'Проверить снова',
    'en': 'Check again',
    'ar': 'تحقق مرة أخرى',
    'tt': 'Кабат тикшерү',
    'es': 'Comprobar de nuevo',
  });

  String get closeApp => _t({
    'ru': 'Закрыть приложение',
    'en': 'Close app',
    'ar': 'إغلاق التطبيق',
    'tt': 'Кушымтаны ябу',
    'es': 'Cerrar la app',
  });

  String get pleaseEnableVpnRestart => _t({
    'ru': 'Пожалуйста, включите VPN и перезапустите приложение',
    'en': 'Please enable VPN and restart the app',
    'ar': 'يرجى تفعيل VPN وإعادة تشغيل التطبيق',
    'tt': 'Зинһар, VPN кабызыгыз һәм кушымтаны яңадан эшләтегез',
    'es': 'Activa la VPN y reinicia la app',
  });

  String get foodDelivery => _t({
    'ru': 'Доставка еды',
    'en': 'Food delivery',
    'ar': 'توصيل الطعام',
    'tt': 'Ашамлык китерү',
    'es': 'Comida a domicilio',
  });

  String get checkingConnection => _t({
    'ru': 'Проверка подключения...',
    'en': 'Checking connection...',
    'ar': 'جاري فحص الاتصال...',
    'tt': 'Тоташуны тикшерү...',
    'es': 'Comprobando la conexión...',
  });

  // —— Payment success / misc UI ——
  String get maintenanceTitle => _t({
    'ru': 'Технический перерыв',
    'en': 'We\'ll be right back',
    'ar': 'التطبيق في صيانة',
    'tt': 'Техник тәнәфес',
    'es': 'Volvemos enseguida',
  });

  String get maintenanceDefault => _t({
    'ru': 'Сейчас мы обновляем приложение. Загляните чуть позже!',
    'en': 'We\'re updating the app right now. Please check back soon!',
    'ar': 'بنحدّث التطبيق دلوقتي. ارجع لنا بعد شوية!',
    'tt': 'Хәзер кушымтаны яңартабыз. Бераздан керегез!',
    'es': 'Estamos actualizando la app. ¡Vuelve pronto!',
  });

  String get trackOrder => _t({
    'ru': 'Отследить заказ',
    'en': 'Track order',
    'ar': 'تتبع الطلب',
    'tt': 'Заказны күзәтү',
    'es': 'Seguir pedido',
  });

  String get backToMenu => _t({
    'ru': 'Вернуться в меню',
    'en': 'Back to menu',
    'ar': 'العودة إلى القائمة',
    'tt': 'Менюга кайту',
    'es': 'Volver al menú',
  });

  String get orderAcceptedHint => _t({
    'ru': 'Мы уже начали готовить. Сообщим, когда заказ будет готов.',
    'en': "We've started preparing it. We'll let you know when it's ready.",
    'ar': 'بدأنا تحضير طلبك. سنخبرك عندما يصبح جاهزاً.',
    'tt': 'Без әзерли башладык. Заказ әзер булгач хәбәр итәрбез.',
    'es': 'Ya hemos empezado a prepararlo. Te avisaremos cuando esté listo.',
  });

  String get totalPaid => _t({
    'ru': 'Оплачено',
    'en': 'Paid',
    'ar': 'المدفوع',
    'tt': 'Түләнде',
    'es': 'Pagado',
  });

  String get bonusBalance => _t({
    'ru': 'Бонусы',
    'en': 'Bonuses',
    'ar': 'النقاط',
    'tt': 'Бонуслар',
    'es': 'Bonos',
  });

  String get guestUser => _t({
    'ru': 'Гость',
    'en': 'Guest',
    'ar': 'ضيف',
    'tt': 'Кунак',
    'es': 'Invitado',
  });

  // —— Network / generic errors ——
  String get noInternetError => _t({
    'ru': 'Нет подключения к интернету. Проверьте сеть и попробуйте снова.',
    'en': 'No internet connection. Check your network and try again.',
    'ar': 'لا يوجد اتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى.',
    'tt': 'Интернет юк. Челтәрне тикшереп, кабат сынагыз.',
    'es': 'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.',
  });

  String get timeoutError => _t({
    'ru': 'Сервер долго не отвечает. Попробуйте ещё раз.',
    'en': 'The server is taking too long. Please try again.',
    'ar': 'الخادم يستغرق وقتاً طويلاً. حاول مرة أخرى.',
    'tt': 'Сервер озак җавап бирми. Кабат сынагыз.',
    'es': 'El servidor tarda demasiado. Inténtalo de nuevo.',
  });

  String get serverError => _t({
    'ru': 'Ошибка сервера. Попробуйте позже.',
    'en': 'Server error. Please try again later.',
    'ar': 'خطأ في الخادم. حاول لاحقاً.',
    'tt': 'Сервер хатасы. Соңрак сынагыз.',
    'es': 'Error del servidor. Inténtalo más tarde.',
  });

  String get tooManyAttempts => _t({
    'ru': 'Слишком много попыток. Запросите новый код.',
    'en': 'Too many attempts. Please request a new code.',
    'ar': 'محاولات كثيرة جداً. اطلب رمزاً جديداً.',
    'tt': 'Артык күп омтылыш. Яңа код сорагыз.',
    'es': 'Demasiados intentos. Solicita un código nuevo.',
  });

  String get codeExpired => _t({
    'ru': 'Срок действия кода истёк. Запросите новый.',
    'en': 'The code has expired. Request a new one.',
    'ar': 'انتهت صلاحية الرمز. اطلب رمزاً جديداً.',
    'tt': 'Кодның вакыты чыкты. Яңасын сорагыз.',
    'es': 'El código ha caducado. Solicita uno nuevo.',
  });

  String get somethingWentWrong => _t({
    'ru': 'Что-то пошло не так. Попробуйте ещё раз.',
    'en': 'Something went wrong. Please try again.',
    'ar': 'حدث خطأ ما. حاول مرة أخرى.',
    'tt': 'Нидер дөрес булмады. Кабат сынагыз.',
    'es': 'Algo salió mal. Inténtalo de nuevo.',
  });

  String get deleteAccountFailed => _t({
    'ru': 'Не удалось удалить аккаунт. Попробуйте ещё раз.',
    'en': 'Could not delete the account. Please try again.',
    'ar': 'تعذر حذف الحساب. حاول مرة أخرى.',
    'tt': 'Аккаунтны бетереп булмады. Кабат сынагыз.',
    'es': 'No se pudo eliminar la cuenta. Inténtalo de nuevo.',
  });

  String get pickupConfirmFailed => _t({
    'ru': 'Не удалось подтвердить получение заказа',
    'en': 'Could not confirm the order pickup',
    'ar': 'تعذر تأكيد استلام الطلب',
    'tt': 'Заказны алуны раслап булмады',
    'es': 'No se pudo confirmar la recogida del pedido',
  });

  String get orderLoadFailed => _t({
    'ru': 'Не удалось загрузить заказ',
    'en': 'Could not load the order',
    'ar': 'تعذر تحميل الطلب',
    'tt': 'Заказны йөкләп булмады',
    'es': 'No se pudo cargar el pedido',
  });

  // —— Auth extras ——
  String get errorTitle => _t({
    'ru': 'Ошибка',
    'en': 'Error',
    'ar': 'خطأ',
    'tt': 'Хата',
    'es': 'Error',
  });

  String get ok =>
      _t({'ru': 'Ок', 'en': 'OK', 'ar': 'حسناً', 'tt': 'Ок', 'es': 'OK'});

  String get continueAsGuest => _t({
    'ru': 'Продолжить как гость',
    'en': 'Continue as guest',
    'ar': 'المتابعة كضيف',
    'tt': 'Кунак буларак дәвам итү',
    'es': 'Continuar como invitado',
  });

  String get sendCodeFailed => _t({
    'ru': 'Не удалось отправить код',
    'en': 'Failed to send code',
    'ar': 'تعذر إرسال الرمز',
    'tt': 'Кодны җибәреп булмады',
    'es': 'No se pudo enviar el código',
  });

  String get noRequestId => _t({
    'ru': 'Нет requestId. Получите код заново.',
    'en': 'Missing requestId. Request a new code.',
    'ar': 'لا يوجد requestId. اطلب رمزاً جديداً.',
    'tt': 'requestId юк. Кодны яңадан алыгыз.',
    'es': 'Falta requestId. Solicita un código nuevo.',
  });

  String get invalidCode => _t({
    'ru': 'Неверный код',
    'en': 'Invalid code',
    'ar': 'رمز غير صالح',
    'tt': 'Ялгыш код',
    'es': 'Código no válido',
  });

  // —— Cart / loyalty / promo ——
  String get productFallback => _t({
    'ru': 'Товар',
    'en': 'Product',
    'ar': 'منتج',
    'tt': 'Товар',
    'es': 'Producto',
  });

  String get cartLoadFailed => _t({
    'ru': 'Не удалось загрузить корзину',
    'en': 'Failed to load cart',
    'ar': 'تعذر تحميل السلة',
    'tt': 'Кәрзинне йөкләп булмады',
    'es': 'No se pudo cargar el carrito',
  });

  String get addItemFailed => _t({
    'ru': 'Не удалось добавить товар',
    'en': 'Failed to add item',
    'ar': 'تعذر إضافة المنتج',
    'tt': 'Товарны өстәп булмады',
    'es': 'No se pudo añadir el producto',
  });

  String get removeItemFailed => _t({
    'ru': 'Не удалось удалить товар',
    'en': 'Failed to remove item',
    'ar': 'تعذر حذف المنتج',
    'tt': 'Товарны бетереп булмады',
    'es': 'No se pudo eliminar el producto',
  });

  String get qtyIncreaseFailed => _t({
    'ru': 'Не удалось увеличить количество',
    'en': 'Failed to increase quantity',
    'ar': 'تعذر زيادة الكمية',
    'tt': 'Санны арттырып булмады',
    'es': 'No se pudo aumentar la cantidad',
  });

  String get qtyDecreaseFailed => _t({
    'ru': 'Не удалось уменьшить количество',
    'en': 'Failed to decrease quantity',
    'ar': 'تعذر تقليل الكمية',
    'tt': 'Санны киметеп булмады',
    'es': 'No se pudo reducir la cantidad',
  });

  String get invalidPromo => _t({
    'ru': 'Неверный промокод',
    'en': 'Invalid promo code',
    'ar': 'رمز خصم غير صالح',
    'tt': 'Ялгыш промокод',
    'es': 'Código promocional no válido',
  });

  String get applyBonusesFailed => _t({
    'ru': 'Не удалось применить бонусы',
    'en': 'Failed to apply bonuses',
    'ar': 'تعذر تطبيق المكافآت',
    'tt': 'Бонусларны кулланып булмады',
    'es': 'No se pudieron aplicar los bonos',
  });

  String get cancelBonusesFailed => _t({
    'ru': 'Не удалось отменить бонусы',
    'en': 'Failed to cancel bonuses',
    'ar': 'تعذر إلغاء المكافآت',
    'tt': 'Бонусларны бетереп булмады',
    'es': 'No se pudieron cancelar los bonos',
  });

  String get delete => _t({
    'ru': 'Удалить',
    'en': 'Delete',
    'ar': 'حذف',
    'tt': 'Бетерү',
    'es': 'Eliminar',
  });

  String get loginRequired => _t({
    'ru': 'Требуется вход',
    'en': 'Sign-in required',
    'ar': 'تسجيل الدخول مطلوب',
    'tt': 'Керү кирәк',
    'es': 'Inicio de sesión necesario',
  });

  String get loginRequiredCheckout => _t({
    'ru': 'Чтобы оформить заказ, пожалуйста войдите в аккаунт.',
    'en': 'Please sign in to place an order.',
    'ar': 'يرجى تسجيل الدخول لإتمام الطلب.',
    'tt': 'Заказ бирү өчен аккаунтка керегез.',
    'es': 'Inicia sesión para realizar un pedido.',
  });

  String get loginRequiredAddToCart => _t({
    'ru':
        'Вы можете смотреть меню. Чтобы добавить в корзину и заказать — войдите.',
    'en': 'You can browse the menu. Sign in to add items and place an order.',
    'ar': 'يمكنك تصفح القائمة. سجّل الدخول لإضافة منتجات وإتمام الطلب.',
    'tt': 'Сез менюны карый аласыз. Кәрзинә өстәү һәм заказ бирү өчен керегез.',
    'es':
        'Puedes ver el menú. Inicia sesión para añadir productos y hacer un pedido.',
  });

  String get guestBrowseHint => _t({
    'ru': 'Вы смотрите меню как гость. Войдите, чтобы заказать.',
    'en': 'Browsing as guest. Sign in to place an order.',
    'ar': 'تتصفح كضيف. سجّل الدخول لإتمام الطلب.',
    'tt': 'Сез кунак буларак карыйсыз. Заказ бирү өчен керегез.',
    'es': 'Navegando como invitado. Inicia sesión para hacer un pedido.',
  });

  String get guestCartHint => _t({
    'ru':
        'Корзина доступна после входа. Сначала выберите блюда в меню — после входа сможете добавить их.',
    'en':
        'Your cart needs an account. Browse the menu, then sign in to add items and checkout.',
    'ar':
        'السلة تحتاج حسابًا. تصفّح القائمة ثم سجّل الدخول لإضافة المنتجات والدفع.',
    'tt':
        'Кәрзин өчен аккаунт кирәк. Менюны карагыз, аннары кереп өстәгез һәм заказ бирегез.',
    'es':
        'El carrito necesita una cuenta. Mira el menú y luego inicia sesión para añadir productos y pagar.',
  });

  String get loginRequiredProfile => _t({
    'ru': 'Войдите в аккаунт, чтобы просматривать профиль и оформлять заказы.',
    'en': 'Sign in to view your profile and place orders.',
    'ar': 'سجّل الدخول لعرض الملف وإتمام الطلبات.',
    'tt': 'Профильне карау һәм заказ бирү өчен аккаунтка керегез.',
    'es': 'Inicia sesión para ver tu perfil y hacer pedidos.',
  });

  String get signIn => _t({
    'ru': 'Войти',
    'en': 'Sign in',
    'ar': 'تسجيل الدخول',
    'tt': 'Керү',
    'es': 'Iniciar sesión',
  });

  String get loyaltyAccount => _t({
    'ru': 'Бонусный счет',
    'en': 'Loyalty balance',
    'ar': 'حساب المكافآت',
    'tt': 'Бонус хисабы',
    'es': 'Saldo de fidelidad',
  });

  String get points => _t({
    'ru': 'баллов',
    'en': 'points',
    'ar': 'نقاط',
    'tt': 'балл',
    'es': 'puntos',
  });

  String get pointsShort => _t({
    'ru': 'баллов',
    'en': 'pts',
    'ar': 'نقاط',
    'tt': 'балл',
    'es': 'pts',
  });

  String get pointEqualsRuble => _t({
    'ru': '1 балл = 1 ₽',
    'en': '1 point = 1 ₽',
    'ar': 'نقطة واحدة = 1 ₽',
    'tt': '1 балл = 1 ₽',
    'es': '1 punto = 1 ₽',
  });

  String get usePoints => _t({
    'ru': 'Использовать',
    'en': 'Redeem',
    'ar': 'استخدام',
    'tt': 'Кулланырга',
    'es': 'Canjear',
  });

  String get used => _t({
    'ru': 'Использовано',
    'en': 'Applied',
    'ar': 'تم الاستخدام',
    'tt': 'Кулланылган',
    'es': 'Aplicado',
  });

  String get availableToRedeem => _t({
    'ru': 'Доступно для списания',
    'en': 'Available to redeem',
    'ar': 'متاح للاسترداد',
    'tt': 'Списать өчен мөмкин',
    'es': 'Disponible para canjear',
  });

  String get maxToRedeem => _t({
    'ru': 'Максимум к списанию',
    'en': 'Maximum to redeem',
    'ar': 'الحد الأقصى للاسترداد',
    'tt': 'Максимум списать',
    'es': 'Máximo para canjear',
  });

  String pointsCount(Object n) => _t({
    'ru': '$n баллов',
    'en': '$n points',
    'ar': '$n نقاط',
    'tt': '$n балл',
    'es': '$n puntos',
  });

  String get max30Percent => _t({
    'ru': 'Не более 30% от суммы заказа',
    'en': 'No more than 30% of the order total',
    'ar': 'لا يزيد عن 30٪ من قيمة الطلب',
    'tt': 'Заказ суммасының 30% тан артык түгел',
    'es': 'No más del 30% del total del pedido',
  });

  String pointsRedeemed(Object n) => _t({
    'ru': 'Списано баллов: $n',
    'en': 'Points redeemed: $n',
    'ar': 'النقاط المستردة: $n',
    'tt': 'Списан балл: $n',
    'es': 'Puntos canjeados: $n',
  });

  String discountAmount(Object s) => _t({
    'ru': 'Скидка: $s ₽',
    'en': 'Discount: $s ₽',
    'ar': 'الخصم: $s ₽',
    'tt': 'Ташлама: $s ₽',
    'es': 'Descuento: $s ₽',
  });

  String get usePointsTitle => _t({
    'ru': 'Использовать баллы',
    'en': 'Redeem points',
    'ar': 'استخدام النقاط',
    'tt': 'Баллларны куллану',
    'es': 'Canjear puntos',
  });

  String get availablePointsLabel => _t({
    'ru': 'Доступно баллов',
    'en': 'Available points',
    'ar': 'النقاط المتاحة',
    'tt': 'Мөмкин балллар',
    'es': 'Puntos disponibles',
  });

  String get onePointEquals => _t({
    'ru': '1 балл =',
    'en': '1 point =',
    'ar': 'نقطة واحدة =',
    'tt': '1 балл =',
    'es': '1 punto =',
  });

  String get chooseRedeemAmount => _t({
    'ru': 'Выберите сумму списания:',
    'en': 'Choose amount to redeem:',
    'ar': 'اختر مبلغ الاسترداد:',
    'tt': 'Списать суммасын сайлагыз:',
    'es': 'Elige cuánto canjear:',
  });

  String maxRedeemHint(Object max) => _t({
    'ru': 'Максимум списания: $max баллов (30% от суммы заказа)',
    'en': 'Max redemption: $max points (30% of order total)',
    'ar': 'الحد الأقصى: $max نقطة (30٪ من قيمة الطلب)',
    'tt': 'Максимум списать: $max балл (заказ суммасының 30%)',
    'es': 'Canje máximo: $max puntos (30% del total del pedido)',
  });

  String redeemedPointsSnack(Object n) => _t({
    'ru': 'Списано $n баллов',
    'en': 'Redeemed $n points',
    'ar': 'تم استرداد $n نقطة',
    'tt': '$n балл списан',
    'es': 'Has canjeado $n puntos',
  });

  String allPoints(Object n) => _t({
    'ru': 'Все ($n)',
    'en': 'All ($n)',
    'ar': 'الكل ($n)',
    'tt': 'Барысы ($n)',
    'es': 'Todos ($n)',
  });

  String promoApplied(Object code, Object discount) => _t({
    'ru': 'Промокод $code применен! Скидка: $discount ₽',
    'en': 'Promo $code applied! Discount: $discount ₽',
    'ar': 'تم تطبيق الرمز $code! الخصم: $discount ₽',
    'tt': 'Промокод $code кулланылды! Ташлама: $discount ₽',
    'es': '¡Promo $code aplicada! Descuento: $discount ₽',
  });

  // —— Menu / orders / payments / profile / promos errors ——
  String get menuLoadFailed => _t({
    'ru': 'Не удалось загрузить меню',
    'en': 'Failed to load menu',
    'ar': 'تعذر تحميل القائمة',
    'tt': 'Менюны йөкләп булмады',
    'es': 'No se pudo cargar el menú',
  });

  String get dishesRefreshFailed => _t({
    'ru': 'Не удалось обновить блюда',
    'en': 'Failed to refresh dishes',
    'ar': 'تعذر تحديث الأطباق',
    'tt': 'Ашамлыкларны яңартып булмады',
    'es': 'No se pudieron actualizar los platos',
  });

  String ordersLoadError(Object reason) => _t({
    'ru': 'Ошибка загрузки заказов. $reason',
    'en': 'Failed to load orders. $reason',
    'ar': 'فشل تحميل الطلبات. $reason',
    'tt': 'Заказларны йөкләү хатасы. $reason',
    'es': 'No se pudieron cargar los pedidos. $reason',
  });

  String get ordersRefreshError => _t({
    'ru': 'Ошибка обновления заказов',
    'en': 'Failed to refresh orders',
    'ar': 'فشل تحديث الطلبات',
    'tt': 'Заказларны яңарту хатасы',
    'es': 'No se pudieron actualizar los pedidos',
  });

  String get untitled => _t({
    'ru': 'Без названия',
    'en': 'Untitled',
    'ar': 'بدون عنوان',
    'tt': 'Исемсез',
    'es': 'Sin título',
  });

  String get paymentOnlineDefault => _t({
    'ru': 'Онлайн-оплата',
    'en': 'Online payment',
    'ar': 'دفع عبر الإنترنت',
    'tt': 'Онлайн түләү',
    'es': 'Pago online',
  });

  String get paymentOnlineMasked => _t({
    'ru': 'Онлайн · **** 1234',
    'en': 'Online · **** 1234',
    'ar': 'أونلاين · **** 1234',
    'tt': 'Онлайн · **** 1234',
    'es': 'Online · **** 1234',
  });

  String get paymentRetryCartError => _t({
    'ru':
        'Ошибка оплаты. Пожалуйста, удалите товары из корзины, добавьте заново и повторите попытку.',
    'en':
        'Payment error. Please remove items from the cart, add them again, and retry.',
    'ar':
        'خطأ في الدفع. يرجى حذف المنتجات من السلة وإضافتها مجدداً ثم المحاولة.',
    'tt':
        'Түләү хатасы. Зинһар, товарларны кәрзиннән бетерегез, яңадан өстәгез һәм кабатлап карагыз.',
    'es':
        'Error de pago. Quita los productos del carrito, añádelos de nuevo y vuelve a intentarlo.',
  });

  String get paymentIdMissing => _t({
    'ru': 'Не найден paymentId для проверки.',
    'en': 'paymentId not found for verification.',
    'ar': 'لم يتم العثور على paymentId للتحقق.',
    'tt': 'Тикшерү өчен paymentId табылмады.',
    'es': 'No se encontró paymentId para la verificación.',
  });

  String get paymentNotConfirmedYet => _t({
    'ru': 'Платёж ещё не подтверждён. Попробуйте через пару секунд.',
    'en': 'Payment is not confirmed yet. Try again in a few seconds.',
    'ar': 'لم يتم تأكيد الدفع بعد. حاول بعد ثوانٍ.',
    'tt': 'Түләү әле расланмаган. Берничә секундтан соң кабатлагыз.',
    'es':
        'El pago aún no está confirmado. Inténtalo de nuevo en unos segundos.',
  });

  String get paymentStatusCheckFailed => _t({
    'ru': 'Не удалось проверить статус платежа.',
    'en': 'Failed to check payment status.',
    'ar': 'تعذر التحقق من حالة الدفع.',
    'tt': 'Түләү статусын тикшереп булмады.',
    'es': 'No se pudo comprobar el estado del pago.',
  });

  String get openPaymentPageFailed => _t({
    'ru': 'Не удалось открыть страницу оплаты',
    'en': 'Failed to open payment page',
    'ar': 'تعذر فتح صفحة الدفع',
    'tt': 'Түләү битен ачып булмады',
    'es': 'No se pudo abrir la página de pago',
  });

  String get paymentSuccessStatus => _t({
    'ru': 'Успешно',
    'en': 'Successful',
    'ar': 'نجاح',
    'tt': 'Уңышлы',
    'es': 'Correcto',
  });

  String get paymentErrorStatus => _t({
    'ru': 'Ошибка',
    'en': 'Error',
    'ar': 'خطأ',
    'tt': 'Хата',
    'es': 'Error',
  });

  String get paymentPendingStatus => _t({
    'ru': 'Ожидает',
    'en': 'Pending',
    'ar': 'قيد الانتظار',
    'tt': 'Көтә',
    'es': 'Pendiente',
  });

  String get profileLoadFailed => _t({
    'ru': 'Не удалось загрузить профиль',
    'en': 'Failed to load profile',
    'ar': 'تعذر تحميل الملف',
    'tt': 'Профильне йөкләп булмады',
    'es': 'No se pudo cargar el perfil',
  });

  String get profileSaveFailed => _t({
    'ru': 'Не удалось сохранить профиль',
    'en': 'Failed to save profile',
    'ar': 'تعذر حفظ الملف',
    'tt': 'Профильне саклап булмады',
    'es': 'No se pudo guardar el perfil',
  });

  String get account => _t({
    'ru': 'Аккаунт',
    'en': 'Account',
    'ar': 'الحساب',
    'tt': 'Аккаунт',
    'es': 'Cuenta',
  });

  String get logout => _t({
    'ru': 'Выйти из аккаунта',
    'en': 'Log out',
    'ar': 'تسجيل الخروج',
    'tt': 'Аккаунттан чыгу',
    'es': 'Cerrar sesión',
  });

  String get deleteAccount => _t({
    'ru': 'Удалить аккаунт',
    'en': 'Delete account',
    'ar': 'حذف الحساب',
    'tt': 'Аккаунтны бетерү',
    'es': 'Eliminar cuenta',
  });

  String get deleteWarnTitle => _t({
    'ru': 'Удалить аккаунт?',
    'en': 'Delete your account?',
    'ar': 'حذف حسابك؟',
    'tt': 'Аккаунтны бетерергәме?',
    'es': '¿Eliminar tu cuenta?',
  });

  String get deleteWarnBody => _t({
    'ru': 'Это действие нельзя отменить. Вместе с аккаунтом будут удалены:',
    'en': 'This can\'t be undone. Deleting your account also removes:',
    'ar': 'لا يمكن التراجع عن هذا. سيتم أيضاً حذف:',
    'tt': 'Моны кире кайтарып булмый. Аккаунт белән бергә бетереләчәк:',
    'es': 'No se puede deshacer. Al eliminar tu cuenta también se borrarán:',
  });

  String get deleteLoseOrders => _t({
    'ru': 'История заказов',
    'en': 'Your order history',
    'ar': 'سجل طلباتك',
    'tt': 'Заказлар тарихы',
    'es': 'Tu historial de pedidos',
  });

  String deleteLosePoints(Object n) => _t({
    'ru': 'Бонусные баллы: $n',
    'en': 'Your bonus points: $n',
    'ar': 'نقاط المكافآت: $n',
    'tt': 'Бонус баллары: $n',
    'es': 'Tus puntos de bonificación: $n',
  });

  String get deleteLoseProfile => _t({
    'ru': 'Профиль и вход по email',
    'en': 'Your profile and email sign-in',
    'ar': 'ملفك الشخصي وتسجيل الدخول بالإيميل',
    'tt': 'Профиль һәм email белән керү',
    'es': 'Tu perfil y el acceso con email',
  });

  String get deleteUnderstand => _t({
    'ru': 'Я понимаю, что это нельзя отменить',
    'en': 'I understand this can\'t be undone',
    'ar': 'أفهم أنه لا يمكن التراجع عن هذا',
    'tt': 'Моны кире кайтарып булмаганын аңлыйм',
    'es': 'Entiendo que no se puede deshacer',
  });

  String get deleteAccountConfirm => _t({
    'ru': 'Вы уверены что хотите удалить аккаунт?',
    'en': 'Are you sure you want to delete your account?',
    'ar': 'هل أنت متأكد أنك تريد حذف الحساب؟',
    'tt': 'Аккаунтны бетерергә телисезме?',
    'es': '¿Seguro que quieres eliminar tu cuenta?',
  });

  String get promosLoadError => _t({
    'ru': 'Ошибка загрузки акций',
    'en': 'Failed to load promotions',
    'ar': 'فشل تحميل العروض',
    'tt': 'Акцияләрне йөкләү хатасы',
    'es': 'No se pudieron cargar las promociones',
  });

  String get unitBox =>
      _t({'ru': 'кор', 'en': 'box', 'ar': 'علبة', 'tt': 'кор', 'es': 'caja'});

  String get unitWeight => _t({
    'ru': 'вес',
    'en': 'weight',
    'ar': 'وزن',
    'tt': 'авырлык',
    'es': 'peso',
  });

  // —— Legal ——
  String get termsText => _legalTerms[_code] ?? _legalTerms['ru']!;
  String get privacyText => _legalPrivacy[_code] ?? _legalPrivacy['ru']!;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['ru', 'en', 'ar', 'tt', 'es'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(AppLocalizations(locale));
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

const _legalTerms = {
  'ru': '''
Условия использования приложения «Адам и Ева»

Дата вступления в силу: 01.01.2026

1. Общие положения

Настоящие Условия использования регулируют порядок использования мобильного приложения «Адам и Ева» (далее — «Приложение»).

Используя Приложение, пользователь подтверждает, что ознакомился и согласен с настоящими Условиями.

Если пользователь не согласен с Условиями, он должен прекратить использование Приложения.

2. Регистрация и аккаунт

Для использования некоторых функций Приложения может потребоваться регистрация с указанием имени и адреса электронной почты.

Пользователь обязуется предоставлять достоверную и актуальную информацию.

Пользователь несёт ответственность за сохранность своих данных доступа.

3. Описание сервиса

Приложение предоставляет пользователю возможность:

— Просматривать меню;
— Оформлять заказы;
— Управлять корзиной;
— Просматривать профиль.

Администрация оставляет за собой право изменять функциональность Приложения без предварительного уведомления.

4. Ограничение ответственности

Администрация не несёт ответственности за:

— Перебои в работе сети Интернет;
— Временную недоступность сервиса;
— Действия третьих лиц.

Приложение предоставляется «как есть».

5. Интеллектуальная собственность

Все материалы Приложения (дизайн, логотипы, тексты) являются собственностью правообладателя и защищены законодательством.

6. Изменение условий

Администрация вправе изменять настоящие Условия. Актуальная версия всегда доступна в Приложении.

7. Контактная информация

По вопросам, связанным с использованием Приложения, вы можете связаться с нами:

Email: kauroah@gmail.com
''',
  'en': '''
Terms of Use for the “Adam & Eve” app

Effective date: 01.01.2026

1. General

These Terms of Use govern the use of the “Adam & Eve” mobile application (the “App”).

By using the App, you confirm that you have read and agree to these Terms.

If you do not agree, you must stop using the App.

2. Registration and account

Some features may require registration with your name and email address.

You agree to provide accurate and up-to-date information.

You are responsible for keeping your access data secure.

3. Service description

The App lets you:

— Browse the menu;
— Place orders;
— Manage your cart;
— View your profile.

The administration may change App functionality without prior notice.

4. Limitation of liability

The administration is not liable for:

— Internet outages;
— Temporary service unavailability;
— Actions of third parties.

The App is provided “as is”.

5. Intellectual property

All App materials (design, logos, texts) belong to the rights holder and are protected by law.

6. Changes to the terms

The administration may update these Terms. The current version is always available in the App.

7. Contact

For questions about using the App:

Email: kauroah@gmail.com
''',
  'ar': '''
شروط استخدام تطبيق «آدم وحواء»

تاريخ السريان: 01.01.2026

1. أحكام عامة

تنظّم شروط الاستخدام هذه طريقة استخدام تطبيق «آدم وحواء» للجوّال (ويُشار إليه لاحقاً بـ«التطبيق»).

باستخدامك للتطبيق، تؤكد أنك اطّلعت على هذه الشروط ووافقت عليها.

إذا لم توافق، يجب عليك التوقف عن استخدام التطبيق.

2. التسجيل والحساب

قد تتطلب بعض الميزات التسجيل بالاسم والبريد الإلكتروني.

تتعهد بتقديم معلومات صحيحة ومحدّثة.

أنت مسؤول عن حماية بيانات الدخول الخاصة بك.

3. وصف الخدمة

يتيح لك التطبيق:

— تصفّح القائمة؛
— تقديم الطلبات؛
— إدارة السلة؛
— عرض الملف الشخصي.

تحتفظ الإدارة بحق تغيير وظائف التطبيق دون إشعار مسبق.

4. تحديد المسؤولية

لا تتحمل الإدارة المسؤولية عن:

— انقطاع الإنترنت؛
— عدم توفر الخدمة مؤقتاً؛
— أفعال أطراف ثالثة.

يُقدَّم التطبيق «كما هو».

5. الملكية الفكرية

جميع مواد التطبيق (التصميم، الشعارات، النصوص) ملك لصاحب الحقوق ومحمية بموجب القانون.

6. تعديل الشروط

يحق للإدارة تعديل هذه الشروط. النسخة الحالية متاحة دائماً داخل التطبيق.

7. معلومات التواصل

للاستفسارات المتعلقة باستخدام التطبيق:

Email: kauroah@gmail.com
''',
  'tt': '''
«Адам һәм Һава» кушымтасын куллану шартлары

Көчкә керү датасы: 01.01.2026

1. Гомуми нигезләмәләр

Бу Куллану шартлары «Адам һәм Һава» мобиль кушымтасын (алга таба — «Кушымта») куллану тәртибен көйли.

Кушымтаны кулланып, кулланучы бу Шартлар белән танышканлыгын һәм ризалыгын раслый.

Әгәр кулланучы Шартлар белән килешмәсә, ул Кушымтаны куллануны туктатырга тиеш.

2. Теркәлү һәм аккаунт

Кушымтаның кайбер функцияләрен куллану өчен исем һәм электрон почта белән теркәлү таләп ителергә мөмкин.

Кулланучы дөрес һәм актуаль мәгълүмат бирергә бурычлы.

Кулланучы үзенең керү мәгълүматларын саклау өчен җаваплы.

3. Сервис тасвирламасы

Кушымта мөмкинлек бирә:

— Менюны карарга;
— Заказлар рәсмиләштерергә;
— Кәрзинне идарә итәргә;
— Профильне карарга.

Администрация алдан хәбәр итмичә Кушымта функцияләрен үзгәртү хокукын саклый.

4. Җаваплылыкны чикләү

Администрация җаваплы түгел:

— Интернет өзелүләре өчен;
— Сервисның вакытлыча эшләмәве өчен;
— Өченче затлар гамәлләре өчен.

Кушымта «бар килеш» тәкъдим ителә.

5. Интеллектуаль милек

Кушымтаның барлык материаллары (дизайн, логотиплар, текстлар) хокук иясенең милке һәм закон белән саклана.

6. Шартларны үзгәртү

Администрация бу Шартларны үзгәртергә хокуклы. Актуаль версия һәрвакыт Кушымтада бар.

7. Элемтә мәгълүматы

Кушымтаны куллану буенча сораулар өчен:

Email: kauroah@gmail.com
''',
  'es': '''
Términos de uso de la app «Adam & Eve»

Fecha de entrada en vigor: 01.01.2026

1. Disposiciones generales

Estos Términos de uso regulan el uso de la aplicación móvil «Adam & Eve» (la «App»).

Al usar la App, confirmas que has leído y aceptas estos Términos.

Si no estás de acuerdo, debes dejar de usar la App.

2. Registro y cuenta

Algunas funciones pueden requerir registrarse con tu nombre y dirección de email.

Te comprometes a proporcionar información veraz y actualizada.

Eres responsable de mantener seguros tus datos de acceso.

3. Descripción del servicio

La App te permite:

— Ver el menú;
— Realizar pedidos;
— Gestionar tu carrito;
— Ver tu perfil.

La administración puede cambiar las funciones de la App sin previo aviso.

4. Limitación de responsabilidad

La administración no se hace responsable de:

— Cortes de internet;
— La falta temporal de disponibilidad del servicio;
— Las acciones de terceros.

La App se ofrece «tal cual».

5. Propiedad intelectual

Todos los materiales de la App (diseño, logotipos, textos) pertenecen al titular de los derechos y están protegidos por la ley.

6. Cambios en los términos

La administración puede actualizar estos Términos. La versión vigente siempre está disponible en la App.

7. Contacto

Para preguntas sobre el uso de la App:

Email: kauroah@gmail.com
''',
};

const _legalPrivacy = {
  'ru': '''
Политика конфиденциальности приложения «Адам и Ева»

Дата вступления в силу: 01.01.2026

1. Общие положения

Настоящая Политика конфиденциальности описывает, какие данные мы собираем, как их используем и как защищаем.

Используя Приложение, пользователь соглашается с настоящей Политикой.

2. Какие данные мы собираем

Мы можем собирать следующие данные:

— Имя пользователя;
— Адрес электронной почты;
— Технические данные устройства (тип устройства, версия ОС);
— Данные о заказах внутри приложения.

Мы НЕ собираем банковские данные пользователей.

3. Цели обработки данных

Персональные данные используются для:

— Создания и управления аккаунтом;
— Авторизации пользователя;
— Обработки заказов;
— Улучшения работы Приложения;
— Связи с пользователем при необходимости.

4. Хранение и защита данных

Мы принимаем разумные технические и организационные меры для защиты персональных данных от несанкционированного доступа, изменения или уничтожения.

Данные хранятся в защищённых сервисах и не передаются третьим лицам, за исключением случаев, предусмотренных законодательством.

5. Передача третьим лицам

Данные могут передаваться только:

— В рамках требований законодательства;
— Техническим подрядчикам, обеспечивающим работу сервиса (например, серверные провайдеры).

6. Права пользователя

Пользователь имеет право:

— Запросить информацию о своих данных;
— Требовать исправления или удаления данных;
— Отозвать согласие на обработку данных.

Для этого необходимо направить запрос по электронной почте.

7. Контактная информация

По вопросам обработки персональных данных:

Email: kauroah@gmail.com
''',
  'en': '''
Privacy Policy for the “Adam & Eve” app

Effective date: 01.01.2026

1. General

This Privacy Policy describes what data we collect, how we use it, and how we protect it.

By using the App, you agree to this Policy.

2. What data we collect

We may collect:

— Name;
— Email address;
— Device technical data (device type, OS version);
— Order data inside the App.

We do NOT collect users’ banking details.

3. Purposes of processing

Personal data is used to:

— Create and manage an account;
— Authenticate the user;
— Process orders;
— Improve the App;
— Contact the user when needed.

4. Storage and protection

We take reasonable technical and organizational measures to protect personal data from unauthorized access, alteration, or destruction.

Data is stored in secured services and is not shared with third parties except as required by law.

5. Sharing with third parties

Data may be shared only:

— As required by law;
— With technical contractors that run the service (e.g. hosting providers).

6. User rights

You may:

— Request information about your data;
— Request correction or deletion;
— Withdraw consent to processing.

To do so, send a request by email.

7. Contact

For personal data questions:

Email: kauroah@gmail.com
''',
  'ar': '''
سياسة خصوصية تطبيق «آدم وحواء»

تاريخ السريان: 01.01.2026

1. أحكام عامة

تصف سياسة الخصوصية هذه البيانات التي نجمعها وكيفية استخدامها وحمايتها.

باستخدامك للتطبيق، توافق على هذه السياسة.

2. البيانات التي نجمعها

قد نجمع:

— الاسم؛
— البريد الإلكتروني؛
— بيانات تقنية للجهاز (نوع الجهاز، إصدار النظام)؛
— بيانات الطلبات داخل التطبيق.

نحن لا نجمع البيانات البنكية للمستخدمين.

3. أغراض المعالجة

تُستخدم البيانات الشخصية من أجل:

— إنشاء الحساب وإدارته؛
— تسجيل الدخول؛
— معالجة الطلبات؛
— تحسين التطبيق؛
— التواصل معك عند الحاجة.

4. التخزين والحماية

نتخذ تدابير تقنية وتنظيمية معقولة لحماية البيانات من الوصول غير المصرح أو التعديل أو الإتلاف.

تُخزَّن البيانات في خدمات محمية ولا تُنقل لأطراف ثالثة إلا وفق القانون.

5. النقل لأطراف ثالثة

قد تُنقل البيانات فقط:

— وفق متطلبات القانون؛
— لمقاولين تقنيين يشغّلون الخدمة (مثل مزوّدي الاستضافة).

6. حقوق المستخدم

يحق لك:

— طلب معلومات عن بياناتك؛
— طلب تصحيحها أو حذفها؛
— سحب الموافقة على المعالجة.

لذلك أرسل طلباً عبر البريد الإلكتروني.

7. معلومات التواصل

لأسئلة معالجة البيانات الشخصية:

Email: kauroah@gmail.com
''',
  'tt': '''
«Адам һәм Һава» кушымтасының конфиденциальлек сәясәте

Көчкә керү датасы: 01.01.2026

1. Гомуми нигезләмәләр

Бу Конфиденциальлек сәясәте без нинди мәгълүмат җыюыбызны, аны ничек куллануыбызны һәм саклавыбызны тасвирлый.

Кушымтаны кулланып, кулланучы бу Сәясәт белән килешә.

2. Без нинди мәгълүмат җыябыз

Без түбәндәге мәгълүматны җыя алабыз:

— Кулланучы исеме;
— Электрон почта адресы;
— Җайланманың техник мәгълүматы (җайланма төре, ОС версиясе);
— Кушымта эчендәге заказ мәгълүматы.

Без кулланучыларның банк мәгълүматын ҖЫЙМЫЙБЫЗ.

3. Мәгълүматны эшкәртү максатлары

Шәхси мәгълүмат кулланыла:

— Аккаунт булдыру һәм идарә итү өчен;
— Кулланучыны авторизацияләү өчен;
— Заказларны эшкәртү өчен;
— Кушымта эшен яхшырту өчен;
— Кирәк булганда кулланучы белән элемтә өчен.

4. Саклау һәм яклау

Без шәхси мәгълүматны рөхсәтсез керүдән, үзгәртүдән яки юкка чыгарудан яклау өчен уңайлы техник һәм оештыру чараларын күребез.

Мәгълүмат сакланган сервисларда саклана һәм закон таләп иткән очраклардан тыш өченче затларга бирелми.

5. Өченче затларга тапшыру

Мәгълүмат бары тик:

— Закон таләпләре кысаларында;
— Сервис эшен тәэмин итүче техник подрядчикларга (мәсәлән, хостинг провайдерларына) бирелергә мөмкин.

6. Кулланучы хокуклары

Кулланучы хокуклы:

— Үз мәгълүматы турында сорарга;
— Мәгълүматны төзәтүне яки бетерүне таләп итәргә;
— Эшкәртүгә ризалыкны кире алырга.

Моның өчен электрон почта аша сорау җибәрергә кирәк.

7. Элемтә мәгълүматы

Шәхси мәгълүматны эшкәртү буенча сораулар өчен:

Email: kauroah@gmail.com
''',
  'es': '''
Política de privacidad de la app «Adam & Eve»

Fecha de entrada en vigor: 01.01.2026

1. Disposiciones generales

Esta Política de privacidad describe qué datos recopilamos, cómo los usamos y cómo los protegemos.

Al usar la App, aceptas esta Política.

2. Qué datos recopilamos

Podemos recopilar:

— Nombre;
— Dirección de email;
— Datos técnicos del dispositivo (tipo de dispositivo, versión del sistema operativo);
— Datos de los pedidos dentro de la App.

NO recopilamos los datos bancarios de los usuarios.

3. Finalidades del tratamiento

Los datos personales se usan para:

— Crear y gestionar una cuenta;
— Autenticar al usuario;
— Procesar pedidos;
— Mejorar la App;
— Contactar con el usuario cuando sea necesario.

4. Almacenamiento y protección

Tomamos medidas técnicas y organizativas razonables para proteger los datos personales frente a accesos no autorizados, alteraciones o destrucción.

Los datos se almacenan en servicios protegidos y no se comparten con terceros, salvo cuando lo exija la ley.

5. Comunicación a terceros

Los datos solo pueden compartirse:

— Cuando lo exija la ley;
— Con proveedores técnicos que hacen funcionar el servicio (por ejemplo, proveedores de hosting).

6. Derechos del usuario

Puedes:

— Solicitar información sobre tus datos;
— Solicitar su corrección o eliminación;
— Retirar el consentimiento para su tratamiento.

Para ello, envía una solicitud por email.

7. Contacto

Para preguntas sobre datos personales:

Email: kauroah@gmail.com
''',
};
