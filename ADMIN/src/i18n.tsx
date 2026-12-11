import { createContext, ReactNode, useCallback, useContext, useEffect, useMemo, useState } from "react";

export type Lang = "ru" | "en" | "ar";

// [ru, en, ar]
const D: Record<string, [string, string, string]> = {
  admin: ["Администратор", "Admin", "مسؤول"],
  adminPanel: ["Панель управления", "Admin panel", "لوحة التحكم"],
  all: ["Все", "All", "الكل"],
  cancel: ["Отмена", "Cancel", "إلغاء"],
  confirm: ["Подтвердить", "Confirm", "تأكيد"],
  save: ["Сохранить", "Save", "حفظ"],
  reset: ["Сбросить", "Reset", "تراجع"],
  edit: ["Изменить", "Edit", "تعديل"],
  delete: ["Удалить", "Delete", "حذف"],
  remove: ["Убрать", "Remove", "إزالة"],
  deleted: ["Удалено", "Deleted", "تم الحذف"],
  savedLive: ["Сохранено — уже в приложении", "Saved — live in the app", "اتحفظ — ظاهر في التطبيق دلوقتي"],
  retry: ["Повторить", "Retry", "إعادة المحاولة"],
  refresh: ["Обновить", "Refresh", "تحديث"],
  live: ["Обновляется автоматически", "Updates live", "بيتحدث تلقائي"],
  optional: ["Необязательно", "Optional", "اختياري"],
  prev: ["Назад", "Previous", "السابق"],
  next: ["Далее", "Next", "التالي"],
  pageOf: ["Стр. {page} из {total}", "Page {page} of {total}", "صفحة {page} من {total}"],
  email: ["E-mail", "Email", "البريد الإلكتروني"],
  name: ["Имя", "Name", "الاسم"],
  title: ["Название", "Title", "الاسم"],
  description: ["Описание", "Description", "الوصف"],
  category: ["Категория", "Category", "القسم"],
  categories: ["Категории", "Categories", "الأقسام"],
  price: ["Цена", "Price", "السعر"],
  photo: ["Фото", "Photo", "الصورة"],
  phone: ["Телефон", "Phone", "الهاتف"],
  status: ["Статус", "Status", "الحالة"],
  customer: ["Клиент", "Customer", "العميل"],
  user: ["Пользователь", "User", "المستخدم"],
  role: ["Роль", "Role", "الصلاحية"],
  points: ["Баллы", "Points", "النقاط"],
  item: ["Позиция", "Item", "الصنف"],
  items: ["Состав", "Items", "الأصناف"],
  qty: ["Кол-во", "Qty", "الكمية"],
  total: ["Итого", "Total", "الإجمالي"],
  subtotal: ["Сумма", "Subtotal", "المجموع الفرعي"],
  discount: ["Скидка", "Discount", "الخصم"],
  deliveryFee: ["Доставка", "Delivery", "التوصيل"],
  pointsUsed: ["Списано баллов", "Points used", "نقاط مستخدمة"],
  payment: ["Оплата", "Payment", "الدفع"],
  paymentStatus: ["Статус оплаты", "Payment status", "حالة الدفع"],
  created: ["Создан", "Created", "التاريخ"],
  time: ["Время", "Time", "الوقت"],
  order: ["Заказ", "Order", "طلب"],
  pickup: ["Адрес / филиал", "Pickup / address", "الفرع / العنوان"],
  notes: ["Комментарий", "Notes", "ملاحظات"],
  needsMigration: ["Нужна миграция базы: выполните BACKEND/supabase/migrations/001_admin_dashboard.sql в Supabase.", "Database migration needed: run BACKEND/supabase/migrations/001_admin_dashboard.sql in Supabase.", "محتاج تشغيل ملف الـ SQL: BACKEND/supabase/migrations/001_admin_dashboard.sql في Supabase."],

  "err.network": ["Нет связи с сервером", "Can't reach the server", "مفيش اتصال بالسيرفر"],
  "err.server": ["Ошибка сервера, попробуйте ещё раз", "Server error, try again", "خطأ في السيرفر، جرّب تاني"],
  "err.generic": ["Что-то пошло не так", "Something went wrong", "حصل خطأ"],

  "nav.overview": ["Обзор", "Overview", "نظرة عامة"],
  "nav.orders": ["Заказы", "Orders", "الطلبات"],
  "nav.menu": ["Меню", "Menu", "المنيو"],
  "nav.promos": ["Промокоды", "Promo codes", "أكواد الخصم"],
  "nav.users": ["Клиенты", "Customers", "العملاء"],
  "nav.branches": ["Филиалы", "Branches", "الفروع"],
  "nav.support": ["Поддержка", "Support", "الدعم"],
  "nav.settings": ["Настройки", "Settings", "الإعدادات"],


  "overview.sub": ["Продажи и заказы за период", "Sales and orders for the period", "المبيعات والطلبات خلال الفترة"],
  "overview.revenueChart": ["Выручка", "Revenue", "الإيرادات"],
  "overview.byStatus": ["Заказы по статусам", "Orders by status", "الطلبات حسب الحالة"],
  "overview.payment": ["Способы оплаты", "Payment methods", "طرق الدفع"],
  "overview.topItems": ["Топ позиций", "Best sellers", "الأكثر مبيعاً"],
  "overview.noData": ["Нет данных за этот период", "No data for this period", "مفيش بيانات في الفترة دي"],
  "period.today": ["Сегодня", "Today", "النهارده"],
  "period.week": ["7 дней", "7 days", "٧ أيام"],
  "period.month": ["30 дней", "30 days", "٣٠ يوم"],
  "period.all": ["Всё время", "All time", "كل الوقت"],
  "kpi.revenue": ["Выручка", "Revenue", "الإيرادات"],
  "kpi.orders": ["Заказы", "Orders", "الطلبات"],
  "kpi.avg": ["Средний чек", "Average order", "متوسط الطلب"],
  "kpi.customers": ["Покупатели", "Customers", "العملاء"],
  "kpi.newUsers": ["Новые пользователи", "New users", "مستخدمين جدد"],

  "status.pending": ["Новый", "New", "جديد"],
  "status.preparing": ["Готовится", "Preparing", "بيتحضّر"],
  "status.ready": ["Готов к выдаче", "Ready", "جاهز للاستلام"],
  "status.completed": ["Выдан", "Completed", "اتسلّم"],
  "status.cancelled": ["Отменён", "Cancelled", "ملغي"],
  "pay.cod": ["При получении", "On pickup", "عند الاستلام"],
  "pay.card": ["Картой онлайн", "Card online", "كارت أونلاين"],
  "pay.online": ["Онлайн", "Online", "أونلاين"],
  "pay.other": ["Другое", "Other", "أخرى"],
  "payStatus.unpaid": ["Не оплачен", "Unpaid", "غير مدفوع"],
  "payStatus.pending": ["Ожидает", "Pending", "في الانتظار"],
  "payStatus.paid": ["Оплачен", "Paid", "مدفوع"],
  "payStatus.failed": ["Ошибка", "Failed", "فشل"],
  "payStatus.refunded": ["Возврат", "Refunded", "مسترد"],
  "payStatus.cancelled": ["Отменён", "Cancelled", "ملغي"],

  "orders.active": ["В работе", "Active", "شغّالة"],
  "orders.search": ["№ заказа, имя или e-mail", "Order #, name or email", "رقم الطلب أو الاسم أو الإيميل"],
  "orders.none": ["Заказов нет", "No orders", "مفيش طلبات"],
  "orders.noneActive": ["Нет заказов в работе — всё выдано 🎉", "No active orders — all done 🎉", "مفيش طلبات شغالة — كله خلص 🎉"],
  "orders.new": ["Новых заказов: {n}", "{n} new order(s)", "طلبات جديدة: {n}"],
  "orders.pointsReversed": ["Баллы клиента возвращены: −{back} начисленных, +{refund} потраченных", "Customer points reversed: −{back} earned, +{refund} spent returned", "نقاط العميل اترجعت: اتخصم {back} نقطة كسبها، ورجعله {refund} نقطة كان صرفها"],
  "orders.unpaid": ["Не оплачены", "Not paid", "متدفعتش"],
  "orders.unpaidHint": ["Клиент открыл оплату, но не завершил. Эти заказы не нужно готовить.", "The customer opened the payment but didn't finish. Don't prepare these.", "العميل فتح صفحة الدفع ومكمّلش. الطلبات دي متتجهزش."],
  "orders.updated": ["Заказ #{id} обновлён — клиент видит в приложении", "Order #{id} updated — the customer sees it", "طلب #{id} اتحدث — العميل شايفه في التطبيق"],
  "orders.to.preparing": ["Начать готовить", "Start preparing", "ابدأ التحضير"],
  "orders.to.ready": ["Готов", "Mark ready", "جاهز"],
  "orders.to.completed": ["Выдан", "Hand over", "اتسلّم"],
  "orders.cancel": ["Отменить заказ", "Cancel order", "إلغاء الطلب"],
  "orders.soundOn": ["Звук новых заказов включён", "New-order sound on", "صوت الطلبات الجديدة شغال"],
  "orders.soundOff": ["Звук выключен", "Sound off", "الصوت مقفول"],

  "menu.sub": ["Всё, что вы меняете, сразу видно в приложении", "Everything you change shows up in the app right away", "أي تعديل هنا بيظهر في التطبيق على طول"],
  "menu.addItem": ["Добавить позицию", "Add item", "إضافة صنف"],
  "menu.editItem": ["Редактировать позицию", "Edit item", "تعديل صنف"],
  "menu.addCat": ["Категория", "Category", "قسم جديد"],
  "menu.editCat": ["Переименовать категорию", "Rename category", "تعديل القسم"],
  "menu.search": ["Поиск по меню", "Search menu", "دوّر في المنيو"],
  "menu.shown": ["В приложении", "Visible", "ظاهر"],
  "menu.hidden": ["Скрытые", "Hidden", "مخفي"],
  "menu.hiddenOne": ["Скрыто", "Hidden", "مخفي"],
  "menu.inApp": ["Показывать", "Visible in app", "يظهر في التطبيق"],
  "menu.soldOut": ["Нет в наличии", "Unavailable", "غير متاح"],
  "menu.availYes": ["В наличии", "Available", "متاح"],
  "menu.availToday": ["Нет сегодня", "Not today", "مش متاح النهارده"],
  "menu.availOff": ["Нет в наличии", "Unavailable", "مش متاح"],
  "menu.availHint": ["Клиенты видят позицию с пометкой «нет в наличии» и не могут её заказать. «Нет сегодня» само вернётся завтра.", "Customers see the item marked unavailable and can't order it. “Not today” comes back by itself tomorrow.", "العميل بيشوف الصنف ومكتوب عليه «غير متاح» ومش بيقدر يطلبه. «مش متاح النهارده» بيرجع متاح لوحده بكرة."],
  
  
  "menu.popular": ["Хит", "Popular", "الأكثر طلباً"],
  "menu.empty": ["Ничего не найдено", "Nothing here", "مفيش أصناف"],
  "menu.deleteItem": ["Удалить «{name}»?", "Delete “{name}”?", "حذف «{name}»؟"],
  "menu.deleteItemHint": ["Если позиция уже была в заказах, удалить нельзя — просто скройте её.", "If it was ever ordered it can't be deleted — hide it instead.", "لو الصنف ده اتطلب قبل كده مش هينفع يتحذف — خليه مخفي بدل كده."],
  "menu.deleteCat": ["Удалить категорию «{name}»?", "Delete category “{name}”?", "حذف قسم «{name}»؟"],
  "menu.drag": ["Перетащите, чтобы изменить порядок в приложении", "Drag to change the order in the app", "اسحب عشان تغيّر الترتيب في التطبيق"],
  "menu.reordered": ["Порядок категорий обновлён", "Category order updated", "ترتيب الأقسام اتحدث"],
  "menu.upload": ["Загрузить", "Upload", "رفع صورة"],
  "menu.fromApp": ["Из приложения", "App images", "صور التطبيق"],
  "menu.choosePhoto": ["Выбрать фото", "Choose photo", "اختار صورة"],
  "menu.iiko": ["ID товара в iiko", "iiko product ID", "رقم المنتج في iiko"],
  "menu.iikoHint": ["Нужен для онлайн-оплаты", "Needed for online payment", "مطلوب للدفع الأونلاين"],

  "promos.sub": ["Промокоды, которые клиенты вводят в корзине", "Codes customers enter in the cart", "الأكواد اللي العملاء بيكتبوها في السلة"],
  "promos.add": ["Новый промокод", "New promo code", "كود جديد"],
  "promos.edit": ["Редактировать промокод", "Edit promo code", "تعديل الكود"],
  "promos.code": ["Код", "Code", "الكود"],
  "promos.codeHint": ["Латиница и цифры, без пробелов", "Letters and digits, no spaces", "حروف وأرقام من غير مسافات"],
  "promos.discount": ["Скидка", "Discount", "الخصم"],
  "promos.type": ["Тип скидки", "Discount type", "نوع الخصم"],
  "promos.percent": ["Процент", "Percent", "نسبة"],
  "promos.fixed": ["Сумма", "Fixed amount", "مبلغ ثابت"],
  "promos.amountPct": ["Скидка, %", "Discount, %", "الخصم ٪"],
  "promos.amountRub": ["Скидка, ₽", "Discount, ₽", "الخصم ₽"],
  "promos.min": ["Мин. сумма заказа", "Minimum order", "أقل قيمة للطلب"],
  "promos.period": ["Период", "Valid", "المدة"],
  "promos.from": ["Действует с", "Valid from", "يبدأ من"],
  "promos.to": ["Действует до", "Valid until", "ينتهي في"],
  "promos.always": ["Бессрочно", "No end date", "مفتوح"],
  "promos.used": ["Использован", "Used", "استُخدم"],
  "promos.activeLabel": ["Активен", "Active", "مفعّل"],
  "promos.empty": ["Промокодов пока нет", "No promo codes yet", "مفيش أكواد لسه"],
  "promos.delete": ["Удалить промокод {code}?", "Delete promo code {code}?", "حذف الكود {code}؟"],
  "promos.state.active": ["Работает", "Running", "شغال"],
  "promos.state.off": ["Выключен", "Off", "مقفول"],
  "promos.state.scheduled": ["Запланирован", "Scheduled", "مجدول"],
  "promos.state.expired": ["Истёк", "Expired", "منتهي"],

  "users.sub": ["Клиенты приложения", "App customers", "عملاء التطبيق"],
  "users.total": ["Всего: {n}", "{n} total", "الإجمالي: {n}"],
  "users.search": ["Имя, e-mail или ID", "Name, email or ID", "الاسم أو الإيميل أو الرقم"],
  "users.blocked": ["Заблокированные", "Blocked", "المحظورين"],
  "users.blockedOne": ["Заблокирован", "Blocked", "محظور"],
  "users.empty": ["Никого не найдено", "No users found", "مفيش نتائج"],
  "users.joined": ["Регистрация", "Joined", "التسجيل"],
  "users.lastSeen": ["Был в приложении", "Last active", "آخر نشاط"],
  "users.earned": ["Начислено", "Earned", "اتكسب"],
  "users.spent": ["Списано", "Redeemed", "اتصرف"],
  "users.roleHint": ["Только пометка для вас — на приложение не влияет", "Just a label for you — doesn't change the app", "مجرد علامة ليك — مش بتأثر على التطبيق"],
  "users.block": ["Заблокировать", "Block user", "حظر المستخدم"],
  "users.unblock": ["Разблокировать", "Unblock user", "فك الحظر"],
  "users.blockQ": ["Заблокировать {email}?", "Block {email}?", "حظر {email}؟"],
  "users.blockHint": ["Пользователь сразу выйдет из приложения и не сможет войти.", "They'll be signed out of the app and can't sign in again.", "هيخرج من التطبيق ومش هيقدر يدخل تاني."],
  "users.adjust": ["Начислить / списать баллы", "Add / remove points", "إضافة / خصم نقاط"],
  "users.reason": ["Причина (увидит клиент)", "Reason (the customer sees it)", "السبب (العميل هيشوفه)"],
  "users.add": ["Начислить", "Add", "إضافة"],
  "users.subtract": ["Списать", "Remove", "خصم"],
  "users.pointsDone": ["Баллы обновлены", "Points updated", "النقاط اتحدثت"],
  "users.orders": ["Последние заказы", "Recent orders", "آخر الطلبات"],
  "users.noOrders": ["Заказов ещё не было", "No orders yet", "مفيش طلبات لسه"],
  "users.history": ["История баллов", "Points history", "سجل النقاط"],
  "role.customer": ["Клиент", "Customer", "عميل"],
  "role.manager": ["Менеджер", "Manager", "مدير"],
  "role.admin": ["Администратор", "Admin", "أدمن"],

  "branches.sub": ["Точки самовывоза, которые клиент выбирает в приложении", "Pickup points customers choose in the app", "فروع الاستلام اللي العميل بيختار منها في التطبيق"],
  "branches.add": ["Новый филиал", "New branch", "فرع جديد"],
  "branches.edit": ["Редактировать филиал", "Edit branch", "تعديل الفرع"],
  "branches.street": ["Улица, дом", "Street address", "العنوان"],
  "branches.city": ["Город", "City", "المدينة"],
  "branches.hours": ["Часы работы", "Opening hours", "مواعيد العمل"],
  "branches.order": ["Порядок", "Order", "الترتيب"],
  "branches.orderHint": ["Меньше — выше в списке", "Lower shows first", "الأصغر يظهر الأول"],
  "branches.hidden": ["Скрыт в приложении", "Hidden in the app", "مخفي من التطبيق"],
  "branches.empty": ["Филиалов нет", "No branches", "مفيش فروع"],
  "branches.delete": ["Удалить филиал «{name}»?", "Delete branch “{name}”?", "حذف فرع «{name}»؟"],
  "branches.deleteHint": ["Можно просто скрыть его — тогда он вернётся одной кнопкой.", "You can hide it instead and bring it back with one click.", "ممكن تخفيه بدل الحذف وترجّعه بضغطة."],

  "support.sub": ["Обращения из приложения. Ответ уходит клиенту на e-mail.", "Requests from the app. Replies go to the customer's email.", "رسائل العملاء من التطبيق. الرد بيوصل للعميل على الإيميل."],
  "support.open": ["Открытые", "Open", "مفتوحة"],
  "support.closed": ["Закрытые", "Closed", "مقفولة"],
  "support.openOne": ["Открыто", "Open", "مفتوحة"],
  "support.closedOne": ["Закрыто", "Closed", "مقفولة"],
  "support.empty": ["Обращений нет", "No requests", "مفيش رسائل"],
  "support.waiting": ["Ждёт ответа", "Waiting", "مستني رد"],
  "support.guest": ["Гость", "Guest", "زائر"],
  "support.reply": ["Ответ", "Reply", "الرد"],
  "support.replyHint": ["Ответ придёт на {email}", "The reply goes to {email}", "الرد هيروح على {email}"],
  "support.noEmail": ["У клиента нет e-mail — ответ сохранится только здесь", "No email — the reply is only saved here", "مفيش إيميل — الرد هيتحفظ هنا بس"],
  "support.send": ["Отправить", "Send", "إرسال"],
  "support.emailed": ["Ответ отправлен клиенту на e-mail", "Reply emailed to the customer", "الرد اتبعت للعميل على الإيميل"],
  "support.notEmailed": ["Ответ сохранён, но e-mail не отправлен", "Reply saved, but the email wasn't sent", "الرد اتحفظ بس الإيميل متبعتش"],
  "support.close": ["Закрыть обращение", "Close", "قفل الرسالة"],
  "support.reopen": ["Открыть снова", "Reopen", "إعادة فتح"],
  "support.closedDone": ["Обращение закрыто", "Request closed", "اتقفلت"],
  "support.reopened": ["Обращение открыто снова", "Request reopened", "اتفتحت تاني"],
  "support.deleteQ": ["Удалить обращение #{id}?", "Delete request #{id}?", "حذف الرسالة #{id}؟"],
  "topic.order_issue": ["Проблема с заказом", "Order issue", "مشكلة في طلب"],
  "topic.payment": ["Оплата", "Payment", "الدفع"],
  "topic.refund": ["Возврат", "Refund", "استرداد"],
  "topic.other": ["Другое", "Other", "أخرى"],

  "settings.sub": ["Применяется в приложении в течение минуты", "Applied in the app within a minute", "بيتطبق في التطبيق خلال دقيقة"],
  "settings.app": ["Приложение", "App", "التطبيق"],
  "settings.maintenance": ["Технический перерыв", "Maintenance mode", "وضع الصيانة"],
  "settings.maintenanceHint": ["Клиенты увидят сообщение вместо меню и не смогут заказать.", "Customers see a message instead of the menu and can't order.", "العملاء هيشوفوا رسالة بدل المنيو ومش هيقدروا يطلبوا."],
  "settings.maintenanceMsg": ["Сообщение клиентам", "Message to customers", "رسالة للعملاء"],
  "settings.maintenancePh": ["Мы скоро вернёмся!", "We'll be back soon!", "راجعين قريب!"],
  "settings.announcement": ["Объявление в меню", "Menu announcement", "إعلان في المنيو"],
  "settings.announcementHint": ["Короткая строка над меню. Пусто — не показывается.", "A short line above the menu. Empty = hidden.", "سطر قصير فوق المنيو. لو فاضي مش هيظهر."],
  "settings.supportEmail": ["E-mail поддержки", "Support email", "إيميل الدعم"],
  "settings.supportPhone": ["Телефон поддержки", "Support phone", "تليفون الدعم"],
  "settings.hours": ["Часы работы", "Opening hours", "مواعيد العمل"],
  "settings.loyalty": ["Бонусная программа", "Loyalty program", "برنامج النقاط"],
  "loyalty.perThousand": ["Баллов за каждые 1000 ₽", "Points per 1000 ₽", "نقاط لكل ١٠٠٠ ₽"],
  "loyalty.perThousandHint": ["Заказ на 1000 ₽ → {n} баллов", "A 1000 ₽ order → {n} points", "طلب بـ ١٠٠٠ ₽ ← {n} نقطة"],
  "loyalty.welcome": ["Приветственный бонус", "Welcome bonus", "نقاط الترحيب"],
  "loyalty.welcomeHint": ["Начисляется при первой регистрации. 0 — выключено.", "Given on first sign-up. 0 = off.", "بتتضاف أول ما يسجل. ٠ = مقفول."],
  "loyalty.minRedeem": ["Минимум баллов для списания", "Minimum points to redeem", "أقل نقاط للاستخدام"],
  "loyalty.maxPercent": ["Макс. % заказа баллами", "Max % of order paid with points", "أقصى ٪ من الطلب بالنقاط"],
};

const IDX: Record<Lang, number> = { ru: 0, en: 1, ar: 2 };

type Ctx = { lang: Lang; setLang: (l: Lang) => void; t: (key: string, vars?: Record<string, string | number>) => string };
const LangCtx = createContext<Ctx>(null as any);

function initialLang(): Lang {
  const saved = localStorage.getItem("admin_lang") as Lang | null;
  if (saved && saved in IDX) return saved;
  const nav = navigator.language.toLowerCase();
  return nav.startsWith("ar") ? "ar" : nav.startsWith("en") ? "en" : "ru";
}

export function LangProvider({ children }: { children: ReactNode }) {
  const [lang, setLangState] = useState<Lang>(initialLang);
  useEffect(() => {
    document.documentElement.lang = lang;
    document.documentElement.dir = lang === "ar" ? "rtl" : "ltr";
  }, [lang]);
  const setLang = useCallback((l: Lang) => {
    localStorage.setItem("admin_lang", l);
    setLangState(l);
  }, []);
  const t = useCallback(
    (key: string, vars?: Record<string, string | number>) => {
      // Unknown keys (e.g. a new payment method) fall back to their last part.
      let s = D[key]?.[IDX[lang]] ?? key.split(".").pop() ?? key;
      if (vars) for (const [k, v] of Object.entries(vars)) s = s.replace(`{${k}}`, String(v));
      return s;
    },
    [lang]
  );
  const value = useMemo(() => ({ lang, setLang, t }), [lang, setLang, t]);
  return <LangCtx.Provider value={value}>{children}</LangCtx.Provider>;
}

export const useLang = () => useContext(LangCtx);
export const useT = () => useContext(LangCtx).t;
