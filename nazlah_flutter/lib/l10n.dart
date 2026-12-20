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

  String rating(double v) => ar ? v.toStringAsFixed(1).replaceAll('.', '٫') : v.toStringAsFixed(1);

  String ratingsCount(int n) {
    if (!ar) return n == 1 ? '1 rating' : '$n ratings';
    if (n == 1) return 'تقييم واحد';
    if (n == 2) return 'تقييمان';
    if (n <= 10) return '$n تقييمات';
    return '$n تقييم';
  }

  String starsLabel(int n) => ar ? (n == 1 ? 'نجمة واحدة' : n == 2 ? 'نجمتان' : '$n نجوم') : (n == 1 ? '1 star' : '$n stars');

  String category(PlaceCategory c) => this('cat.${c.key}');

  static const _monthsAr = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
  static const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// "Verified · 16 Sep 2026" — when the exit was last checked on site.
  String verifiedOn(DateTime d) => ar
      ? 'آخر تحقق ${d.day} ${_monthsAr[d.month - 1]} ${d.year}'
      : 'Last checked ${d.day} ${_monthsEn[d.month - 1]} ${d.year}';
  String categoryPlural(PlaceCategory c) => this('cats.${c.key}');

  String savedTitle(SavedLocation l) => switch (l.kind) {
        SavedKind.home => this('saved.home'),
        SavedKind.work => this('saved.work'),
        SavedKind.custom => l.name.trim().isEmpty ? this('saved.custom') : l.name.trim(),
      };

  String tag(String t) => this('tag.$t');

  static const _ar = <String, String>{
    'loc.title': 'فعّل الموقع عشان نخطط رحلتك',
    'loc.offBody': 'خدمات الموقع مقفلة في جوالك. فعّلها من الإعدادات ونرجع لك مباشرة بأقرب محطة وخطّة الرحلة من مكانك.',
    'loc.deniedBody': 'نحتاج موقعك لنعرف أقرب محطة لك ونمشي معك خطوة بخطوة. موقعك يبقى على جهازك.',
    'loc.blockedBody': 'سبق ورفضت إذن الموقع. افتح إعدادات دليل وفعّل «الموقع» ثم ارجع هنا.',
    'loc.openSettings': 'افتح إعدادات الموقع',
    'loc.openAppSettings': 'افتح إعدادات دليل',
    'loc.allow': 'اسمح بالموقع',
    'loc.notNow': 'ليس الآن',
    'trip.left': 'باقي',
    'onb.skip': 'تخطّي',
    'onb.next': 'التالي',
    'onb.allow': 'فعّل الموقع وابدأ',
    'onb.later': 'لاحقاً',
    'onb.1.title': 'دليلك من المحطة لوجهتك',
    'onb.1.body': 'دليل يربط مترو الرياض بالأماكن حوله: وين تنزل، ومن أي مخرج تطلع، وكم تمشي.',
    'onb.2.title': 'أقرب محطة لك',
    'onb.2.body': 'تشوف أقرب محطة واتجاهات القطارات منها أول ما تفتح التطبيق.',
    'onb.3.title': 'المخرج الصح والمشي',
    'onb.3.body': 'لكل مكان نقول لك أنسب مخرج وكم دقيقة مشي من المحطة.',
    'onb.4.title': 'رحلتك خطوة بخطوة',
    'onb.4.body': 'خطّط من مكانك، وخلّ دليل يمشي معك: يعرف وين وصلت وينقلك للخطوة اللي بعدها.',
    'onb.sampleStation': 'بنك البلاد',
    'onb.minWalk': 'دقائق مشي',
    'onb.step1': 'امشِ إلى المحطة',
    'onb.step2': 'اركب الأزرق',
    'onb.step3': 'حوّل للأصفر',
    'onb.step4': 'امشِ لوجهتك',
    'rate.prompt': 'قيّم المكان',
    'rate.yours': 'تقييمك',
    'rate.none': 'ما فيه تقييمات بعد — كن أول من يقيّم',
    'rate.thanks': 'شكراً، انحفظ تقييمك',
    'rate.failed': 'ما قدرنا نحفظ التقييم. تأكد من الاتصال.',
    'sort.nearest': 'الأقرب',
    'sort.topRated': 'الأعلى تقييماً',
    'widget.nearest': 'أقرب محطة',
    'widget.discover': 'اكتشف',
    'widget.top': 'الأعلى تقييماً',
    'widget.topEmpty': 'ما فيه تقييمات بعد',
    'widget.topEmptySub': 'قيّم مطعمك المفضل من دليل',
    'brand': 'دليل',
    'tagline': 'انزل المحطة، واتبع دليلك',
    'tab.home': 'الرئيسية',
    'tab.map': 'الخريطة',
    'tab.saved': 'رحلاتي',
    'tab.account': 'الحساب',
    'search.hint': 'وين رايح؟',
    'search.stations': 'محطات',
    'search.places': 'أماكن',
    'search.empty': 'ما لقينا شي بهالاسم. النسخة التجريبية تغطي المسار الأزرق والأحمر فقط.',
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
    'report.button': 'بلّغ عن خطأ',
    'report.station': 'محطة',
    'report.place': 'مكان',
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
    'privacy.bodyWeb':
        'موقعك يُستخدم في متصفحك فقط لمعرفة أقرب محطة، وما يُرسل لأي خادم. الأماكن والمواقع اللي تحفظها تنحفظ في متصفحك. نجمع إحصائيات استخدام عامة عبر Google Analytics (الصفحات المفتوحة، المحطات والأماكن اللي تفتحها، وكلمات البحث) عشان نحسّن دليل، بدون اسمك أو موقعك.',
    'privacy.body':
        'دليل ما يرسل بياناتك لأي خادم. موقعك يُستخدم على جهازك فقط لمعرفة أقرب محطة، والأماكن والمواقع اللي تحفظها تنحفظ في جوالك وتنحذف إذا حذفت التطبيق.',
    'sources.intro': 'بيانات المحطات والخطوط من البيانات المفتوحة للهيئة الملكية لمدينة الرياض. الأماكن من OpenStreetMap ومن اختيارات فريق دليل. أوقات المشي تقديرية. النسخة التجريبية تغطي المسار الأزرق والأحمر فقط، وإذا لقيت معلومة غلط استخدم «بلّغ عن خطأ».',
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
    'loc.title': 'Turn on location to plan your trip',
    'loc.offBody': 'Location services are off on your phone. Turn them on in Settings and we will plan from where you are.',
    'loc.deniedBody': 'We need your location to find your nearest station and guide you step by step. It stays on your phone.',
    'loc.blockedBody': 'Location permission was refused before. Open Dalil settings, allow Location, then come back.',
    'loc.openSettings': 'Open location settings',
    'loc.openAppSettings': 'Open Dalil settings',
    'loc.allow': 'Allow location',
    'loc.notNow': 'Not now',
    'trip.left': 'Left',
    'onb.skip': 'Skip',
    'onb.next': 'Next',
    'onb.allow': 'Turn on location and start',
    'onb.later': 'Later',
    'onb.1.title': 'From the station to your place',
    'onb.1.body': 'Dalil links Riyadh Metro to the places around it: where to get off, which exit to take, and how far to walk.',
    'onb.2.title': 'Your nearest station',
    'onb.2.body': 'See your nearest station and the trains leaving it the moment you open the app.',
    'onb.3.title': 'The right exit, the real walk',
    'onb.3.body': 'For every place we tell you the best exit and the minutes on foot from the station.',
    'onb.4.title': 'Your trip, step by step',
    'onb.4.body': 'Plan from where you are and Dalil walks with you: it knows where you are and moves to the next step.',
    'onb.sampleStation': 'Bank Albilad',
    'onb.minWalk': 'minutes on foot',
    'onb.step1': 'Walk to the station',
    'onb.step2': 'Ride the Blue line',
    'onb.step3': 'Change to Yellow',
    'onb.step4': 'Walk to your place',
    'rate.prompt': 'Rate this place',
    'rate.yours': 'Your rating',
    'rate.none': 'No ratings yet — be the first',
    'rate.thanks': 'Thanks, your rating is saved',
    'rate.failed': 'Couldn\'t save your rating. Check your connection.',
    'sort.nearest': 'Nearest',
    'sort.topRated': 'Top rated',
    'widget.nearest': 'Nearest station',
    'widget.discover': 'Discover',
    'widget.top': 'Top rated',
    'widget.topEmpty': 'No ratings yet',
    'widget.topEmptySub': 'Rate your favourite spot in Dalil',
    'brand': 'Dalil',
    'tagline': 'Get off, follow your guide',
    'tab.home': 'Home',
    'tab.map': 'Map',
    'tab.saved': 'Trips',
    'tab.account': 'Account',
    'search.hint': 'Where to?',
    'search.stations': 'Stations',
    'search.places': 'Places',
    'search.empty': 'Nothing found with that name. This beta covers the Blue and Red lines only.',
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
    'report.button': 'Report a mistake',
    'report.station': 'Station',
    'report.place': 'Place',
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
    'privacy.bodyWeb':
        'Your location is used in your browser only to find the nearest station and is never sent to a server. Places you save stay in your browser. We collect general usage statistics with Google Analytics (pages opened, stations and places viewed, search terms) to improve Dalil, without your name or location.',
    'privacy.body':
        'Dalil sends none of your data to a server. Your location is used on your phone only to find the nearest station, and the places you save stay on your phone and are removed if you delete the app.',
    'sources.intro': 'Stations and lines come from the Royal Commission for Riyadh City open data. Places come from OpenStreetMap and Dalil editors. Walking times are estimates. This beta covers the Blue and Red lines only; if something is wrong, use "Report a mistake".',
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
