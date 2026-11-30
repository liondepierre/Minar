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
        'tr' => 'Listeden seç',
        'da' => 'Vælg fra liste',
        'de' => 'Aus Liste wählen',
        'ar' => 'اختر من القائمة',
        _ => 'Pick from list',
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
}
