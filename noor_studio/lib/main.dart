import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'theme.dart';
import 'daily_tab.dart';
import 'quran_tab.dart';
import 'studio_tab.dart';
import 'wallpapers_tab.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await MobileAds.instance.initialize(); } catch (e) { debugPrint("AdMob error: $e"); }
    runApp(const NoorStudioApp());
}

class NoorStudioApp extends StatelessWidget {
  const NoorStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نور وذكر',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'SA'),
      supportedLocales: const [Locale('ar', 'SA')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.bgCream,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primaryEmerald, primary: AppColors.primaryEmerald, secondary: AppColors.accentGold),
        textTheme: GoogleFonts.cairoTextTheme(),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  String? _sharedTextToStudio;
  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  @override
  void initState() {
    super.initState();
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-3940256099942544/6300978111',
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _isBannerLoaded = true),
        onAdFailedToLoad: (ad, error) => ad.dispose(),
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  void _openStudioWithText(String text) {
    setState(() {
      _sharedTextToStudio = text;
      _currentIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DailyCompanionTab(onDesignCardFromDuaa: _openStudioWithText),
      QuranTab(onDesignCardFromVerse: _openStudioWithText),
      CardStudioTab(key: ValueKey(_sharedTextToStudio), initialMessage: _sharedTextToStudio),
      const WallpapersTab(),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isBannerLoaded && _bannerAd != null)
            SizedBox(width: _bannerAd!.size.width.toDouble(), height: _bannerAd!.size.height.toDouble(), child: AdWidget(ad: _bannerAd!)),
          NavigationBar(
            selectedIndex: _currentIndex,
            backgroundColor: Colors.white,
            indicatorColor: AppColors.accentGold.withOpacity(0.25),
            onDestinationSelected: (index) => setState(() => _currentIndex = index),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.mosque_outlined), selectedIcon: Icon(Icons.mosque, color: AppColors.primaryEmerald), label: 'الصلاة'),
              NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book, color: AppColors.primaryEmerald), label: 'القرآن'),
              NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome, color: AppColors.primaryEmerald), label: 'البطاقات'),
              NavigationDestination(icon: Icon(Icons.wallpaper_outlined), selectedIcon: Icon(Icons.wallpaper, color: AppColors.primaryEmerald), label: 'خلفيات'),
            ],
          ),
        ],
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainNavigationScreen()));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primaryEmerald,
                border: Border.all(color: AppColors.accentGold, width: 3),
                boxShadow: [BoxShadow(color: AppColors.accentGold.withOpacity(0.35), blurRadius: 24)],
              ),
              child: const Icon(Icons.mosque_rounded, color: AppColors.accentGold, size: 64),
            ),
            const SizedBox(height: 22),
            Text('نور وذكر', style: GoogleFonts.amiri(fontSize: 36, fontWeight: FontWeight.bold, color: AppColors.lightGold)),
            const SizedBox(height: 6),
            Text('رفيقك اليومي للقرآن والصلاة والأذكار', style: GoogleFonts.cairo(fontSize: 13, color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}
