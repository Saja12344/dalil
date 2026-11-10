import 'package:flutter/widgets.dart';

import 'data/models.dart';
import 'data/store.dart';

/// All UI copy. Arabic first.
class T {
  T(this.ar);
  final bool ar;

  static T of(BuildContext context) => T(AppScope.of(context).isAr);

  String call(String key) => (ar ? _ar : _en)[key] ?? _ar[key] ?? key;

  // ---- formatted values ----
  String min(int m) => ar ? '$m د' : '$m min';
  String distance(int meters) {
    if (meters >= 1000) {
      final km = (meters / 1000).toStringAsFixed(1);
      return ar ? '${km.replaceAll('.', '٫')} كم' : '$km km';
    }
    return ar ? '$meters م' : '$meters m';
  }

  String walk(int m, int meters) => ar ? '${min(m)} مشي · ${distance(meters)}' : '${min(m)} walk · ${distance(meters)}';
  String toward(String name) => ar ? 'باتجاه $name' : 'Toward $name';
  String exit(String n) => ar ? 'مخرج $n' : 'Exit $n';
  String walkUpTo(int m) => ar ? 'حتى ${min(m)}' : '≤ ${min(m)}';
  String nearStation(String name) => ar ? 'قرب $name' : 'Near $name';

  String stops(int n) {
    if (!ar) return n == 1 ? '1 stop' : '$n stops';
    if (n == 1) return 'محطة واحدة';
    if (n == 2) return 'محطتان';
    if (n <= 10) return '$n محطات';
    return '$n محطة';
  }

  String results(int n) {
    if (!ar) return n == 1 ? '1 place' : '$n places';
    if (n == 0) return 'لا توجد أماكن';
    if (n == 1) return 'مكان واحد';
    if (n == 2) return 'مكانان';
    if (n <= 10) return '$n أماكن';
    return '$n مكان';
  }

  String category(PlaceCategory c) => this('cat.${c.key}');
  String categoryPlural(PlaceCategory c) => this('cats.${c.key}');

  String savedTitle(SavedLocation l) => switch (l.kind) {
        SavedKind.home => this('saved.home'),
        SavedKind.work => this('saved.work'),
        SavedKind.custom => l.name.trim().isEmpty ? this('saved.custom') : l.name.trim(),
      };

  String tag(String t) => this('tag.$t');

  static const _ar = <String, String>{
    'brand': 'دليل',
    'tagline': 'انزل المحطة، واتبع دليلك',
    'tab.home': 'الرئيسية',
    'tab.map': 'الخريطة',
    'tab.saved': 'رحلاتي',
    'tab.account': 'الحساب',
    'search.hint': 'وين رايح؟',
    'search.stations': 'محطات',
    'search.places': 'أماكن',
    'search.empty': 'ما لقينا شي بهالاسم.',
    'search.start': 'اكتب اسم مكان أو محطة',
    'home.nearest': 'أقرب محطة لك',
    'home.approximate': 'موقع تقريبي — فعّل الموقع لدقة أكثر',
    'home.enableLocation': 'فعّل الموقع',
    'home.trains': 'القطارات من هنا',
    'home.browse': 'تصفّح',
    'home.nearby': 'قريب من المحطة',
    'home.seeAll': 'الكل',
    'home.empty': 'ما عندنا أماكن موثّقة حول هالمحطة بعد.',
    'common.details': 'التفاصيل',
    'common.save': 'حفظ',
    'common.cancel': 'إلغاء',
    'common.delete': 'حذف',
    'common.done': 'تم',
    'saved.home': 'المنزل',
    'saved.work': 'العمل',
    'saved.custom': 'مكان محفوظ',
    'saved.addHome': 'أضف المنزل',
    'saved.addWork': 'أضف العمل',
    'saved.add': 'أضف مكان',
    'saved.title': 'رحلاتي',
    'saved.locations': 'مواقعي',
    'saved.places': 'أماكن حفظتها',
    'saved.placesEmpty': 'احفظ مكان من صفحته ويطلع هنا.',
    'saved.removed': 'انحذف من رحلاتي',
    'saved.nearest': 'أقرب محطة',
    'map.pickTitle.home': 'حدّد موقع المنزل',
    'map.pickTitle.work': 'حدّد موقع العمل',
    'map.pickTitle.custom': 'حدّد المكان',
    'map.pickHint': 'حرّك الخريطة لين يصير الدبوس على المكان',
    'map.saveHere': 'احفظ هنا',
    'map.nameHint': 'اسم المكان (اختياري)',
    'map.nearestHere': 'أقرب محطة لهالنقطة',
    'map.locate': 'موقعي',
    'map.allLines': 'كل الخطوط',
    'map.station': 'المحطة',
    'station.directions': 'الاتجاهات',
    'station.exits': 'المخارج',
    'station.nearby': 'بالقرب',
    'station.interchange': 'محطة تحويل',
    'station.exitsEmpty': 'مخارج هالمحطة ما توثّقت بعد.',
    'station.exitVerified': 'موثّق',
    'station.exitPending': 'غير موثّق',
    'station.hoursNote': 'أوقات التشغيل تتغيّر في الجمعة ورمضان والأعياد.',
    'place.station': 'المحطة',
    'place.walk': 'المشي',
    'place.distance': 'المسافة',
    'place.insideStation': 'داخل المحطة',
    'place.useExit': 'اطلع من',
    'place.plan': 'خطّط الرحلة',
    'place.openMaps': 'افتح في الخرائط',
    'place.save': 'احفظ',
    'place.saved': 'محفوظ',
    'place.curated': 'اختيار دليل',
    'trip.title': 'خطّة الرحلة',
    'trip.you': 'موقعك',
    'trip.board': 'اركب القطار',
    'trip.change': 'حوّل هنا',
    'trip.alight': 'انزل هنا',
    'trip.arrive': 'وصلت',
    'trip.start': 'ابدأ الرحلة',
    'trip.total': 'الرحلة',
    'trip.changes0': 'بدون تحويل',
    'trip.changes1': 'تحويل واحد',
    'trip.changes2': 'تحويلتان',
    'trip.sameStation': 'وجهتك قريبة من نفس محطتك — امشِ مباشرة.',
    'trip.step': 'الخطوة',
    'trip.next': 'التالي',
    'trip.back': 'السابق',
    'trip.end': 'إنهاء',
    'trip.walkTo': 'امشِ إلى',
    'trip.rideTo': 'اركب حتى',
    'browse.sort': 'الترتيب',
    'browse.sort.walk': 'الأقرب مشياً',
    'browse.sort.me': 'الأقرب لي',
    'browse.empty': 'ما فيه أماكن بهالفلاتر. جرّب وقت مشي أطول.',
    'account.title': 'الحساب',
    'account.guest': 'دليلك محفوظ على جهازك',
    'account.guestSub': 'أماكنك ورحلاتك ما تطلع من جوالك.',
    'account.places': 'أماكني',
    'account.prefs': 'التفضيلات',
    'account.language': 'اللغة',
    'account.about': 'عن دليل',
    'account.privacy': 'الخصوصية',
    'account.sources': 'مصادر البيانات',
    'account.made': 'صُنع لمترو الرياض',
    'privacy.body':
        'دليل ما يرسل بياناتك لأي خادم. موقعك يُستخدم على جهازك فقط لمعرفة أقرب محطة، والأماكن والمواقع اللي تحفظها تنحفظ في جوالك وتنحذف إذا حذفت التطبيق.',
    'sources.intro': 'بيانات المحطات والخطوط من البيانات المفتوحة للهيئة الملكية لمدينة الرياض. الأماكن من OpenStreetMap ومن اختيارات فريق دليل. أوقات المشي تقديرية.',
    'lang.ar': 'العربية',
    'lang.en': 'English',
    'cat.cafe': 'مقهى',
    'cat.restaurant': 'مطعم',
    'cat.dessert': 'حلويات',
    'cat.park': 'حديقة',
    'cat.pharmacy': 'صيدلية',
    'cat.health': 'صحة',
    'cat.grocery': 'بقالة',
    'cat.shopping': 'تسوّق',
    'cat.gym': 'نادي',
    'cats.cafe': 'مقاهي',
    'cats.restaurant': 'مطاعم',
    'cats.dessert': 'حلويات',
    'cats.park': 'حدائق',
    'cats.pharmacy': 'صيدليات',
    'cats.health': 'صحة',
    'cats.grocery': 'بقالات',
    'cats.shopping': 'تسوّق',
    'cats.gym': 'نوادي',
    'tag.workFriendly': 'مناسب للشغل',
    'tag.familyFriendly': 'عائلي',
    'tag.breakfast': 'فطور',
    'tag.outdoorSeating': 'جلسات خارجية',
    'tag.dessert': 'حلا',
    'tag.quiet': 'هادئ',
    'tag.sunsetView': 'إطلالة غروب',
    'tag.wheelchairAccessible': 'مهيأ للكراسي',
  };

  static const _en = <String, String>{
    'brand': 'Dalil',
    'tagline': 'Get off, follow your guide',
    'tab.home': 'Home',
    'tab.map': 'Map',
    'tab.saved': 'Trips',
    'tab.account': 'Account',
    'search.hint': 'Where to?',
    'search.stations': 'Stations',
    'search.places': 'Places',
    'search.empty': 'Nothing found with that name.',
    'search.start': 'Type a place or station',
    'home.nearest': 'Your nearest station',
    'home.approximate': 'Approximate location — turn on location for accuracy',
    'home.enableLocation': 'Turn on location',
    'home.trains': 'Trains from here',
    'home.browse': 'Browse',
    'home.nearby': 'Near the station',
    'home.seeAll': 'All',
    'home.empty': 'No verified places around this station yet.',
    'common.details': 'Details',
    'common.save': 'Save',
    'common.cancel': 'Cancel',
    'common.delete': 'Delete',
    'common.done': 'Done',
    'saved.home': 'Home',
    'saved.work': 'Work',
    'saved.custom': 'Saved place',
    'saved.addHome': 'Add home',
    'saved.addWork': 'Add work',
    'saved.add': 'Add place',
    'saved.title': 'Trips',
    'saved.locations': 'My locations',
    'saved.places': 'Saved places',
    'saved.placesEmpty': 'Save a place from its page and it shows up here.',
    'saved.removed': 'Removed from your trips',
    'saved.nearest': 'Nearest station',
    'map.pickTitle.home': 'Set your home',
    'map.pickTitle.work': 'Set your work',
    'map.pickTitle.custom': 'Pick the place',
    'map.pickHint': 'Move the map until the pin sits on the spot',
    'map.saveHere': 'Save here',
    'map.nameHint': 'Place name (optional)',
    'map.nearestHere': 'Nearest station to this point',
    'map.locate': 'My location',
    'map.allLines': 'All lines',
    'map.station': 'Station',
    'station.directions': 'Directions',
    'station.exits': 'Exits',
    'station.nearby': 'Nearby',
    'station.interchange': 'Interchange',
    'station.exitsEmpty': 'Exits for this station are not documented yet.',
    'station.exitVerified': 'Verified',
    'station.exitPending': 'Unverified',
    'station.hoursNote': 'Operating hours change on Fridays, Ramadan and Eid.',
    'place.station': 'Station',
    'place.walk': 'Walk',
    'place.distance': 'Distance',
    'place.insideStation': 'Inside the station',
    'place.useExit': 'Use',
    'place.plan': 'Plan the trip',
    'place.openMaps': 'Open in Maps',
    'place.save': 'Save',
    'place.saved': 'Saved',
    'place.curated': 'Dalil pick',
    'trip.title': 'Trip plan',
    'trip.you': 'You',
    'trip.board': 'Board the train',
    'trip.change': 'Change here',
    'trip.alight': 'Get off here',
    'trip.arrive': 'Arrived',
    'trip.start': 'Start trip',
    'trip.total': 'Trip',
    'trip.changes0': 'No changes',
    'trip.changes1': '1 change',
    'trip.changes2': '2 changes',
    'trip.sameStation': 'Your destination is near your own station — just walk.',
    'trip.step': 'Step',
    'trip.next': 'Next',
    'trip.back': 'Back',
    'trip.end': 'Finish',
    'trip.walkTo': 'Walk to',
    'trip.rideTo': 'Ride to',
    'browse.sort': 'Sort',
    'browse.sort.walk': 'Shortest walk',
    'browse.sort.me': 'Nearest to me',
    'browse.empty': 'No places with these filters. Try a longer walk.',
    'account.title': 'Account',
    'account.guest': 'Your Dalil lives on your phone',
    'account.guestSub': 'Your places and trips never leave your device.',
    'account.places': 'My places',
    'account.prefs': 'Preferences',
    'account.language': 'Language',
    'account.about': 'About Dalil',
    'account.privacy': 'Privacy',
    'account.sources': 'Data sources',
    'account.made': 'Made for Riyadh Metro',
    'privacy.body':
        'Dalil sends none of your data to a server. Your location is used on your phone only to find the nearest station, and the places you save stay on your phone and are removed if you delete the app.',
    'sources.intro': 'Stations and lines come from the Royal Commission for Riyadh City open data. Places come from OpenStreetMap and Dalil editors. Walking times are estimates.',
    'lang.ar': 'العربية',
    'lang.en': 'English',
    'cat.cafe': 'Café',
    'cat.restaurant': 'Restaurant',
    'cat.dessert': 'Desserts',
    'cat.park': 'Park',
    'cat.pharmacy': 'Pharmacy',
    'cat.health': 'Health',
    'cat.grocery': 'Grocery',
    'cat.shopping': 'Shopping',
    'cat.gym': 'Gym',
    'cats.cafe': 'Cafés',
    'cats.restaurant': 'Restaurants',
    'cats.dessert': 'Desserts',
    'cats.park': 'Parks',
    'cats.pharmacy': 'Pharmacies',
    'cats.health': 'Health',
    'cats.grocery': 'Groceries',
    'cats.shopping': 'Shopping',
    'cats.gym': 'Gyms',
    'tag.workFriendly': 'Work-friendly',
    'tag.familyFriendly': 'Family',
    'tag.breakfast': 'Breakfast',
    'tag.outdoorSeating': 'Outdoor seating',
    'tag.dessert': 'Desserts',
    'tag.quiet': 'Quiet',
    'tag.sunsetView': 'Sunset view',
    'tag.wheelchairAccessible': 'Wheelchair access',
  };
}
