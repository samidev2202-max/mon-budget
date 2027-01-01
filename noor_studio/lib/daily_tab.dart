import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hijri/hijri_calendar.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:adhan/adhan.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:sensors_plus/sensors_plus.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'theme.dart';
import 'duaa_data.dart';
import 'cities_data.dart';

class DailyCompanionTab extends StatefulWidget {
  final Function(String duaaText) onDesignCardFromDuaa;
  const DailyCompanionTab({super.key, required this.onDesignCardFromDuaa});

  @override
  State<DailyCompanionTab> createState() => _DailyCompanionTabState();
}

class _DailyCompanionTabState extends State<DailyCompanionTab> {
  String _cityName = 'مكة المكرمة';
  double _lat = 21.4225;
  double _lng = 39.8262;
  int _selectedCategoryIndex = 0;
  int _tasbihCount = 0;
  bool _notificationsEnabled = true;
  int _doaaIntervalHours = 1;
  Map<String, bool> _donePrayers = {'fajr': false, 'dhuhr': false, 'asr': false, 'maghrib': false, 'isha': false};

  late PrayerTimes _prayerTimes;
  late double _qiblaDirection;
  Timer? _countdownTimer;
  String _nextPrayerName = '';
  String _remainingTimeText = '00:00:00';

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    _updateCalculations();
    _initStorageAndNotifications();
    _startCountdown();
  }

  String _toWesternDigits(String input) {
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const western = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    for (int i = 0; i < arabic.length; i++) {
      input = input.replaceAll(arabic[i], western[i]);
    }
    return input;
  }

  Future<void> _detectGpsLocation({bool showFeedback = false}) async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return;
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.low);
      String found = "${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)}";
      try {
        final uri = Uri.https("nominatim.openstreetmap.org", "/reverse", {"format": "json", "lat": "${pos.latitude}", "lon": "${pos.longitude}", "accept-language": "fr"});
        final res = await http.get(uri, headers: {"User-Agent": "NoorWaDhikrApp/1.0"});
        if (res.statusCode == 200) {
          final addr = json.decode(res.body)["address"] ?? {};
          found = addr["city"] ?? addr["town"] ?? addr["village"] ?? addr["municipality"] ?? found;
        }
      } catch (_) {}
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("saved_city_name", found);
      await prefs.setDouble("saved_city_lat", pos.latitude);
      await prefs.setDouble("saved_city_lng", pos.longitude);
      if (mounted) {
        setState(() { _cityName = found; _lat = pos.latitude; _lng = pos.longitude; _updateCalculations(); });
        if (showFeedback) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("تم تحديد موقعك: $found", style: GoogleFonts.cairo())));
      }
    } catch (_) {}
  }

  Future<void> _initStorageAndNotifications() async {
    tz.initializeTimeZones();
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _notificationsPlugin.initialize(initSettings);

    final androidImpl = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();

    final prefs = await SharedPreferences.getInstance();
    final savedCity = prefs.getString('saved_city_name');
    final savedLat = prefs.getDouble('saved_city_lat');
    final savedLng = prefs.getDouble('saved_city_lng');
    final savedNotif = prefs.getBool('prayer_notif_enabled') ?? true;
    final todayKey = DateFormat('yyyy-MM-dd', 'en_US').format(DateTime.now());
    for (final k in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
      _donePrayers[k] = prefs.getBool('done_${todayKey}_$k') ?? false;
    }

    if (mounted) {
      setState(() {
        if (savedCity != null && savedLat != null && savedLng != null) {
          _cityName = savedCity;
          _lat = savedLat;
          _lng = savedLng;
        }
        _notificationsEnabled = savedNotif;
        _updateCalculations();
      });
    }
    _detectGpsLocation();
    await _schedulePrayerNotifications();
    final savedDoaaHours = prefs.getInt('doaa_interval_hours') ?? 1;
    if (mounted) setState(() => _doaaIntervalHours = savedDoaaHours);
    await _scheduleDoaaNotifications(savedDoaaHours);
  }

  Future<void> _saveCity(String name, double lat, double lng) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_city_name', name);
    await prefs.setDouble('saved_city_lat', lat);
    await prefs.setDouble('saved_city_lng', lng);
  }

  Future<void> _toggleNotifications() async {
    final newValue = !_notificationsEnabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('prayer_notif_enabled', newValue);
    setState(() => _notificationsEnabled = newValue);

    if (newValue) {
      final androidImpl = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();
      await _schedulePrayerNotifications();

      const testDetails = AndroidNotificationDetails(
        'prayer_adhan_channel',
        'مواقيت الصلاة',
        channelDescription: 'تنبيهات أوقات الصلاة اليومية',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('adhan'),
      );
      await _notificationsPlugin.show(
        99,
        'تم تفعيل تنبيهات الصلاة 🔔',
        'ستصلك تنبيهات الصلوات الخمس حسب توقيت $_cityName',
        const NotificationDetails(android: testDetails),
      );
    } else {
      for (int id = 1; id <= 5; id++) { await _notificationsPlugin.cancel(id); }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم إيقاف تنبيهات الصلاة 🔕', style: GoogleFonts.cairo()), backgroundColor: AppColors.primaryEmerald),
        );
      }
    }
  }

  Future<void> _schedulePrayerNotifications() async {
    await _notificationsPlugin.cancelAll();
    if (!_notificationsEnabled) return;

    final now = DateTime.now();
    final prayers = [
      {'id': 1, 'name': 'الفجر', 'time': _prayerTimes.fajr},
      {'id': 2, 'name': 'الظهر', 'time': _prayerTimes.dhuhr},
      {'id': 3, 'name': 'العصر', 'time': _prayerTimes.asr},
      {'id': 4, 'name': 'المغرب', 'time': _prayerTimes.maghrib},
      {'id': 5, 'name': 'العشاء', 'time': _prayerTimes.isha},
    ];

    const androidDetails = AndroidNotificationDetails(
      'prayer_adhan_channel',
      'مواقيت الصلاة',
      channelDescription: 'تنبيهات أوقات الصلاة اليومية',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
        sound: RawResourceAndroidNotificationSound('adhan'),
    );
    const notifDetails = NotificationDetails(android: androidDetails);

    for (final p in prayers) {
      DateTime scheduled = p['time'] as DateTime;
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      final tzTime = tz.TZDateTime.from(scheduled, tz.local);
      await _notificationsPlugin.zonedSchedule(
        p['id'] as int,
        'حان الآن موعد صلاة ${p['name']}',
        'توقيت الصلاة في $_cityName',
        tzTime,
        notifDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _updateCountdownTick();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateCountdownTick());
  }

  void _updateCountdownTick() {
    final now = DateTime.now();
    Prayer next = _prayerTimes.nextPrayer();
    DateTime? nextTime = _prayerTimes.timeForPrayer(next);

    String label = '';
    if (next == Prayer.fajr) label = 'الفجر';
    else if (next == Prayer.sunrise) label = 'الشروق';
    else if (next == Prayer.dhuhr) label = 'الظهر';
    else if (next == Prayer.asr) label = 'العصر';
    else if (next == Prayer.maghrib) label = 'المغرب';
    else if (next == Prayer.isha) label = 'العشاء';
    else {
      label = 'الفجر';
      nextTime = _prayerTimes.fajr.add(const Duration(days: 1));
    }

    if (nextTime != null && mounted) {
      final diff = nextTime.difference(now);
      final h = diff.inHours.toString().padLeft(2, '0');
      final m = (diff.inMinutes % 60).toString().padLeft(2, '0');
      final s = (diff.inSeconds % 60).toString().padLeft(2, '0');
      setState(() {
        _nextPrayerName = label;
        _remainingTimeText = _toWesternDigits('$h:$m:$s');
      });
    }
  }

  void _updateCalculations() {
    final coordinates = Coordinates(_lat, _lng);
    final params = CalculationMethod.muslim_world_league.getParameters();
    _prayerTimes = PrayerTimes.today(coordinates, params);
    _qiblaDirection = Qibla(coordinates).direction;
  }

  String _formatTime(DateTime time) {
    return _toWesternDigits(DateFormat('HH:mm', 'en_US').format(time));
  }

  void _showCitySearchDialog() {
    final searchController = TextEditingController();
    List<WorldCity> displayedCities = List.from(kDefaultCities);
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppColors.bgCream,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('اختر مدينتك', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primaryDark)),
          content: SizedBox(
            width: double.maxFinite,
            height: 360,
            child: Column(
              children: [
                TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: 'ابحث عن أي مدينة في العالم...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (query) async {
                    final q = query.trim();
                    if (q.isEmpty) {
                      setDialogState(() => displayedCities = List.from(kDefaultCities));
                      return;
                    }
                    final localMatches = kDefaultCities.where((c) => c.name.contains(q) || c.country.contains(q)).toList();
                    setDialogState(() {
                      displayedCities = localMatches;
                      isLoading = true;
                    });
                    try {
                      final host = 'geocoding-api.open-' + 'meteo' + '.com';
                      final uri = Uri.https(host, '/v1/search', {'name': q, 'count': '8', 'language': 'ar'});
                      final res = await http.get(uri);
                      if (res.statusCode == 200) {
                        final data = json.decode(res.body);
                        final apiList = (data['results'] as List? ?? []).map((item) {
                          return WorldCity(item['name'] ?? '', item['country'] ?? '', (item['latitude'] as num).toDouble(), (item['longitude'] as num).toDouble());
                        }).toList();
                        setDialogState(() {
                          displayedCities = [...localMatches, ...apiList];
                          isLoading = false;
                        });
                      } else {
                        setDialogState(() => isLoading = false);
                      }
                    } catch (_) {
                      setDialogState(() => isLoading = false);
                    }
                  },
                ),
                if (isLoading) const LinearProgressIndicator(color: AppColors.primaryEmerald),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: displayedCities.length,
                    itemBuilder: (context, i) {
                      final city = displayedCities[i];
                      return ListTile(
                        leading: const Icon(Icons.location_on, color: AppColors.primaryEmerald),
                        title: Text(city.name, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                        subtitle: Text(city.country),
                        onTap: () async {
                          setState(() {
                            _cityName = city.name;
                            _lat = city.lat;
                            _lng = city.lng;
                            _updateCalculations();
                          });
                          await _saveCity(city.name, city.lat, city.lng);
                          await _schedulePrayerNotifications();
                          if (context.mounted) Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showQiblaDialog() async {
    final perm = await Permission.locationWhenInUse.request();
    if (perm.isGranted) {
      try {
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium, timeLimit: const Duration(seconds: 4),
        );
        if (mounted) {
          setState(() {
            _lat = pos.latitude;
            _lng = pos.longitude;
            if (_cityName == 'مكة المكرمة') _cityName = 'موقعي الحالي (GPS)';
            _updateCalculations();
          });
          await _saveCity(_cityName, _lat, _lng);
        }
      } catch (_) {}
    }
    if (!mounted) return;
    double? smoothHeading;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.primaryDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: AppColors.accentGold, width: 2)),
        title: Text('اتجاه القبلة ($_cityName)', textAlign: TextAlign.center, style: GoogleFonts.cairo(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 18)),
        content: SizedBox(
          height: 310,
          child: StreamBuilder<CompassEvent>(
            stream: FlutterCompass.events,
            builder: (context, snapshot) {
              final qiblaDeg = _toWesternDigits(_qiblaDirection.toStringAsFixed(0));
              if (!snapshot.hasData) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: AppColors.accentGold),
                      const SizedBox(height: 16),
                      Text('جاري تشغيل البوصلة...\nزاوية القبلة: $qiblaDeg°', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                    ],
                  ),
                );
              }
              final rawVal = snapshot.data?.heading;
              if (rawVal == null) {
                return Center(child: Text("مستشعر البوصلة غير مدعوم على هذا الجهاز", style: GoogleFonts.cairo(color: Colors.white)));
              }
              double rawHeading = (rawVal + 360) % 360;
              if (smoothHeading == null) {
                smoothHeading = rawHeading;
              } else {
                double delta = ((rawHeading - smoothHeading! + 540) % 360) - 180;
                smoothHeading = (smoothHeading! + delta * 0.15 + 360) % 360;
              }

              double normalizedHeading = smoothHeading!;
              double diff = (_qiblaDirection - normalizedHeading + 540) % 360 - 180;
              bool isAligned = diff.abs() < 3.0;
              double dialRotation = -normalizedHeading * (math.pi / 180);
              double qiblaAngleOnDial = _qiblaDirection * (math.pi / 180);

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(isAligned ? 'أنت الآن باتجاه القبلة الصحيح ✓' : 'أدر الهاتف أفقياً حتى تصل الكعبة للأعلى', style: GoogleFonts.cairo(color: isAligned ? Colors.greenAccent : AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 8),
                  const Icon(Icons.arrow_drop_down, color: Colors.greenAccent, size: 32),
                  Transform.rotate(
                    angle: dialRotation,
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isAligned ? Colors.greenAccent : AppColors.accentGold, width: 4), color: isAligned ? Colors.green.withOpacity(0.25) : Colors.white.withOpacity(0.08)),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Positioned(top: 8, child: Text('شمال', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12))),
                          const Positioned(bottom: 8, child: Text('جنوب', style: TextStyle(color: Colors.white70, fontSize: 12))),
                          const Positioned(right: 8, child: Text('شرق', style: TextStyle(color: AppColors.lightGold, fontWeight: FontWeight.bold, fontSize: 12))),
                          const Positioned(left: 8, child: Text('غرب', style: TextStyle(color: Colors.white70, fontSize: 12))),
                          Transform.rotate(
                            angle: qiblaAngleOnDial,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                const SizedBox(height: 18),
                                Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: AppColors.accentGold, shape: BoxShape.circle), child: const Icon(Icons.mosque, color: AppColors.primaryDark, size: 22)),
                                Container(width: 3, height: 42, color: AppColors.accentGold),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('زاوية القبلة: $qiblaDeg°', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق', style: TextStyle(color: AppColors.accentGold)))],
      ),
    );
  }

  NotificationDetails _buildDoaaNotifDetails(String text) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        "doaa_channel",
        "أذكار وأدعية",
        importance: Importance.max,
        priority: Priority.max,
        styleInformation: BigTextStyleInformation(
          "<b>$text</b>",
          htmlFormatBigText: true,
        ),
      ),
    );
  }

  Future<void> _scheduleDoaaNotifications(int hours) async {
    for (int id = 200; id < 212; id++) { await _notificationsPlugin.cancel(id); }
    if (hours <= 0) return;
    final all = [
  "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
  "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ",
  "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ",
  "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
  "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ",
  "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ",
  "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي",
  "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ"
];
    final rnd = math.Random();
    final now = tz.TZDateTime.now(tz.local);
    for (int i = 1; i <= 10; i++) {
      final msg = all[rnd.nextInt(all.length)];
      await _notificationsPlugin.zonedSchedule(200 + i, 'ذكر ودعاء 🌿', msg, now.add(Duration(hours: hours * i)), _buildDoaaNotifDetails(msg), androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle);
    }
  }

  void _showDoaaIntervalSheet() {
    showModalBottomSheet(context: context, backgroundColor: AppColors.bgCream, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (ctx) => StatefulBuilder(builder: (ctx, setM) => SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text("تكرار رسائل الأدعية والأذكار", style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
      ...[{"h": 1, "t": "كل ساعة (1h)"}, {"h": 2, "t": "كل ساعتين (2h)"}, {"h": 3, "t": "كل 3 ساعات (3h)"}, {"h": 6, "t": "كل 6 ساعات (6h)"}, {"h": 0, "t": "إيقاف الرسائل"}].map((it) => RadioListTile<int>(value: it["h"] as int, groupValue: _doaaIntervalHours, activeColor: AppColors.primaryEmerald, title: Text(it["t"] as String, style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w600)), onChanged: (v) async { final val = v ?? 0; setM(() => _doaaIntervalHours = val); setState(() => _doaaIntervalHours = val); final prefs = await SharedPreferences.getInstance(); await prefs.setInt("doaa_interval_hours", val); await _scheduleDoaaNotifications(val); if (mounted) Navigator.pop(ctx); })),
      ListTile(leading: const Icon(Icons.send_rounded, color: AppColors.primaryEmerald), title: Text("تجربة رسالة الآن 📩", style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)), onTap: () async { Navigator.pop(ctx); final all = [
  "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
  "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ",
  "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ",
  "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
  "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ",
  "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ",
  "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي",
  "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ"
]; await _notificationsPlugin.show(99, null, all[math.Random().nextInt(all.length)], _buildDoaaNotifDetails(all[0])); }),
      ListTile(leading: const Icon(Icons.timer_rounded, color: AppColors.accentGold), title: Text("تجربة بعد 10 ثواني ⏱️", style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold)), onTap: () async { Navigator.pop(ctx); final all = [
  "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
  "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ",
  "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ",
  "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ",
  "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ",
  "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ",
  "اللَّهُمَّ إِنَّكَ عَفُوٌّ تُحِبُّ الْعَفْوَ فَاعْفُ عَنِّي",
  "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ"
]; await _notificationsPlugin.zonedSchedule(98, null, all[math.Random().nextInt(all.length)], tz.TZDateTime.now(tz.local).add(const Duration(seconds: 10)), _buildDoaaNotifDetails(all[0]), androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle); }),
    ]))));
  }

  @override
  Widget build(BuildContext context) {
    final currentCategory = kDuaaCategories[_selectedCategoryIndex];
    final hDate = HijriCalendar.now();
    const hMonths = ['محرم', 'صفر', 'ربيع الأول', 'ربيع الثاني', 'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'];
    final hMonthName = hMonths[(hDate.hMonth - 1).clamp(0, 11)];
    final todayFormatted = _toWesternDigits('${hDate.hDay} $hMonthName ${hDate.hYear} هـ  •  ${DateFormat('yyyy/MM/dd', 'en_US').format(DateTime.now())}');

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 265,
          pinned: true,
          backgroundColor: AppColors.primaryDark,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [AppColors.primaryDark, AppColors.primaryEmerald], begin: Alignment.topRight, end: Alignment.bottomLeft)),
              padding: const EdgeInsets.fromLTRB(16, 46, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: _showCitySearchDialog,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.14), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.accentGold.withOpacity(0.6))),
                          child: Row(children: [const Icon(Icons.location_on, color: AppColors.accentGold, size: 16), const SizedBox(width: 4), Text(_cityName, style: GoogleFonts.cairo(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)), const Icon(Icons.keyboard_arrow_down, color: AppColors.accentGold, size: 18)]),
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                      onPressed: _showDoaaIntervalSheet,
                      tooltip: "تكرار رسائل الأدعية",
                      icon: const Icon(Icons.mark_chat_unread_rounded, color: AppColors.accentGold, size: 22),
                    ),
                    IconButton(
                            onPressed: _toggleNotifications,
                            tooltip: 'تنبيهات الصلاة',
                            icon: Icon(_notificationsEnabled ? Icons.notifications_active : Icons.notifications_off, color: _notificationsEnabled ? AppColors.accentGold : Colors.white54, size: 22),
                          ),
      
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(onTap: _showQiblaDialog, borderRadius: BorderRadius.circular(14), child: Container(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFE5C158), Color(0xFFC59B27)]), borderRadius: BorderRadius.circular(14)), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.explore, color: AppColors.primaryDark, size: 20), const SizedBox(width: 8), Text("اتجاه القبلة (${_toWesternDigits(_qiblaDirection.toStringAsFixed(0))}°)", style: GoogleFonts.cairo(color: AppColors.primaryDark, fontWeight: FontWeight.bold, fontSize: 14))]))),
                const SizedBox(height: 10),
                Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.accentGold.withOpacity(0.4))),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('المتبقي لصلاة $_nextPrayerName', style: GoogleFonts.cairo(color: AppColors.lightGold, fontSize: 12)),
                            Text(_remainingTimeText, style: GoogleFonts.cairo(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('التقويم اليومي', style: GoogleFonts.amiri(color: AppColors.accentGold, fontSize: 16, fontWeight: FontWeight.bold)),
                            Text(todayFormatted, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.25), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.accentGold.withOpacity(0.3))),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _prayerItem('الفجر', _formatTime(_prayerTimes.fajr)),
                        _prayerItem('الظهر', _formatTime(_prayerTimes.dhuhr)),
                        _prayerItem('العصر', _formatTime(_prayerTimes.asr)),
                        _prayerItem('المغرب', _formatTime(_prayerTimes.maghrib)),
                        _prayerItem('العشاء', _formatTime(_prayerTimes.isha)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const SizedBox(height: 10),
              _buildPrayerTrackerCard(),
              const SizedBox(height: 14),
              _buildTasbihCard(),
              const SizedBox(height: 20),
              Text('مكتبة الأذكار والأدعية', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primaryDark)),
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: kDuaaCategories.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(label: Text(kDuaaCategories[index].title), selected: _selectedCategoryIndex == index, selectedColor: AppColors.accentGold.withOpacity(0.35), onSelected: (_) => setState(() => _selectedCategoryIndex = index)),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              ...currentCategory.items.map((duaa) => _buildDuaaItemCard(duaa)),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _prayerItem(String name, String time) {
    return Column(children: [Text(name, style: const TextStyle(color: AppColors.lightGold, fontSize: 12)), const SizedBox(height: 4), Text(time, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13))]);
  }

  Widget _buildDuaaItemCard(String duaa) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.accentGold.withOpacity(0.35))),
      child: Column(
        children: [
          Text(duaa, textAlign: TextAlign.center, style: GoogleFonts.amiri(fontSize: 20, height: 1.7, color: AppColors.textDark, fontWeight: FontWeight.bold)),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(onPressed: () { Clipboard.setData(ClipboardData(text: duaa)); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم نسخ الذكر بنجاح', style: GoogleFonts.cairo()), duration: const Duration(seconds: 1))); }, icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.accentGold), label: Text('نسخ', style: GoogleFonts.cairo(color: AppColors.primaryDark, fontWeight: FontWeight.bold, fontSize: 13))),
              const SizedBox(width: 8),
              TextButton.icon(onPressed: () => widget.onDesignCardFromDuaa(duaa), icon: const Icon(Icons.auto_awesome, size: 18, color: AppColors.primaryEmerald), label: Text('صممها كبطاقة للمشاركة', style: GoogleFonts.cairo(color: AppColors.primaryEmerald, fontWeight: FontWeight.bold, fontSize: 13))),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildPrayerTrackerCard() {
    final items = [
      {'key': 'fajr', 'label': 'الفجر'},
      {'key': 'dhuhr', 'label': 'الظهر'},
      {'key': 'asr', 'label': 'العصر'},
      {'key': 'maghrib', 'label': 'المغرب'},
      {'key': 'isha', 'label': 'العشاء'},
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.accentGold.withOpacity(0.5))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('متابعة صلوات اليوم ✓', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.primaryDark)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: items.map((item) {
              final k = item['key']!;
              final done = _donePrayers[k] ?? false;
              return GestureDetector(
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  final todayKey = DateFormat('yyyy-MM-dd', 'en_US').format(DateTime.now());
                  setState(() => _donePrayers[k] = !done);
                  await prefs.setBool('done_${todayKey}_$k', !done);
                },
                child: Column(
                  children: [
                    Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? AppColors.primaryEmerald : Colors.grey, size: 28),
                    const SizedBox(height: 4),
                    Text(item['label']!, style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: done ? AppColors.primaryEmerald : AppColors.textDark)),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTasbihCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.primaryEmerald, AppColors.primaryDark]), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('المسبحة الإلكترونية', style: GoogleFonts.cairo(color: AppColors.lightGold, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              TextButton.icon(onPressed: () { HapticFeedback.mediumImpact(); setState(() => _tasbihCount = 0); }, icon: const Icon(Icons.refresh, color: Colors.white70, size: 18), label: const Text('تصفير العداد', style: TextStyle(color: Colors.white70, fontSize: 12))),
            ],
          ),
          GestureDetector(
            onTap: () { HapticFeedback.lightImpact(); setState(() => _tasbihCount++); },
            child: Container(width: 85, height: 85, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.12), border: Border.all(color: AppColors.accentGold, width: 2.5)), child: Center(child: Text(_toWesternDigits('$_tasbihCount'), style: GoogleFonts.cairo(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)))),
          ),
        ],
      ),
    );
  }
}
