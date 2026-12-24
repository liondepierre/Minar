import '../utils/hijri_events.dart';
import '../utils/kerahat_times.dart';

class AppStrings {
  final String code;
  const AppStrings._(this.code);

  static const AppStrings en = AppStrings._('en');
  static const AppStrings tr = AppStrings._('tr');
  static const AppStrings da = AppStrings._('da');
  static const AppStrings de = AppStrings._('de');
  static const AppStrings ar = AppStrings._('ar');

  static AppStrings get(String code) {
    switch (code) {
      case 'tr':
        return tr;
      case 'da':
        return da;
      case 'de':
        return de;
      case 'ar':
        return ar;
      case 'en':
      default:
        return en;
    }
  }

  // Header & General
  String get settings => switch (code) {
        'tr' => 'Ayarlar',
        'da' => 'Indstillinger',
        'de' => 'Einstellungen',
        'ar' => 'الإعدادات',
        _ => 'Settings',
      };

  String get device => switch (code) {
        'tr' => 'Cihaz',
        'da' => 'Enhed',
        'de' => 'Gerät',
        'ar' => 'الجهاز',
        _ => 'Device',
      };

  String get deviceCaption => switch (code) {
        'tr' => 'Pil dostu • GPS yok',
        'da' => 'Batterisparende • Ingen GPS',
        'de' => 'Akkusparend • Kein GPS',
        'ar' => 'توفير البطارية • بدون GPS',
        _ => 'Battery-saver • No GPS',
      };

  String get networkIp => switch (code) {
        'tr' => 'Ağ IP',
        'da' => 'Netværks-IP',
        'de' => 'Netzwerk-IP',
        'ar' => 'عنوان IP',
        _ => 'Network IP',
      };

  String get zeroPermissions => switch (code) {
        'tr' => 'Sıfır izin',
        'da' => 'Nul tilladelser',
        'de' => 'Keine Berechtigungen',
        'ar' => 'بدون أذونات',
        _ => 'Zero permissions',
      };

  String get manualCity => switch (code) {
        'tr' => 'Manuel Şehir',
        'da' => 'Manuel by',
        'de' => 'Stadt manuell',
        'ar' => 'مدينة يدوية',
        _ => 'Manual City',
      };

  String get pickFromList => switch (code) {
        'tr' => 'Şehir ara',
        'da' => 'Søg efter enhver by',
        'de' => 'Beliebige Stadt suchen',
        'ar' => 'ابحث عن أي مدينة',
        _ => 'Search any city',
      };

  String get searchCityTitle => switch (code) {
        'tr' => 'Şehir Ara',
        'da' => 'Søg efter by',
        'de' => 'Stadt suchen',
        'ar' => 'البحث عن مدينة',
        _ => 'Search City',
      };

  String get searchCityHint => switch (code) {
        'tr' => 'Şehir, ilçe veya kasaba ara...',
        'da' => 'Søg efter by eller landsby...',
        'de' => 'Stadt oder Ort suchen...',
        'ar' => 'ابحث عن مدينة أو بلدة...',
        _ => 'Search city, town, or village...',
      };

  String get recentCities => switch (code) {
        'tr' => 'SON ARANANLAR',
        'da' => 'SENESTE BYER',
        'de' => 'ZULETZT GEWÄHLT',
        'ar' => 'المدن الأخيرة',
        _ => 'RECENT CITIES',
      };

  String get popularCities => switch (code) {
        'tr' => 'POPÜLER ŞEHİRLER',
        'da' => 'POPULÆRE BYER',
        'de' => 'BELIEBTE STÄDTE',
        'ar' => 'المدن الشائعة',
        _ => 'POPULAR CITIES',
      };

  String get changeCity => switch (code) {
        'tr' => 'Değiştir',
        'da' => 'Skift',
        'de' => 'Ändern',
        'ar' => 'تغيير',
        _ => 'Change',
      };

  String get searchOrChangeCity => switch (code) {
        'tr' => 'Şehir Ara / Değiştir',
        'da' => 'Søg / Skift by',
        'de' => 'Stadt suchen / ändern',
        'ar' => 'بحث / تغيير المدينة',
        _ => 'Search / Change City',
      };

  String get verifiedLocation => switch (code) {
        'tr' => 'Doğrulanmış konum',
        'da' => 'Bekræftet placering',
        'de' => 'Bestätigter Ort',
        'ar' => 'موقع موثق',
        _ => 'Verified location',
      };

  String get typeMoreHint => switch (code) {
        'tr' => 'Aramak için en az 2 harf yazın',
        'da' => 'Skriv mindst 2 bogstaver for at søge',
        'de' => 'Mindestens 2 Buchstaben eingeben',
        'ar' => 'اكتب حرفين على الأقل للبحث',
        _ => 'Type at least 2 letters to search',
      };

  String noCitiesFound(String query) => switch (code) {
        'tr' =>
          "'$query' için şehir bulunamadı. Yazımı kontrol edin veya yakındaki büyük bir şehri deneyin.",
        'da' =>
          "Ingen byer fundet for '$query'. Tjek stavningen eller prøv en større by i nærheden.",
        'de' =>
          "Keine Städte für '$query' gefunden. Schreibweise prüfen oder größere Stadt in der Nähe suchen.",
        'ar' =>
          "لم يتم العثور على مدن لـ '$query'. تحقق من الإملاء أو جرّب مدينة أكبر قريبة.",
        _ =>
          "No cities found for '$query'. Check spelling or try a nearby larger city.",
      };

  String get citySearchError => switch (code) {
        'tr' =>
          'Şehir arama servisine ulaşılamadı. Bağlantınızı kontrol edip tekrar deneyin veya aşağıdan seçin.',
        'da' =>
          'Kunne ikke nå bysøgningen. Tjek forbindelsen og prøv igen, eller vælg en by nedenfor.',
        'de' =>
          'Stadtsuche nicht erreichbar. Verbindung prüfen und erneut versuchen oder unten wählen.',
        'ar' =>
          'تعذر الاتصال بخدمة البحث عن المدن. تحقق من الاتصال وحاول مجددًا أو اختر من القائمة أدناه.',
        _ =>
          "Couldn't reach city search. Check your connection and retry, or pick a city below.",
      };

  String get retry => switch (code) {
        'tr' => 'Tekrar dene',
        'da' => 'Prøv igen',
        'de' => 'Erneut versuchen',
        'ar' => 'إعادة المحاولة',
        _ => 'Retry',
      };

  String cityLoadFailed(String city) => switch (code) {
        'tr' => "'$city' için namaz vakitleri yüklenemedi. Önceki konum korundu.",
        'da' =>
          "Kunne ikke hente bedetider for '$city'. Din tidligere placering er beholdt.",
        'de' =>
          "Gebetszeiten für '$city' konnten nicht geladen werden. Vorheriger Ort beibehalten.",
        'ar' => "تعذر تحميل مواقيت الصلاة لـ '$city'. تم الاحتفاظ بالموقع السابق.",
        _ =>
          "Could not load prayer times for '$city'. Your previous location was kept.",
      };

  String get selectVerifiedCityFirst => switch (code) {
        'tr' => 'Devam etmek için sonuçlardan bir şehir arayıp seçin.',
        'da' => 'Søg og vælg en by fra resultaterne for at fortsætte.',
        'de' => 'Bitte suche und wähle eine Stadt aus den Ergebnissen.',
        'ar' => 'ابحث واختر مدينة من النتائج للمتابعة.',
        _ => 'Search and pick a city from the results to continue.',
      };

  String get selectCountry => switch (code) {
        'tr' => 'Ülke Seçin',
        'da' => 'Vælg land',
        'de' => 'Land wählen',
        'ar' => 'اختر الدولة',
        _ => 'Select Country',
      };

  String get selectCity => switch (code) {
        'tr' => 'Şehir Seçin',
        'da' => 'Vælg by',
        'de' => 'Stadt wählen',
        'ar' => 'اختر المدينة',
        _ => 'Select City',
      };

  String get customCityName => switch (code) {
        'tr' => 'Özel Şehir Adı',
        'da' => 'Brugerdefineret bynavn',
        'de' => 'Eigener Stadtname',
        'ar' => 'اسم المدينة',
        _ => 'Custom City Name',
      };

  String get customCountryName => switch (code) {
        'tr' => 'Özel Ülke Adı',
        'da' => 'Brugerdefineret landenavn',
        'de' => 'Eigener Ländername',
        'ar' => 'اسم الدولة',
        _ => 'Custom Country Name',
      };

  String get applyLocation => switch (code) {
        'tr' => 'Konumu Uygula',
        'da' => 'Anvend lokation',
        'de' => 'Standort anwenden',
        'ar' => 'تطبيق الموقع',
        _ => 'Apply Location',
      };

  String get calculationMethod => switch (code) {
        'tr' => 'HESAPLAMA YÖNTEMİ',
        'da' => 'BEREGNINGSMETODE',
        'de' => 'BERECHNUNGSMETHODE',
        'ar' => 'طريقة الحساب',
        _ => 'CALCULATION METHOD',
      };

  String get language => switch (code) {
        'tr' => 'Uygulama Dili',
        'da' => 'App-sprog',
        'de' => 'App-Sprache',
        'ar' => 'لغة التطبيق',
        _ => 'App Language',
      };

  String get turkishPrayerNames => switch (code) {
        'tr' => 'Türkçe Vakit İsimleri',
        'da' => 'Tyrkiske bønnenavne',
        'de' => 'Türkische Gebetsnamen',
        'ar' => 'أسماء الصلوات التركية',
        _ => 'Turkish Prayer Names',
      };

  String get zoomEnhancedMode => switch (code) {
        'tr' => 'Gelişmiş Yakınlaştırma Modu',
        'da' => 'Forstørret tilstand',
        'de' => 'Erweiterter Zoom-Modus',
        'ar' => 'وضع التكبير المحسّن',
        _ => 'Zoom Enhanced Mode',
      };

  String get zoomEnhancedCaption => switch (code) {
        'tr' => 'Daha iyi okunabilirlik için büyük yazı ve sayılar',
        'da' => 'Stor tekst og tal for forbedret synlighed',
        'de' => 'Großer Text und Zahlen für bessere Lesbarkeit',
        'ar' => 'نصوص وأرقام كبيرة لرؤية أوضح',
        _ => 'Large text & numbers for enhanced visibility',
      };

  String get prayerNotifications => switch (code) {
        'tr' => 'Vakit Bildirimleri',
        'da' => 'Bønnenotifikationer',
        'de' => 'Gebetsbenachrichtigungen',
        'ar' => 'إشعارات الصلاة',
        _ => 'Prayer Notifications',
      };

  String get prayerNotificationsCaption => switch (code) {
        'tr' => 'Vakit girdiğinde sessiz hatırlatıcı banner',
        'da' => 'Diskret påmindelsesbanner ved bønnetider',
        'de' => 'Dezenter Hinweis zu Gebetszeiten',
        'ar' => 'شريط تذكير لطيف عند أوقات الصلاة',
        _ => 'Subtle reminder banner at prayer times',
      };

  String get pinnedShadeNotification => switch (code) {
        'tr' => 'Sabit Bildirim Paneli',
        'da' => 'Fastgjort notifikationspanel',
        'de' => 'Fixierte Benachrichtigung',
        'ar' => 'إشعار ثابت في شريط الإشعارات',
        _ => 'Pinned Shade Notification',
      };

  String get pinnedShadeCaption => switch (code) {
        'tr' => 'Bildirim panelinde sürekli vakitler • %0 arka plan pili',
        'da' => 'Faste bønnetider i notifikationer • 0% baggrundsbatteri',
        'de' => 'Dauerhafte Gebetszeiten in der Leiste • 0% Hintergrundakku',
        'ar' => 'أوقات الصلاة الدائمة في الإشعارات • 0% استهلاك بطارية',
        _ => 'Persistent prayer times in shade • 0% background battery',
      };

  String get appearanceTheme => switch (code) {
        'tr' => 'GÖRÜNÜM VE TEMA',
        'da' => 'UDSEENDE & TEMA',
        'de' => 'ERSCHEINUNGSBILD & THEMA',
        'ar' => 'المظهر والسمة',
        _ => 'APPEARANCE & THEME',
      };

  String get widgetSectionStyle => switch (code) {
        'tr' => 'STİL',
        'da' => 'STIL',
        'de' => 'STIL',
        'ar' => 'النمط',
        _ => 'STYLE',
      };

  String get widgetSectionShow => switch (code) {
        'tr' => 'BİLEŞENLERDE GÖSTER',
        'da' => 'VIS PÅ WIDGETS',
        'de' => 'AUF WIDGETS ANZEIGEN',
        'ar' => 'إظهار في الأدوات',
        _ => 'SHOW ON WIDGETS',
      };

  String get appThemePalette => switch (code) {
        'tr' => 'Uygulama Teması',
        'da' => 'App-temapalet',
        'de' => 'App-Farbpalette',
        'ar' => 'لوحة ألوان التطبيق',
        _ => 'App Theme Palette',
      };

  String get appAccentColor => switch (code) {
        'tr' => 'Uygulama Vurgu Rengi',
        'da' => 'App-accentfarve',
        'de' => 'App-Akzentfarbe',
        'ar' => 'لون تمييز التطبيق',
        _ => 'App Accent Color',
      };

  String get compact => switch (code) {
        'tr' => 'Kompakt (%90)',
        'da' => 'Kompakt (90%)',
        'de' => 'Kompakt (90%)',
        'ar' => 'مضغوط (90%)',
        _ => 'Compact (90%)',
      };

  String get standard => switch (code) {
        'tr' => 'Standart (%100)',
        'da' => 'Standard (100%)',
        'de' => 'Standard (100%)',
        'ar' => 'قياسي (100%)',
        _ => 'Standard (100%)',
      };

  String get defaultZoom => switch (code) {
        'tr' => 'Varsayılan (+%8)',
        'da' => 'Standard (+8%)',
        'de' => 'Standard (+8%)',
        'ar' => 'افتراضي (+8%)',
        _ => 'Default (+8%)',
      };

  String get medium => switch (code) {
        'tr' => 'Orta (+%16)',
        'da' => 'Mellem (+16%)',
        'de' => 'Mittel (+16%)',
        'ar' => 'متوسط (+16%)',
        _ => 'Medium (+16%)',
      };

  String get large => switch (code) {
        'tr' => 'Büyük (+%24)',
        'da' => 'Stor (+24%)',
        'de' => 'Groß (+24%)',
        'ar' => 'كبير (+24%)',
        _ => 'Large (+24%)',
      };

  String get xlarge => switch (code) {
        'tr' => 'Çok Büyük (+%32)',
        'da' => 'Ekstra stor (+32%)',
        'de' => 'Sehr groß (+32%)',
        'ar' => 'كبير جداً (+32%)',
        _ => 'Extra Large (+32%)',
      };

  String get maxZoom => switch (code) {
        'tr' => 'Maksimum (+%40)',
        'da' => 'Maksimum (+40%)',
        'de' => 'Maximum (+40%)',
        'ar' => 'أقصى (+40%)',
        _ => 'Maximum (+40%)',
      };

  String get typography => switch (code) {
        'tr' => 'TİPOGRAFİ',
        'da' => 'TYPOGRAFI',
        'de' => 'TYPOGRAFIE',
        'ar' => 'الخطوط',
        _ => 'TYPOGRAPHY',
      };

  String get cacheAndStorage => switch (code) {
        'tr' => 'ÖNBELLEK VE DEPOLAMA',
        'da' => 'CACHE & LAGER',
        'de' => 'CACHE & SPEICHER',
        'ar' => 'التخزين المؤقت',
        _ => 'CACHE & STORAGE',
      };

  String get offlineSchedule => switch (code) {
        'tr' => 'Çevrimdışı Vakitler',
        'da' => 'Offline tidsplan',
        'de' => 'Offline-Zeitplan',
        'ar' => 'الجدول بدون إنترنت',
        _ => 'Offline Schedule',
      };

  String get offlineScheduleCaption => switch (code) {
        'tr' => 'İnternetsiz kullanım için yerel olarak saklanır',
        'da' => 'Gemt lokalt til brug uden netværk',
        'de' => 'Lokal gespeichert für Offline-Nutzung',
        'ar' => 'محفوظ محلياً للعمل بدون إنترنت',
        _ => 'Saved locally for zero-network use',
      };

  String get resync => switch (code) {
        'tr' => 'Yenile',
        'da' => 'Genindlæs',
        'de' => 'Neu laden',
        'ar' => 'إعادة مزامنة',
        _ => 'Re-sync',
      };

  String get aboutAndUpdates => switch (code) {
        'tr' => 'HAKKINDA VE GÜNCELLEMELER',
        'da' => 'OM & OPDATERINGER',
        'de' => 'ÜBER & UPDATES',
        'ar' => 'حول والتحديثات',
        _ => 'ABOUT & UPDATES',
      };

  String get minarPrayerTimes => switch (code) {
        'tr' => 'Minar Vakitler',
        'da' => 'Minar Bønnetider',
        'de' => 'Minar Gebetszeiten',
        'ar' => 'مواقيت الصلاة منار',
        _ => 'Minar Prayer Times',
      };

  String get checkForUpdates => switch (code) {
        'tr' => 'Güncellemeleri denetle',
        'da' => 'Søg efter opdateringer',
        'de' => 'Nach Updates suchen',
        'ar' => 'التحقق من التحديثات',
        _ => 'Check for updates',
      };

  String get checkingGithub => switch (code) {
        'tr' => 'GitHub denetleniyor...',
        'da' => 'Tjekker GitHub...',
        'de' => 'Prüfe GitHub...',
        'ar' => 'جاري فحص GitHub...',
        _ => 'Checking GitHub...',
      };

  String get upToDate => switch (code) {
        'tr' => 'Uygulama Güncel',
        'da' => 'Opdateret',
        'de' => 'Aktuell',
        'ar' => 'محدث',
        _ => 'Up to Date',
      };

  String get updateAvailable => switch (code) {
        'tr' => 'Güncelleme Mevcut',
        'da' => 'Opdatering tilgængelig',
        'de' => 'Update verfügbar',
        'ar' => 'تحديث متاح',
        _ => 'Update Available',
      };

  String updateAvailableMessage(String latest, String installed) =>
      switch (code) {
        'tr' => 'Minar v$latest mevcut (şu an v$installed).',
        'da' => 'Minar v$latest er tilgængelig (du har v$installed).',
        'de' => 'Minar v$latest ist verfügbar (installiert: v$installed).',
        'ar' => 'Minar v$latest متاح (لديك v$installed).',
        _ => 'Minar v$latest is available (you have v$installed).',
      };

  String upToDateMessage(String installed) => switch (code) {
        'tr' => 'Minar v$installed şu anda en güncel sürüm.',
        'da' => 'Minar v$installed er den seneste udgave.',
        'de' => 'Minar v$installed ist die aktuelle Version.',
        'ar' => 'Minar v$installed هو الإصدار الأحدث حاليًا.',
        _ => 'Minar v$installed is currently the latest release.',
      };

  String get downloadComplete => switch (code) {
        'tr' => 'İndirme tamamlandı! Güncellemeye hazır.',
        'da' => 'Download fuldført! Klar til opdatering.',
        'de' => 'Download abgeschlossen! Bereit zum Aktualisieren.',
        'ar' => 'اكتمل التنزيل! جاهز للتحديث.',
        _ => 'Download complete! Ready to update.',
      };

  String get installPermissionNeeded => switch (code) {
        'tr' =>
          'Minar için bilinmeyen uygulama yükleme iznini açın, ardından Güncelle’yi seçin.',
        'da' =>
          'Tillad installation af ukendte apps for Minar, og tryk derefter på Opdater nu.',
        'de' =>
          'Erlauben Sie Minar die Installation unbekannter Apps und tippen Sie dann auf Jetzt aktualisieren.',
        'ar' =>
          'اسمح بتثبيت التطبيقات غير المعروفة لـ Minar، ثم اضغط تثبيت التحديث.',
        _ =>
          'Allow installation from unknown apps for Minar, then tap Update Now.',
      };

  String installError(String error) => switch (code) {
        'tr' => 'Yükleme hatası: $error',
        'da' => 'Installationsfejl: $error',
        'de' => 'Installationsfehler: $error',
        'ar' => 'خطأ في التثبيت: $error',
        _ => 'Install error: $error',
      };

  String get downloadError => switch (code) {
        'tr' =>
          'Uygulama içi indirme hatası. GitHub üzerinden devam edebilirsiniz.',
        'da' => 'Downloadfejl i appen. Du kan fortsat åbne GitHub.',
        'de' => 'Fehler beim Download in der App. GitHub bleibt verfügbar.',
        'ar' =>
          'حدث خطأ أثناء التنزيل داخل التطبيق. يمكنك فتح GitHub بدلاً من ذلك.',
        _ => 'In-app download error. You can still open GitHub.',
      };

  String get couldNotReachGithub => switch (code) {
        'tr' => 'GitHub’a ulaşılamadı. İnternet bağlantınızı kontrol edin.',
        'da' => 'Kunne ikke nå GitHub. Kontrollér din internetforbindelse.',
        'de' =>
          'GitHub konnte nicht erreicht werden. Prüfen Sie Ihre Internetverbindung.',
        'ar' => 'تعذر الوصول إلى GitHub. تحقق من اتصال الإنترنت.',
        _ => 'Could not reach GitHub. Check your internet connection.',
      };

  String get downloadApk => switch (code) {
        'tr' => 'Güncellemeyi İndir',
        'da' => 'Hent opdatering',
        'de' => 'Update herunterladen',
        'ar' => 'تحميل التحديث',
        _ => 'Download Update',
      };

  String get downloadingUpdate => switch (code) {
        'tr' => 'İndiriliyor...',
        'da' => 'Henter opdatering...',
        'de' => 'Update wird heruntergeladen...',
        'ar' => 'جاري تحميل التحديث...',
        _ => 'Downloading...',
      };

  String get installUpdate => switch (code) {
        'tr' => 'Şimdi Güncelle',
        'da' => 'Opdater nu',
        'de' => 'Jetzt aktualisieren',
        'ar' => 'تثبيت التحديث',
        _ => 'Update Now',
      };

  String get later => switch (code) {
        'tr' => 'Daha sonra',
        'da' => 'Senere',
        'de' => 'Später',
        'ar' => 'لاحقاً',
        _ => 'Later',
      };

  String get ok => switch (code) {
        'tr' => 'Tamam',
        'da' => 'OK',
        'de' => 'OK',
        'ar' => 'موافق',
        _ => 'OK',
      };

  // Home Screen
  String get nextPrayer => switch (code) {
        'tr' => 'SONRAKİ VAKİT',
        'da' => 'NÆSTE BØN',
        'de' => 'NÄCHSTES GEBET',
        'ar' => 'الصلاة القادمة',
        _ => 'NEXT PRAYER',
      };

  String get tomorrowFajr => switch (code) {
        'tr' => 'YARINKİ İMSAK',
        'da' => 'I MORGEN FAJR',
        'de' => 'MORGEN FAJR',
        'ar' => 'فجر الغد',
        _ => 'TOMORROW FAJR',
      };

  String get remaining => switch (code) {
        'tr' => 'kaldı',
        'da' => 'tilbage',
        'de' => 'verbleibend',
        'ar' => 'متبقي',
        _ => 'remaining',
      };

  String get todaySchedule => switch (code) {
        'tr' => 'BUGÜNKÜ VAKİTLER',
        'da' => 'DAGENS TIDER',
        'de' => 'HEUTIGER PLAN',
        'ar' => 'جدول اليوم',
        _ => "TODAY'S SCHEDULE",
      };

  String get tomorrowSchedule => switch (code) {
        'tr' => 'YARINKİ VAKİTLER',
        'da' => 'I MORGENS TIDER',
        'de' => 'MORGIGER PLAN',
        'ar' => 'جدول الغد',
        _ => "TOMORROW'S SCHEDULE",
      };

  String get swipeDays => switch (code) {
        'tr' => 'Günleri kaydır',
        'da' => 'Stryg dage',
        'de' => 'Tage wischen',
        'ar' => 'اسحب الأيام',
        _ => 'Swipe days',
      };

  String get today => switch (code) {
        'tr' => 'Bugün',
        'da' => 'I dag',
        'de' => 'Heute',
        'ar' => 'اليوم',
        _ => 'Today',
      };

  String get tomorrow => switch (code) {
        'tr' => 'Yarın',
        'da' => 'I morgen',
        'de' => 'Morgen',
        'ar' => 'غداً',
        _ => 'Tomorrow',
      };

  String get updatingPrayerTimes => switch (code) {
        'tr' => 'Vakitler güncelleniyor...',
        'da' => 'Opdaterer bønnetider...',
        'de' => 'Gebetszeiten werden aktualisiert...',
        'ar' => 'جاري تحديث مواقيت الصلاة...',
        _ => 'Updating prayer times...',
      };

  String get sendTestNotification => switch (code) {
        'tr' => 'Test Bildirimi Gönder',
        'da' => 'Send testnotifikation',
        'de' => 'Testbenachrichtigung senden',
        'ar' => 'إرسال إشعار تجريبي',
        _ => 'Send Test Notification',
      };

  String get testNotificationSent => switch (code) {
        'tr' => 'Test bildirimi gönderildi',
        'da' => 'Testnotifikation sendt',
        'de' => 'Testbenachrichtigung gesendet',
        'ar' => 'تم إرسال إشعار الاختبار',
        _ => 'Test notification sent',
      };

  String get day => switch (code) {
        'tr' => 'Gün',
        'da' => 'Dag',
        'de' => 'Tag',
        'ar' => 'يوم',
        _ => 'Day',
      };

  String get synced => switch (code) {
        'tr' => 'Eşitlendi!',
        'da' => 'Synkroniseret!',
        'de' => 'Synchronisiert!',
        'ar' => 'تمت المزامنة!',
        _ => 'Synced!',
      };

  String get downloadCompleteReady => switch (code) {
        'tr' => 'İndirme tamamlandı! Güncellemeye hazır.',
        'da' => 'Download fuldført! Klar til opdatering.',
        'de' => 'Download abgeschlossen! Bereit zum Aktualisieren.',
        'ar' => 'اكتمل التنزيل! جاهز للتحديث.',
        _ => 'Download complete! Ready to update.',
      };

  String get apply => switch (code) {
        'tr' => 'Uygula',
        'da' => 'Anvend',
        'de' => 'Anwenden',
        'ar' => 'تطبيق',
        _ => 'Apply',
      };

  String get applyCustomLocation => switch (code) {
        'tr' => 'Özel Konumu Uygula',
        'da' => 'Anvend brugerdefineret placering',
        'de' => 'Benutzerdefinierten Standort anwenden',
        'ar' => 'تطبيق الموقع المخصص',
        _ => 'Apply Custom Location',
      };

  String get updateCheckFailed => switch (code) {
        'tr' => 'Güncelleme Kontrolü Başarısız',
        'da' => 'Opdateringstjek mislykkedes',
        'de' => 'Update-Prüfung fehlgeschlagen',
        'ar' => 'فشل التحقق من التحديث',
        _ => 'Update Check Failed',
      };

  String get openGithub => switch (code) {
        'tr' => 'GitHub\'ı Aç',
        'da' => 'Åbn GitHub',
        'de' => 'GitHub öffnen',
        'ar' => 'فتح GitHub',
        _ => 'Open GitHub',
      };

  String get dismiss => switch (code) {
        'tr' => 'Kapat',
        'da' => 'Luk',
        'de' => 'Schließen',
        'ar' => 'إغلاق',
        _ => 'Dismiss',
      };

  String get noPrayerTimesAvailable => switch (code) {
        'tr' => 'Namaz vakitleri bulunamadı.',
        'da' => 'Ingen bedetider tilgængelige.',
        'de' => 'Keine Gebetszeiten verfügbar.',
        'ar' => 'لا توجد أوقات صلاة متاحة.',
        _ => 'No prayer times available.',
      };

  String get hourUnit => switch (code) {
        'tr' => ' sa',
        'da' => 't',
        'de' => ' Std',
        'ar' => ' س',
        _ => 'h',
      };

  String get minUnit => switch (code) {
        'tr' => ' dk',
        'da' => 'm',
        'de' => ' Min',
        'ar' => ' د',
        _ => 'm',
      };

  String get secUnit => switch (code) {
        'tr' => ' sn',
        'da' => 's',
        'de' => ' Sek',
        'ar' => ' ث',
        _ => 's',
      };

  String daySchedule(String label) => switch (code) {
        'tr' => '$label VAKİTLERİ',
        'da' => '$label TIDER',
        'de' => '$label PLAN',
        'ar' => 'جدول $label',
        _ => '$label SCHEDULE',
      };

  String get nextPrayerTitle => switch (code) {
        'tr' => 'Sonraki vakit',
        'da' => 'Næste bøn',
        'de' => 'Nächstes Gebet',
        'ar' => 'الصلاة القادمة',
        _ => 'Next prayer',
      };

  String get todaysPrayers => switch (code) {
        'tr' => 'Bugünün vakitleri',
        'da' => 'Dagens bønner',
        'de' => 'Heutige Gebete',
        'ar' => 'صلوات اليوم',
        _ => "Today's prayers",
      };

  String inDuration(String duration) => switch (code) {
        'tr' => '$duration kaldı',
        'da' => 'om $duration',
        'de' => 'in $duration',
        'ar' => 'بعد $duration',
        _ => 'in $duration',
      };

  String get settingsLocation => switch (code) {
        'tr' => 'Konum ve vakitler',
        'da' => 'Placering og bønnetider',
        'de' => 'Standort und Gebetszeiten',
        'ar' => 'الموقع ومواقيت الصلاة',
        _ => 'Location & prayer times',
      };

  String get settingsNotifications => switch (code) {
        'tr' => 'Bildirimler',
        'da' => 'Notifikationer',
        'de' => 'Benachrichtigungen',
        'ar' => 'الإشعارات',
        _ => 'Notifications',
      };

  String get settingsWidgets => switch (code) {
        'tr' => 'Ana ekran bileşenleri',
        'da' => 'Hjemmeskærmswidgets',
        'de' => 'Startbildschirm-Widgets',
        'ar' => 'أدوات الشاشة الرئيسية',
        _ => 'Home screen widgets',
      };

  String get widgetStyle => switch (code) {
        'tr' => 'Bileşen stili',
        'da' => 'Widgetstil',
        'de' => 'Widget-Stil',
        'ar' => 'نمط الأدوات',
        _ => 'Widget style',
      };
  String get followAppTheme => switch (code) {
        'tr' => 'Uygulama temasını kullan',
        'da' => 'Følg appens tema',
        'de' => 'App-Design verwenden',
        'ar' => 'اتباع سمة التطبيق',
        _ => 'Follow app theme',
      };
  String get lightStyle => switch (code) {
        'tr' => 'Açık',
        'da' => 'Lys',
        'de' => 'Hell',
        'ar' => 'فاتح',
        _ => 'Light',
      };
  String get transparentStyle => switch (code) {
        'tr' => 'Şeffaf',
        'da' => 'Gennemsigtig',
        'de' => 'Transparent',
        'ar' => 'شفاف',
        _ => 'Transparent',
      };
  String get widgetHeader => switch (code) {
        'tr' => 'Konum ve tarih başlığını göster',
        'da' => 'Vis placering og dato',
        'de' => 'Standort und Datum anzeigen',
        'ar' => 'إظهار الموقع والتاريخ',
        _ => 'Show location and date',
      };
  String get widgetNavy => switch (code) {
        'tr' => 'Minar Lacivert',
        'da' => 'Minar marineblå',
        'de' => 'Minar Marineblau',
        'ar' => 'مينار كحلي',
        _ => 'Minar Navy',
      };
  String get widgetAmoled => switch (code) {
        'tr' => 'Saf AMOLED',
        'da' => 'Ren AMOLED',
        'de' => 'Reines AMOLED',
        'ar' => 'أسود AMOLED',
        _ => 'Pure AMOLED',
      };
  String get widgetGlass => switch (code) {
        'tr' => 'Buzlu cam',
        'da' => 'Matteret glas',
        'de' => 'Milchglas',
        'ar' => 'زجاج معتم',
        _ => 'Frosted glass',
      };
  String get widgetTransparent => switch (code) {
        'tr' => 'Tam Şeffaf',
        'da' => 'Gennemsigtig',
        'de' => 'Transparent',
        'ar' => 'شفاف بالكامل',
        _ => 'Transparent',
      };
  String get widgetDualLabels => switch (code) {
        'tr' => 'Türkçe ve İngilizce adları göster',
        'da' => 'Vis tyrkiske og engelske navne',
        'de' => 'Türkische und englische Namen anzeigen',
        'ar' => 'إظهار الأسماء التركية والإنجليزية',
        _ => 'Show Turkish and English names',
      };
  String get widgetArabic => switch (code) {
        'tr' => 'Arapça adları göster',
        'da' => 'Vis arabiske navne',
        'de' => 'Arabische Namen anzeigen',
        'ar' => 'إظهار الأسماء العربية',
        _ => 'Show Arabic names',
      };
  String get widgetHijri => switch (code) {
        'tr' => 'Hicri tarihi göster',
        'da' => 'Vis hijri-dato',
        'de' => 'Hidschri-Datum anzeigen',
        'ar' => 'إظهار التاريخ الهجري',
        _ => 'Show Hijri date',
      };
  String get widgetAfter => switch (code) {
        'tr' => 'Sonraki',
        'da' => 'Derefter',
        'de' => 'Danach',
        'ar' => 'بعدها',
        _ => 'After',
      };
  String get widgetRefresh => switch (code) {
        'tr' => 'Vakitleri güncellemek için Minar’ı açın',
        'da' => 'Åbn Minar for at opdatere bønnetider',
        'de' => 'Minar öffnen, um Gebetszeiten zu aktualisieren',
        'ar' => 'افتح مينار لتحديث مواقيت الصلاة',
        _ => 'Open Minar to update prayer times',
      };
  String get widgetTextSize => switch (code) {
        'tr' => 'Bileşen yazı boyutu',
        'da' => 'Widgettekststørrelse',
        'de' => 'Widget-Schriftgröße',
        'ar' => 'حجم خط الأدوات',
        _ => 'Widget text size',
      };
  String get widgetTypography => switch (code) {
        'tr' => 'Bileşen yazı tipi',
        'da' => 'Widgettypografi',
        'de' => 'Widget-Schriftart',
        'ar' => 'خط الأدوات',
        _ => 'Widget typography',
      };
  String get widgetFontSans => switch (code) {
        'tr' => 'Sans-Serif (Varsayılan)',
        'da' => 'Sans-Serif (Standard)',
        'de' => 'Sans-Serif (Standard)',
        'ar' => 'سانس سيريف (افتراضي)',
        _ => 'Sans-Serif (Default)',
      };
  String get widgetFontSerif => switch (code) {
        'tr' => 'Serif (Klasik)',
        'da' => 'Serif (Klassisk)',
        'de' => 'Serif (Klassisch)',
        'ar' => 'سيريف (كلاسيكي)',
        _ => 'Serif (Classic)',
      };
  String get widgetFontMono => switch (code) {
        'tr' => 'Monospace (Teknik)',
        'da' => 'Monospace (Teknisk)',
        'de' => 'Monospace (Technisch)',
        'ar' => 'أحادي المسافة',
        _ => 'Monospace',
      };
  String get widgetAccentColor => switch (code) {
        'tr' => 'Bileşen vurgu rengi',
        'da' => 'Widgetens accentfarve',
        'de' => 'Widget-Akzentfarbe',
        'ar' => 'لون تمييز الأدوات',
        _ => 'Widget accent color',
      };
  String get widgetHuge => switch (code) {
        'tr' => 'Daha büyük',
        'da' => 'Endnu større',
        'de' => 'Noch größer',
        'ar' => 'أكبر',
        _ => 'Larger',
      };
  String get widgetMaximum => switch (code) {
        'tr' => 'En büyük',
        'da' => 'Størst',
        'de' => 'Am größten',
        'ar' => 'الأكبر',
        _ => 'Largest',
      };
  String get widgetStandard => switch (code) {
        'tr' => 'Standart',
        'da' => 'Standard',
        'de' => 'Standard',
        'ar' => 'قياسي',
        _ => 'Standard',
      };
  String get widgetLarge => switch (code) {
        'tr' => 'Büyük',
        'da' => 'Stor',
        'de' => 'Groß',
        'ar' => 'كبير',
        _ => 'Large',
      };
  String get widgetExtraLarge => switch (code) {
        'tr' => 'Çok büyük',
        'da' => 'Ekstra stor',
        'de' => 'Sehr groß',
        'ar' => 'كبير جداً',
        _ => 'Extra large',
      };
  String get pinnedStyle => switch (code) {
        'tr' => 'Sabit bildirim stili',
        'da' => 'Fastgjort notifikationsstil',
        'de' => 'Stil der fixierten Benachrichtigung',
        'ar' => 'نمط الإشعار المثبت',
        _ => 'Pinned notification style',
      };
  String get pinnedTheme => switch (code) {
        'tr' => 'Bildirim teması',
        'da' => 'Notifikationstema',
        'de' => 'Benachrichtigungsthema',
        'ar' => 'سمة الإشعار',
        _ => 'Notification theme',
      };
  String get pinnedAccent => switch (code) {
        'tr' => 'Bildirim vurgu rengi',
        'da' => 'Notifikationens accentfarve',
        'de' => 'Benachrichtigungs-Akzentfarbe',
        'ar' => 'لون تمييز الإشعار',
        _ => 'Notification accent color',
      };
  String get pinnedLabels => switch (code) {
        'tr' => 'Vakit adları',
        'da' => 'Bønnenavne',
        'de' => 'Gebetsnamen',
        'ar' => 'أسماء الصلوات',
        _ => 'Prayer labels',
      };
  String get pinnedNative => switch (code) {
        'tr' => 'Sistem bildirimi',
        'da' => 'Systemnotifikation',
        'de' => 'Systembenachrichtigung',
        'ar' => 'إشعار النظام',
        _ => 'System notification',
      };
  String get pinnedMinimal => switch (code) {
        'tr' => 'Kilit ekranı',
        'da' => 'Låseskærm',
        'de' => 'Sperrbildschirm',
        'ar' => 'شاشة القفل',
        _ => 'Lock screen minimal',
      };
  String get muteNextPrayer => switch (code) {
        'tr' => 'Sonraki bildirimi sustur',
        'da' => 'Slå næste alarm fra',
        'de' => 'Nächsten Alarm stummschalten',
        'ar' => 'كتم التنبيه القادم',
        _ => 'Mute next',
      };
  String get openApp => switch (code) {
        'tr' => 'Uygulamayı aç',
        'da' => 'Åbn app',
        'de' => 'App öffnen',
        'ar' => 'افتح التطبيق',
        _ => 'Open app',
      };
  String get unpin => switch (code) {
        'tr' => 'Sabitlemeyi kaldır',
        'da' => 'Fjern fastgørelse',
        'de' => 'Anheftung lösen',
        'ar' => 'إلغاء التثبيت',
        _ => 'Unpin',
      };
  String get pinnedNext => switch (code) {
        'tr' => 'Sonraki vakit',
        'da' => 'Næste bøn',
        'de' => 'Nächstes Gebet',
        'ar' => 'الصلاة القادمة',
        _ => 'Next prayer',
      };
  String get pinnedSchedule => switch (code) {
        'tr' => 'Tüm vakitler',
        'da' => 'Alle bønnetider',
        'de' => 'Alle Gebetszeiten',
        'ar' => 'جميع مواقيت الصلاة',
        _ => 'All prayer times',
      };
  String get pinnedCompact => switch (code) {
        'tr' => 'Kompakt özet',
        'da' => 'Kompakt oversigt',
        'de' => 'Kompakte Übersicht',
        'ar' => 'ملخص مضغوط',
        _ => 'Compact summary',
      };

  String get settingsAppearance => switch (code) {
        'tr' => 'Görünüm ve dil',
        'da' => 'Udseende og sprog',
        'de' => 'Darstellung und Sprache',
        'ar' => 'المظهر واللغة',
        _ => 'Appearance & language',
      };

  String get settingsAbout => switch (code) {
        'tr' => 'Hakkında ve güncellemeler',
        'da' => 'Om og opdateringer',
        'de' => 'Info und Updates',
        'ar' => 'حول والتحديثات',
        _ => 'About & updates',
      };

  String get on => switch (code) {
        'tr' => 'Açık',
        'da' => 'Til',
        'de' => 'An',
        'ar' => 'مفعّل',
        _ => 'On',
      };

  String get off => switch (code) {
        'tr' => 'Kapalı',
        'da' => 'Fra',
        'de' => 'Aus',
        'ar' => 'متوقف',
        _ => 'Off',
      };

  String get back => switch (code) {
        'tr' => 'Geri',
        'da' => 'Tilbage',
        'de' => 'Zurück',
        'ar' => 'رجوع',
        _ => 'Back',
      };

  // Qibla Compass
  String get qiblaTitle => switch (code) {
        'tr' => 'Kıble',
        'da' => 'Qibla',
        'de' => 'Qibla',
        'ar' => 'القبلة',
        _ => 'Qibla',
      };

  String get qiblaTooltip => switch (code) {
        'tr' => 'Kıble pusulası',
        'da' => 'Qibla-kompas',
        'de' => 'Qibla-Kompass',
        'ar' => 'بوصلة القبلة',
        _ => 'Qibla compass',
      };

  String get qiblaFromNorth => switch (code) {
        'tr' => 'gerçek kuzeyden',
        'da' => 'fra sand nord',
        'de' => 'von geografisch Nord',
        'ar' => 'من الشمال الحقيقي',
        _ => 'from true north',
      };

  String get qiblaAligned => switch (code) {
        'tr' => 'Kıbleye dönüksünüz',
        'da' => 'Du vender mod Qibla',
        'de' => 'Auf Qibla ausgerichtet',
        'ar' => 'أنت باتجاه القبلة',
        _ => 'Facing Qibla',
      };

  String get qiblaTurnLeft => switch (code) {
        'tr' => 'Sola dönün',
        'da' => 'Drej til venstre',
        'de' => 'Nach links drehen',
        'ar' => 'استدر يسارًا',
        _ => 'Turn left',
      };

  String get qiblaTurnRight => switch (code) {
        'tr' => 'Sağa dönün',
        'da' => 'Drej til højre',
        'de' => 'Nach rechts drehen',
        'ar' => 'استدر يمينًا',
        _ => 'Turn right',
      };

  String get qiblaCalibrateHint => switch (code) {
        'tr' => 'Doğruluk için telefonu 8 çizerek hareket ettirin',
        'da' => 'Bevæg telefonen i et 8-tal for at kalibrere',
        'de' => 'Bewege das Gerät in einer Acht zum Kalibrieren',
        'ar' => 'حرّك الهاتف على شكل رقم 8 للمعايرة',
        _ => 'Move phone in a figure-8 to calibrate',
      };

  String get qiblaInterferenceHint => switch (code) {
        'tr' => 'Manyetik kılıfı çıkarın veya metalden uzaklaşın',
        'da' => 'Fjern magnetisk cover eller træd væk fra metal',
        'de' => 'Magnetische Hülle entfernen oder von Metall entfernen',
        'ar' => 'أزل الغطاء المغناطيسي أو ابتعد عن المعادن',
        _ => 'Remove magnetic case or step away from metal',
      };

  String get qiblaSensorUnavailable => switch (code) {
        'tr' => 'Pusula sensörü bulunamadı. Sabit yön gösteriliyor.',
        'da' => 'Ingen kompassensor fundet. Viser statisk retning.',
        'de' => 'Kein Kompasssensor gefunden. Statische Richtung wird angezeigt.',
        'ar' => 'لا يوجد مستشعر بوصلة. يتم عرض الاتجاه الثابت.',
        _ => 'Compass sensor unavailable. Showing static bearing.',
      };

  String get qiblaNoLocation => switch (code) {
        'tr' => 'Kayıtlı koordinat yok. Ayarlardan konumunuzu yenileyin veya şehrinizi tekrar seçin.',
        'da' => 'Ingen gemte koordinater. Opdater din placering eller vælg din by igen i Indstillinger.',
        'de' => 'Keine gespeicherten Koordinaten. Aktualisiere deinen Standort oder wähle die Stadt in den Einstellungen erneut.',
        'ar' => 'لا توجد إحداثيات محفوظة. حدّث موقعك أو أعد اختيار مدينتك من الإعدادات.',
        _ => 'No coordinates saved yet. Refresh your location or re-apply your city in Settings.',
      };

  String get qiblaAtKaaba => switch (code) {
        'tr' => 'Kabe’desiniz',
        'da' => 'Du er ved Kabaen',
        'de' => 'Du befindest dich an der Kaaba',
        'ar' => 'أنت عند الكعبة',
        _ => 'At the Kaaba',
      };

  String get qiblaFlatHint => switch (code) {
        'tr' => 'En iyi sonuç için telefonu düz tutun',
        'da' => 'Hold telefonen fladt for bedst resultat',
        'de' => 'Gerät für beste Genauigkeit flach halten',
        'ar' => 'أمسك الهاتف بشكل مسطح للحصول على أفضل دقة',
        _ => 'Hold phone flat for best accuracy',
      };

  String get qiblaOfflineNote => switch (code) {
        'tr' => 'Çevrimdışı hesaplandı',
        'da' => 'Beregnet offline',
        'de' => 'Offline berechnet',
        'ar' => 'محسوب بدون إنترنت',
        _ => 'Calculated offline',
      };

  String cardinalLabel(String key) {
    return switch (code) {
      'tr' => switch (key) {
          'N' => 'K',
          'NE' => 'KD',
          'E' => 'D',
          'SE' => 'GD',
          'S' => 'G',
          'SW' => 'GB',
          'W' => 'B',
          'NW' => 'KB',
          _ => key,
        },
      'da' => switch (key) {
          'N' => 'N',
          'NE' => 'NØ',
          'E' => 'Ø',
          'SE' => 'SØ',
          'S' => 'S',
          'SW' => 'SV',
          'W' => 'V',
          'NW' => 'NV',
          _ => key,
        },
      'de' => switch (key) {
          'N' => 'N',
          'NE' => 'NO',
          'E' => 'O',
          'SE' => 'SO',
          'S' => 'S',
          'SW' => 'SW',
          'W' => 'W',
          'NW' => 'NW',
          _ => key,
        },
      'ar' => switch (key) {
          'N' => 'ش',
          'NE' => 'ش.ق',
          'E' => 'ق',
          'SE' => 'ج.ق',
          'S' => 'ج',
          'SW' => 'ج.غ',
          'W' => 'غ',
          'NW' => 'ش.غ',
          _ => key,
        },
      _ => key,
    };
  }

  // Hijri Events Sheet
  String get hijriEventsTitle => switch (code) {
        'tr' => 'Dini Günler',
        'da' => 'Islamiske mærkedage',
        'de' => 'Islamische Feiertage',
        'ar' => 'المناسبات الهجرية',
        _ => 'Islamic Dates',
      };

  String get hijriEventsTooltip => switch (code) {
        'tr' => 'Yaklaşan dini günler',
        'da' => 'Kommende islamiske mærkedage',
        'de' => 'Kommende islamische Feiertage',
        'ar' => 'المناسبات الهجرية القادمة',
        _ => 'Upcoming Islamic dates',
      };

  String get hijriEstimatedNote => switch (code) {
        'tr' =>
          'Tarihler tahminidir; hilal gözlemine veya resmi takvime göre ±1 gün değişebilir.',
        'da' =>
          'Datoer er anslåede og kan variere ±1 dag efter måneobservation eller officiel kalender.',
        'de' =>
          'Daten sind geschätzt und können je nach Mondsichtung oder offiziellem Kalender um ±1 Tag abweichen.',
        'ar' =>
          'التواريخ تقريبية وقد تختلف بمقدار ±1 يوم حسب رؤية الهلال أو التقويم الرسمي.',
        _ =>
          'Dates are estimated and may vary by ±1 day depending on local moon sighting or official calendar.',
      };

  String get hijriIncludeRegionalTitle => switch (code) {
        'tr' => 'Kandil gecelerini göster',
        'da' => 'Vis kandil-nætter & Mawlid',
        'de' => 'Kandil-Nächte & Mawlid anzeigen',
        'ar' => 'إظهار ليالي القنديل والمولد',
        _ => 'Show Kandil nights & Mawlid',
      };

  String get hijriIncludeRegionalCaption => switch (code) {
        'tr' => 'Mevlid, Regaip, Miraç ve Berat geceleri',
        'da' => 'Mawlid, Laylat al-Raghaib, Isra & Mi\'raj, midt-Sha\'ban',
        'de' => 'Mawlid, Laylat al-Raghaib, Isra & Mi\'raj, Mitte Scha\'ban',
        'ar' => 'المولد النبوي، الرغائب، الإسراء والمعراج، النصف من شعبان',
        _ => 'Mawlid, Laylat al-Raghaib, Isra & Mi\'raj, Mid-Sha\'ban',
      };

  String hijriRelativeDays(int days) {
    if (days <= 0) return today;
    if (days == 1) return tomorrow;
    return switch (code) {
      'tr' => '$days gün kaldı',
      'da' => 'om $days dage',
      'de' => 'in $days Tagen',
      'ar' => days == 2
          ? 'بعد يومين'
          : (days <= 10 ? 'بعد $days أيام' : 'بعد $days يوماً'),
      _ => 'in $days days',
    };
  }

  String hijriEventName(HijriEventKey key) {
    return switch (code) {
      'tr' => switch (key) {
          HijriEventKey.islamicNewYear => 'Hicri Yılbaşı',
          HijriEventKey.ashura => 'Aşure Günü',
          HijriEventKey.mawlid => 'Mevlid Kandili',
          HijriEventKey.regaip => 'Regaip Kandili',
          HijriEventKey.israMiraj => 'Miraç Kandili',
          HijriEventKey.midShaban => 'Berat Kandili',
          HijriEventKey.ramadanStart => 'Ramazan Başlangıcı',
          HijriEventKey.laylatAlQadr => 'Kadir Gecesi',
          HijriEventKey.eidAlFitr => 'Ramazan Bayramı',
          HijriEventKey.arafah => 'Arefe Günü',
          HijriEventKey.eidAlAdha => 'Kurban Bayramı',
        },
      'da' => switch (key) {
          HijriEventKey.islamicNewYear => 'Islamisk nytår',
          HijriEventKey.ashura => 'Ashura',
          HijriEventKey.mawlid => 'Mawlid',
          HijriEventKey.regaip => 'Laylat al-Raghaib',
          HijriEventKey.israMiraj => 'Isra og Mi\'raj',
          HijriEventKey.midShaban => 'Midt-Sha\'ban',
          HijriEventKey.ramadanStart => 'Ramadan begynder',
          HijriEventKey.laylatAlQadr => 'Laylat al-Qadr',
          HijriEventKey.eidAlFitr => 'Eid al-Fitr',
          HijriEventKey.arafah => 'Arafah-dag',
          HijriEventKey.eidAlAdha => 'Eid al-Adha',
        },
      'de' => switch (key) {
          HijriEventKey.islamicNewYear => 'Islamisches Neujahr',
          HijriEventKey.ashura => 'Aschura',
          HijriEventKey.mawlid => 'Mawlid',
          HijriEventKey.regaip => 'Laylat al-Raghaib',
          HijriEventKey.israMiraj => 'Isra und Mi\'raj',
          HijriEventKey.midShaban => 'Mitte Scha\'ban',
          HijriEventKey.ramadanStart => 'Beginn des Ramadan',
          HijriEventKey.laylatAlQadr => 'Laylat al-Qadr',
          HijriEventKey.eidAlFitr => 'Eid al-Fitr',
          HijriEventKey.arafah => 'Tag von Arafah',
          HijriEventKey.eidAlAdha => 'Eid al-Adha',
        },
      'ar' => switch (key) {
          HijriEventKey.islamicNewYear => 'رأس السنة الهجرية',
          HijriEventKey.ashura => 'عاشوراء',
          HijriEventKey.mawlid => 'المولد النبوي',
          HijriEventKey.regaip => 'ليلة الرغائب',
          HijriEventKey.israMiraj => 'الإسراء والمعراج',
          HijriEventKey.midShaban => 'ليلة النصف من شعبان',
          HijriEventKey.ramadanStart => 'بداية رمضان',
          HijriEventKey.laylatAlQadr => 'ليلة القدر',
          HijriEventKey.eidAlFitr => 'عيد الفطر',
          HijriEventKey.arafah => 'يوم عرفة',
          HijriEventKey.eidAlAdha => 'عيد الأضحى',
        },
      _ => switch (key) {
          HijriEventKey.islamicNewYear => 'Islamic New Year',
          HijriEventKey.ashura => 'Ashura',
          HijriEventKey.mawlid => 'Mawlid',
          HijriEventKey.regaip => 'Laylat al-Raghaib',
          HijriEventKey.israMiraj => 'Isra and Mi\'raj',
          HijriEventKey.midShaban => 'Mid-Sha\'ban',
          HijriEventKey.ramadanStart => 'Start of Ramadan',
          HijriEventKey.laylatAlQadr => 'Laylat al-Qadr',
          HijriEventKey.eidAlFitr => 'Eid al-Fitr',
          HijriEventKey.arafah => 'Day of Arafah',
          HijriEventKey.eidAlAdha => 'Eid al-Adha',
        },
    };
  }

  String hijriMonthName(int month) {
    return switch (code) {
      'tr' => switch (month) {
          1 => 'Muharrem',
          2 => 'Safer',
          3 => 'Rebiülevvel',
          4 => 'Rebiülahir',
          5 => 'Cemaziyelevvel',
          6 => 'Cemaziyelahir',
          7 => 'Recep',
          8 => 'Şaban',
          9 => 'Ramazan',
          10 => 'Şevval',
          11 => 'Zilkade',
          12 => 'Zilhicce',
          _ => '',
        },
      'ar' => switch (month) {
          1 => 'محرم',
          2 => 'صفر',
          3 => 'ربيع الأول',
          4 => 'ربيع الثاني',
          5 => 'جمادى الأولى',
          6 => 'جمادى الآخرة',
          7 => 'رجب',
          8 => 'شعبان',
          9 => 'رمضان',
          10 => 'شوال',
          11 => 'ذو القعدة',
          12 => 'ذو الحجة',
          _ => '',
        },
      _ => switch (month) {
          1 => 'Muharram',
          2 => 'Safar',
          3 => 'Rabi\' al-Awwal',
          4 => 'Rabi\' al-Thani',
          5 => 'Jumada al-Ula',
          6 => 'Jumada al-Akhirah',
          7 => 'Rajab',
          8 => 'Sha\'ban',
          9 => 'Ramadan',
          10 => 'Shawwal',
          11 => 'Dhu al-Qa\'dah',
          12 => 'Dhu al-Hijjah',
          _ => '',
        },
    };
  }

  String get asrCalculation => switch (code) {
        'tr' => 'İkindi Mezhebi',
        'da' => 'Asr-beregning (madhhab)',
        'de' => 'Asr-Berechnung (Rechtsschule)',
        'ar' => 'مذهب حساب العصر',
        _ => 'Asr calculation (Madhhab)',
      };

  String get asrStandard => switch (code) {
        'tr' => 'Standart (Şafii, Maliki, Hanbeli)',
        'da' => 'Standard (Shafi‘i, Maliki, Hanbali)',
        'de' => 'Standard (Schafiitisch, Malikitisch, Hanbalitisch)',
        'ar' => 'الجمهور (الشافعي، المالكي، الحنبلي)',
        _ => 'Standard (Shafi‘i, Maliki, Hanbali)',
      };

  String get asrHanafi => switch (code) {
        'tr' => 'Hanefi (daha geç İkindi)',
        'da' => 'Hanafi (senere Asr)',
        'de' => 'Hanafitisch (späteres Asr)',
        'ar' => 'الحنفي (وقت عصر متأخر)',
        _ => 'Hanafi (later Asr)',
      };

  String get asrHanafiShort => switch (code) {
        'tr' => 'Hanefi',
        'da' => 'Hanafi',
        'de' => 'Hanafi',
        'ar' => 'حنفي',
        _ => 'Hanafi',
      };

  String get asrStandardShort => switch (code) {
        'tr' => 'Standart',
        'da' => 'Standard',
        'de' => 'Standard',
        'ar' => 'الجمهور',
        _ => 'Standard',
      };

  String get highLatitudeRule => switch (code) {
        'tr' => 'Yüksek enlem ayarı',
        'da' => 'Høj breddegrad-justering',
        'de' => 'Hohe Breitengrade',
        'ar' => 'تعديل خطوط العرض العليا',
        _ => 'High-latitude adjustment',
      };

  String get highLatAuto => switch (code) {
        'tr' => 'Otomatik',
        'da' => 'Automatisk',
        'de' => 'Automatisch',
        'ar' => 'تلقائي',
        _ => 'Automatic',
      };

  String get highLatMiddleOfNight => switch (code) {
        'tr' => 'Gece yarısı',
        'da' => 'Midt på natten',
        'de' => 'Mitte der Nacht',
        'ar' => 'منتصف الليل',
        _ => 'Middle of the night',
      };

  String get highLatOneSeventh => switch (code) {
        'tr' => 'Gecenin yedide biri',
        'da' => 'En syvendedel af natten',
        'de' => 'Ein Siebtel der Nacht',
        'ar' => 'سُبع الليل',
        _ => 'One-seventh of the night',
      };

  String get highLatAngleBased => switch (code) {
        'tr' => 'Açı tabanlı',
        'da' => 'Vinkelbaseret',
        'de' => 'Winkelbasiert',
        'ar' => 'حسب الزاوية',
        _ => 'Angle-based',
      };

  String get timeAdjustments => switch (code) {
        'tr' => 'Vakit ince ayarı',
        'da' => 'Tidsjusteringer',
        'de' => 'Zeitanpassungen',
        'ar' => 'ضبط المواقيت يدوياً',
        _ => 'Time adjustments',
      };

  String get timeAdjustmentsCaption => switch (code) {
        'tr' => 'Yerel cami vaktiyle eşitle (±15 dk)',
        'da' => 'Tilpas til din lokale moské (±15 min)',
        'de' => 'An deine lokale Moschee anpassen (±15 Min.)',
        'ar' => 'مطابقة وقت المسجد المحلي (±15 دقيقة)',
        _ => 'Match your local mosque (±15 min)',
      };

  String get timeAdjustmentsActive => switch (code) {
        'tr' => 'Ayarlı',
        'da' => 'Justeret',
        'de' => 'Angepasst',
        'ar' => 'مُعدَّل',
        _ => 'Adjusted',
      };

  String get diyanetTemkinNote => switch (code) {
        'tr' => 'Resmi Diyanet vakitleri zaten temkin sürelerini içerir.',
        'da' => 'Officielle Diyanet-tider indeholder allerede temkin-marginer.',
        'de' => 'Offizielle Diyanet-Zeiten enthalten bereits Temkin-Puffer.',
        'ar' => 'مواقيت ديانت الرسمية تتضمن بالفعل هوامش الاحتياط.',
        _ => 'Official Diyanet times already include temkin safety margins.',
      };

  String get reset => switch (code) {
        'tr' => 'Sıfırla',
        'da' => 'Nulstil',
        'de' => 'Zurücksetzen',
        'ar' => 'إعادة ضبط',
        _ => 'Reset',
      };

  // Kerahat Vakti
  String get kerahatSettingTitle => switch (code) {
        'tr' => 'Kerahat Vakti Göstergesi',
        'da' => 'Kerahat-tider',
        'de' => 'Kerahat-Zeiten',
        'ar' => 'مؤشر أوقات الكراهة',
        _ => 'Kerahat Times Indicator',
      };

  String get kerahatSettingCaption => switch (code) {
        'tr' => 'Yalnızca aktif kerahat vakitlerinde sade bir gösterge gösterir',
        'da' => 'Viser kun en diskret indikator under aktive kerahat-tider',
        'de' => 'Zeigt nur während aktiver Kerahat-Zeiten einen dezenten Hinweis',
        'ar' => 'يعرض مؤشراً هادئاً فقط أثناء أوقات الكراهة النشطة',
        _ => 'Shows a quiet pill only during active Kerahat windows',
      };

  String get kerahatSheetTitle => switch (code) {
        'tr' => 'Kerahat Vakitleri',
        'da' => 'Kerahat-tider',
        'de' => 'Kerahat-Zeiten',
        'ar' => 'أوقات الكراهة',
        _ => 'Kerahat Times',
      };

  String get kerahatViewTimes => switch (code) {
        'tr' => 'Bugünkü kerahat vakitlerini gör',
        'da' => 'Se dagens kerahat-tider',
        'de' => 'Heutige Kerahat-Zeiten ansehen',
        'ar' => 'عرض أوقات الكراهة لليوم',
        _ => 'View today\'s Kerahat windows',
      };

  String get kerahatActiveNow => switch (code) {
        'tr' => 'Aktif',
        'da' => 'Aktiv',
        'de' => 'Aktiv',
        'ar' => 'نشط',
        _ => 'Active',
      };

  String get kerahatNoWindows => switch (code) {
        'tr' => 'Bugün için kerahat vakti hesaplanamadı.',
        'da' => 'Ingen kerahat-tider tilgængelige i dag.',
        'de' => 'Für heute sind keine Kerahat-Zeiten verfügbar.',
        'ar' => 'لا توجد أوقات كراهة متاحة اليوم.',
        _ => 'No Kerahat windows available for today.',
      };

  String get kerahatFootnote => switch (code) {
        'tr' =>
          'Süreler tahminidir (Güneş sonrası ~45 dk, Öğle öncesi ~15 dk, Akşam öncesi ~45 dk). Akşam öncesi kerahat vaktinde, henüz kılınmamışsa o günün ikindi farzı kılınabilir.',
        'da' =>
          'Varighederne er omtrentlige (~45 min efter solopgang, ~15 min før Dhuhr, ~45 min før Maghrib). I vinduet før Maghrib må dagens Asr-fard stadig bedes, hvis den ikke er udført endnu.',
        'de' =>
          'Die Zeiten sind Richtwerte (~45 Min. nach Sonnenaufgang, ~15 Min. vor Dhuhr, ~45 Min. vor Maghrib). Vor Maghrib darf das heutige Asr-Fard-Gebet noch verrichtet werden, falls es noch nicht gebetet wurde.',
        'ar' =>
          'المدد تقريبية (~45 د بعد الشروق، ~15 د قبل الظهر، ~45 د قبل المغرب). خلال وقت الكراهة قبل المغرب يجوز أداء فرض عصر اليوم لمن لم يصلِّه بعد.',
        _ =>
          'Durations are approximate (~45m after Sunrise, ~15m before Dhuhr, ~45m before Maghrib). During the pre-Maghrib window, today\'s Asr fard may still be prayed if not yet performed.',
      };

  String kerahatWindowLabel(KerahatWindowType type) {
    return switch (code) {
      'tr' => switch (type) {
          KerahatWindowType.afterSunrise => 'Güneş sonrası',
          KerahatWindowType.beforeDhuhr => 'İstiva (Öğle öncesi)',
          KerahatWindowType.beforeMaghrib => 'Akşam öncesi',
        },
      'da' => switch (type) {
          KerahatWindowType.afterSunrise => 'Efter solopgang',
          KerahatWindowType.beforeDhuhr => 'Før Dhuhr (Istiwa)',
          KerahatWindowType.beforeMaghrib => 'Før Maghrib',
        },
      'de' => switch (type) {
          KerahatWindowType.afterSunrise => 'Nach Sonnenaufgang',
          KerahatWindowType.beforeDhuhr => 'Vor Dhuhr (Istiwa)',
          KerahatWindowType.beforeMaghrib => 'Vor Maghrib',
        },
      'ar' => switch (type) {
          KerahatWindowType.afterSunrise => 'بعد الشروق',
          KerahatWindowType.beforeDhuhr => 'الاستواء (قبل الظهر)',
          KerahatWindowType.beforeMaghrib => 'قبل المغرب',
        },
      _ => switch (type) {
          KerahatWindowType.afterSunrise => 'After Sunrise',
          KerahatWindowType.beforeDhuhr => 'Before Dhuhr (Istiwa)',
          KerahatWindowType.beforeMaghrib => 'Before Maghrib',
        },
    };
  }

  String kerahatActivePill(Duration remaining) {
    final totalSecs = remaining.inSeconds;
    final mins = (totalSecs / 60).ceil().clamp(1, 999);
    final durationText = totalSecs < 60 ? '${totalSecs.clamp(1, 59)}$secUnit' : '$mins$minUnit';
    return switch (code) {
      'tr' => 'Kerahat Vakti · $durationText kaldı',
      'da' => 'Kerahat · slutter om $durationText',
      'de' => 'Kerahat · endet in $durationText',
      'ar' => 'وقت كراهة · ينتهي خلال $durationText',
      _ => 'Kerahat · ends in $durationText',
    };
  }

  String weekdayShort(int weekday) {
    switch (code) {
      case 'tr':
        return switch (weekday) {
          1 => 'Pzt',
          2 => 'Sal',
          3 => 'Çar',
          4 => 'Per',
          5 => 'Cum',
          6 => 'Cmt',
          7 => 'Paz',
          _ => '',
        };
      case 'da':
        return switch (weekday) {
          1 => 'Man',
          2 => 'Tir',
          3 => 'Ons',
          4 => 'Tor',
          5 => 'Fre',
          6 => 'Lør',
          7 => 'Søn',
          _ => '',
        };
      case 'de':
        return switch (weekday) {
          1 => 'Mo',
          2 => 'Di',
          3 => 'Mi',
          4 => 'Do',
          5 => 'Fr',
          6 => 'Sa',
          7 => 'So',
          _ => '',
        };
      case 'ar':
        return switch (weekday) {
          1 => 'إثنين',
          2 => 'ثلاثاء',
          3 => 'أربعاء',
          4 => 'خميس',
          5 => 'جمعة',
          6 => 'سبت',
          7 => 'أحد',
          _ => '',
        };
      default:
        return switch (weekday) {
          1 => 'Mon',
          2 => 'Tue',
          3 => 'Wed',
          4 => 'Thu',
          5 => 'Fri',
          6 => 'Sat',
          7 => 'Sun',
          _ => '',
        };
    }
  }

  // Per-prayer alerts & pre-prayer reminders
  String get prayerAlertsSection => switch (code) {
        'tr' => 'Vakit Bazlı Bildirimler',
        'da' => 'Påmindelser pr. bøn',
        'de' => 'Benachrichtigungen je Gebet',
        'ar' => 'تنبيهات لكل صلاة',
        _ => 'Alerts per prayer',
      };

  String get prayerAlertsCaption => switch (code) {
        'tr' => 'Hangi vakitler için bildirim alacağınızı seçin',
        'da' => 'Vælg hvilke bønnetider der skal give en påmindelse',
        'de' => 'Wähle, für welche Gebetszeiten du erinnert wirst',
        'ar' => 'اختر أوقات الصلاة التي تريد التنبيه بها',
        _ => 'Choose which prayer times trigger an alert',
      };

  String get prePrayerReminder => switch (code) {
        'tr' => 'Vakit öncesi hatırlatma',
        'da' => 'Påmindelse før bøn',
        'de' => 'Vorab-Erinnerung',
        'ar' => 'تذكير قبل الصلاة',
        _ => 'Pre-prayer reminder',
      };

  String get prePrayerOff => switch (code) {
        'tr' => 'Kapalı',
        'da' => 'Fra',
        'de' => 'Aus',
        'ar' => 'إيقاف',
        _ => 'Off',
      };

  String prePrayerMinutesLabel(int minutes) {
    if (minutes <= 0) return prePrayerOff;
    return switch (code) {
      'tr' => '$minutes dakika önce',
      'da' => '$minutes min før',
      'de' => '$minutes Min. vorher',
      'ar' => 'قبل $minutes دقيقة',
      _ => '$minutes min before',
    };
  }

  String prayerTimeEntered(String prayerName) => switch (code) {
        'tr' => '$prayerName vakti girdi.',
        'da' => 'Tid til $prayerName bøn.',
        'de' => 'Zeit für das $prayerName-Gebet.',
        'ar' => 'حان وقت صلاة $prayerName.',
        _ => 'Time for $prayerName prayer.',
      };

  String prePrayerReminderTitle(String prayerName, int minutes) =>
      switch (code) {
        'tr' => '$prayerName vaktine $minutes dk kaldı',
        'da' => '$prayerName om $minutes min',
        'de' => '$prayerName in $minutes Min.',
        'ar' => '$prayerName بعد $minutes دقيقة',
        _ => '$prayerName in $minutes min',
      };

  String prePrayerReminderBody(String prayerName, String time) =>
      switch (code) {
        'tr' => '$prayerName vakti $time saatinde girecek.',
        'da' => '$prayerName begynder kl. $time.',
        'de' => '$prayerName beginnt um $time.',
        'ar' => 'يحين وقت $prayerName الساعة $time.',
        _ => '$prayerName begins at $time.',
      };

  // Alarm & Widget Health + Diagnostics
  String get healthSectionTitle => switch (code) {
        'tr' => 'BİLDİRİM VE WIDGET SAĞLIĞI',
        'da' => 'ALARM- OG WIDGET-STATUS',
        'de' => 'ALARM- & WIDGET-STATUS',
        'ar' => 'حالة التنبيهات والويدجت',
        _ => 'ALARM & WIDGET HEALTH',
      };

  String get healthNotifications => switch (code) {
        'tr' => 'Bildirim izni',
        'da' => 'Notifikationstilladelse',
        'de' => 'Benachrichtigungen',
        'ar' => 'إذن الإشعارات',
        _ => 'Notifications permission',
      };

  String get healthExactAlarms => switch (code) {
        'tr' => 'Tam zamanlı alarmlar',
        'da' => 'Præcise alarmer',
        'de' => 'Genaue Alarme',
        'ar' => 'المنبهات الدقيقة',
        _ => 'Exact alarms',
      };

  String get healthBattery => switch (code) {
        'tr' => 'Pil optimizasyonu',
        'da' => 'Batterioptimering',
        'de' => 'Akkuoptimierung',
        'ar' => 'تحسين البطارية',
        _ => 'Battery optimization',
      };

  String get healthScheduleCache => switch (code) {
        'tr' => 'Çevrimdışı takvim önbelleği',
        'da' => 'Offline tidsplan-cache',
        'de' => 'Offline-Zeitplan-Cache',
        'ar' => 'التقويم المخزن دون اتصال',
        _ => 'Offline schedule cache',
      };

  String get healthBackgroundRefresh => switch (code) {
        'tr' => 'Arka plan yenileme',
        'da' => 'Baggrundsopdatering',
        'de' => 'Hintergrundaktualisierung',
        'ar' => 'التحديث التلقائي بالخلفية',
        _ => 'Background cache refresh',
      };

  String get healthStatusOk => switch (code) {
        'tr' => 'Hazır',
        'da' => 'Klar',
        'de' => 'Bereit',
        'ar' => 'جاهز',
        _ => 'Ready',
      };

  String get healthStatusActionNeeded => switch (code) {
        'tr' => 'Ayar gerekli',
        'da' => 'Handling påkrævet',
        'de' => 'Prüfen',
        'ar' => 'يتطلب إجراء',
        _ => 'Action needed',
      };

  String get healthStatusRestricted => switch (code) {
        'tr' => 'Kısıtlı',
        'da' => 'Begrænset',
        'de' => 'Eingeschränkt',
        'ar' => 'مقيّد',
        _ => 'Restricted',
      };

  String get healthStatusUnrestricted => switch (code) {
        'tr' => 'Kısıtlanmamış',
        'da' => 'Ubegrænset',
        'de' => 'Uneingeschränkt',
        'ar' => 'غير مقيّد',
        _ => 'Unrestricted',
      };

  String get healthFix => switch (code) {
        'tr' => 'Aç',
        'da' => 'Åbn',
        'de' => 'Öffnen',
        'ar' => 'فتح',
        _ => 'Fix',
      };

  String healthCachedDays(int days) {
    if (days <= 0) {
      return switch (code) {
        'tr' => 'Yenileme gerekiyor',
        'da' => 'Opdatering nødvendig',
        'de' => 'Aktualisierung nötig',
        'ar' => 'يلزم التحديث',
        _ => 'Needs refresh',
      };
    }
    return switch (code) {
      'tr' => '$days gün hazır',
      'da' => '$days dage klar',
      'de' => '$days Tage bereit',
      'ar' => '$days يوم جاهز',
      _ => '$days days cached',
    };
  }

  String get healthBackgroundScheduled => switch (code) {
        'tr' => 'Otomatik etkin',
        'da' => 'Aktiv (automatisk)',
        'de' => 'Automatisch aktiv',
        'ar' => 'مفعّل تلقائياً',
        _ => 'Active (automatic)',
      };

  String get feedbackAndDiagnostics => switch (code) {
        'tr' => 'GERİ BİLDİRİM VE TANILAMA',
        'da' => 'FEEDBACK OG DIAGNOSTIK',
        'de' => 'FEEDBACK & DIAGNOSE',
        'ar' => 'الملاحظات والتشخيص',
        _ => 'FEEDBACK & DIAGNOSTICS',
      };

  String get diagnosticsCaption => switch (code) {
        'tr' =>
            'Hata bildirmek için gizlilik dostu cihaz özetini kopyalayın. Konum veya kişisel veri içermez.',
        'da' =>
            'Kopiér en privatlivssikker statusrapport ved fejl. Indeholder hverken placering eller persondata.',
        'de' =>
            'Kopiere einen datenschutzfreundlichen Statusbericht für Feedback. Ohne Standort- oder Personendaten.',
        'ar' =>
            'انسخ ملخصاً تشخيصياً آمناً للخصوصية للإبلاغ عن المشكلات. لا يتضمن الموقع أو أي بيانات شخصية.',
        _ =>
            'Copy a privacy-safe status summary to report issues. Contains no location or personal data.',
      };

  String get copyDiagnostics => switch (code) {
        'tr' => 'Tanılamayı Kopyala',
        'da' => 'Kopiér diagnostik',
        'de' => 'Diagnose kopieren',
        'ar' => 'نسخ التشخيص',
        _ => 'Copy Diagnostics',
      };

  String get diagnosticsCopied => switch (code) {
        'tr' => 'Tanılama özeti panoya kopyalandı',
        'da' => 'Diagnostik kopieret til udklipsholder',
        'de' => 'Diagnose in die Zwischenablage kopiert',
        'ar' => 'تم نسخ التشخيص إلى الحافظة',
        _ => 'Diagnostics copied to clipboard',
      };

  String get sendFeedback => switch (code) {
        'tr' => 'Geri Bildirim Gönder',
        'da' => 'Send feedback',
        'de' => 'Feedback senden',
        'ar' => 'إرسال ملاحظات',
        _ => 'Send Feedback',
      };

  // First-launch setup
  String get onboardingTitle => switch (code) {
        'tr' => 'Minar\'a Hoş Geldiniz',
        'da' => 'Velkommen til Minar',
        'de' => 'Willkommen bei Minar',
        'ar' => 'مرحباً بك في منارة',
        _ => 'Welcome to Minar',
      };

  String get onboardingSubtitle => switch (code) {
        'tr' =>
            'Sade, reklamsız ve pil dostu namaz vakitleri. Başlamak için tercihlerinizi seçin.',
        'da' =>
            'Rolige, reklamefri og batterivenlige bønnetider. Vælg dine præferencer for at komme i gang.',
        'de' =>
            'Ruhige, werbefreie und akkuschonende Gebetszeiten. Wähle deine Einstellungen zum Start.',
        'ar' =>
            'مواقيت صلاة هادئة دون إعلانات وصديقة للبطارية. اختر تفضيلاتك للبدء.',
        _ =>
            'Calm, ad-free, battery-first prayer times. Choose your preferences to get started.',
      };

  String get onboardingLocationLabel => switch (code) {
        'tr' => 'KONUM',
        'da' => 'PLACERING',
        'de' => 'STANDORT',
        'ar' => 'الموقع',
        _ => 'LOCATION',
      };

  String get onboardingAlertsLabel => switch (code) {
        'tr' => 'BİLDİRİMLER',
        'da' => 'NOTIFIKATIONER',
        'de' => 'BENACHRICHTIGUNGEN',
        'ar' => 'التنبيهات',
        _ => 'NOTIFICATIONS',
      };

  String get onboardingAlertsCaption => switch (code) {
        'tr' => 'Yerel alarmlarla planlanır • Arka planda pil tüketmez',
        'da' => 'Planlagt via lokale alarmer • 0% baggrundsforbrug',
        'de' => 'Über lokale Alarme geplant • 0% Hintergrundverbrauch',
        'ar' => 'تُجدول عبر منبهات النظام • بدون استهلاك في الخلفية',
        _ => 'Scheduled via native alarms • 0% background drain',
      };

  String get onboardingStart => switch (code) {
        'tr' => 'Minar\'ı Başlat',
        'da' => 'Start Minar',
        'de' => 'Minar starten',
        'ar' => 'ابدأ منارة',
        _ => 'Start Minar',
      };

  String get onboardingSettingUp => switch (code) {
        'tr' => 'Vakitler hazırlanıyor...',
        'da' => 'Henter bønnetider...',
        'de' => 'Gebetszeiten werden geladen...',
        'ar' => 'جارٍ تجهيز المواقيت...',
        _ => 'Preparing prayer times...',
      };
}
