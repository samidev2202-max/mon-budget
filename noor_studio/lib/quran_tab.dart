import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme.dart';

class QuranTab extends StatefulWidget {
  final Function(String verseText) onDesignCardFromVerse;
  const QuranTab({super.key, required this.onDesignCardFromVerse});

  @override
  State<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends State<QuranTab> {
  List<dynamic> _surahs = [];
  bool _isLoading = true;
  int? _savedSurahNum;
  String? _savedSurahName;
  int _savedPageIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadOfflineQuran();
    _loadBookmark();
  }

  Future<void> _loadBookmark() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _savedSurahNum = prefs.getInt('quran_bookmark_surah');
        _savedSurahName = prefs.getString('quran_bookmark_name');
        _savedPageIndex = prefs.getInt('quran_bookmark_page') ?? 0;
      });
    }
  }

  Future<void> _loadOfflineQuran() async {
    final raw = await rootBundle.loadString('assets/quran.json');
    if (mounted) {
      setState(() {
        _surahs = json.decode(raw);
        _isLoading = false;
      });
    }
  }

  void _openSurah(dynamic s, {int initialPage = 0}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SurahReaderScreen(
          surahNumber: s['number'],
          surahName: s['name'],
          ayahs: s['ayahs'],
          initialPage: initialPage,
          onDesignCard: (text) {
            Navigator.pop(context);
            widget.onDesignCardFromVerse(text);
          },
        ),
      ),
    ).then((_) => _loadBookmark());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('القرآن الكريم', style: GoogleFonts.amiri(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.white)), backgroundColor: AppColors.primaryDark, centerTitle: true),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryEmerald))
          : Column(
              children: [
                if (_savedSurahNum != null && _savedSurahName != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: InkWell(
                      onTap: () {
                        final target = _surahs.firstWhere((e) => e['number'] == _savedSurahNum, orElse: () => null);
                        if (target != null) _openSurah(target, initialPage: _savedPageIndex);
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppColors.primaryDark, AppColors.primaryEmerald]),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.accentGold, width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.bookmark_rounded, color: AppColors.accentGold, size: 28),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('متابعة القراءة من حيث توقفت', style: GoogleFonts.cairo(color: AppColors.lightGold, fontSize: 12, fontWeight: FontWeight.bold)),
                                    Text('$_savedSurahName • صفحة ${_savedPageIndex + 1}', style: GoogleFonts.amiri(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                            const Icon(Icons.arrow_forward_ios, color: AppColors.accentGold, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: _surahs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final s = _surahs[index];
                      return ListTile(
                        leading: CircleAvatar(backgroundColor: AppColors.primaryEmerald.withOpacity(0.12), child: Text('${s['number']}', style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.bold, fontSize: 13))),
                        title: Text(s['name'], style: GoogleFonts.amiri(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                        subtitle: Text('${s['revelationType'] == 'Meccan' ? 'مكية' : 'مدنية'} • ${s['numberOfAyahs']} آية', style: const TextStyle(fontSize: 12)),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: AppColors.accentGold),
                        onTap: () => _openSurah(s),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class SurahReaderScreen extends StatefulWidget {
  final int surahNumber;
  final String surahName;
  final List<dynamic> ayahs;
  final int initialPage;
  final Function(String) onDesignCard;
  const SurahReaderScreen({super.key, required this.surahNumber, required this.surahName, required this.ayahs, this.initialPage = 0, required this.onDesignCard});

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  late PageController _pageController;
  late List<List<dynamic>> _pages;
  int _currentPage = 0;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _pages = _paginateAyahs(widget.ayahs);
    _currentPage = widget.initialPage.clamp(0, _pages.length - 1);
    _pageController = PageController(initialPage: _currentPage);
    _saveBookmark(_currentPage, showNotice: false);
  }

  List<List<dynamic>> _paginateAyahs(List<dynamic> ayahs) {
    final List<List<dynamic>> pages = [];
    List<dynamic> current = [];
    int charCount = 0;
    for (final a in ayahs) {
      final len = a['text'].toString().length + 8;
      if (charCount + len > 520 && current.isNotEmpty) {
        pages.add(current);
        current = [];
        charCount = 0;
      }
      current.add(a);
      charCount += len;
    }
    if (current.isNotEmpty) pages.add(current);
    return pages;
  }

  Future<void> _saveBookmark(int pageIndex, {bool showNotice = true}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('quran_bookmark_surah', widget.surahNumber);
    await prefs.setString('quran_bookmark_name', widget.surahName);
    await prefs.setInt('quran_bookmark_page', pageIndex);
    if (showNotice && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم حفظ علامة التوقف: ${widget.surahName} - صفحة ${pageIndex + 1}', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.primaryEmerald,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
      setState(() => _isPlaying = false);
    } else {
      final numStr = widget.surahNumber.toString().padLeft(3, '0');
      final host = 'server8.mp3' + 'quran' + '.net';
      final url = 'https://' + host + '/afs/' + numStr + '.mp3';
      try {
        await _audioPlayer.setUrl(url);
        _audioPlayer.play();
        setState(() => _isPlaying = true);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تشغيل التلاوة، تأكد من الاتصال بالإنترنت')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.surahName, style: GoogleFonts.amiri(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppColors.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: () => _saveBookmark(_currentPage, showNotice: true),
            icon: const Icon(Icons.bookmark_add_rounded, color: AppColors.accentGold, size: 28),
            tooltip: 'حفظ علامة التوقف',
          ),
          IconButton(
            onPressed: _toggleAudio,
            icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill, color: AppColors.accentGold, size: 30),
            tooltip: 'استماع للسورة',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _pages.length,
              onPageChanged: (idx) {
                setState(() => _currentPage = idx);
                _saveBookmark(idx, showNotice: false);
              },
              itemBuilder: (context, pageIdx) {
                final pageAyahs = _pages[pageIdx];
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.accentGold.withOpacity(0.65), width: 1.8),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(widget.surahName, style: GoogleFonts.amiri(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primaryEmerald)),
                            Text('صفحة ${pageIdx + 1} من ${_pages.length}', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accentGold)),
                          ],
                        ),
                        const Divider(height: 18),
                        Expanded(
                          child: SingleChildScrollView(
                            child: RichText(
                              textAlign: TextAlign.justify,
                              textDirection: TextDirection.rtl,
                              text: TextSpan(
                                children: pageAyahs.expand((ayah) {
                                  final text = ayah['text'].toString();
                                  final num = ayah['numberInSurah'];
                                  return [
                                    TextSpan(
                                      text: "$text ",
                                      style: GoogleFonts.amiri(fontSize: 23, height: 2.05, color: AppColors.textDark),
                                      recognizer: TapGestureRecognizer()
                                        ..onTap = () => widget.onDesignCard("$text ﴿$num﴾\n[${widget.surahName}]"),
                                    ),
                                    TextSpan(
                                      text: " ﴿$num﴾ ",
                                      style: GoogleFonts.amiri(fontSize: 19, height: 2.05, color: AppColors.accentGold, fontWeight: FontWeight.bold),
                                    ),
                                  ];
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: _currentPage > 0 ? () => _pageController.previousPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut) : null,
                  icon: const Icon(Icons.arrow_back_ios, size: 16),
                  label: Text('الصفحة السابقة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                ),
                Text('${_currentPage + 1} / ${_pages.length}', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                TextButton.icon(
                  onPressed: _currentPage < _pages.length - 1 ? () => _pageController.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut) : null,
                  icon: const Icon(Icons.arrow_forward_ios, size: 16),
                  label: Text('الصفحة التالية', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
