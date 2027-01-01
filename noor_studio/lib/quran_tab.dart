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
  int? _savedPage;
  String? _savedSurahName;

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
        _savedPage = prefs.getInt('mushaf_bookmark_page');
        _savedSurahName = prefs.getString('mushaf_bookmark_surah');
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

  void _openMushaf({int? targetSurahNumber, int? targetPage}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MushafReaderScreen(
          surahs: _surahs,
          initialSurahNumber: targetSurahNumber,
          initialPage: targetPage,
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
                if (_savedPage != null && _savedSurahName != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: InkWell(
                      onTap: () => _openMushaf(targetPage: _savedPage),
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
                                    Text('متابعة القراءة المحفوظة', style: GoogleFonts.cairo(color: AppColors.lightGold, fontSize: 12, fontWeight: FontWeight.bold)),
                                    Text('$_savedSurahName • صفحة ${_savedPage! + 1}', style: GoogleFonts.amiri(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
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
                        onTap: () => _openMushaf(targetSurahNumber: s['number']),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class MushafReaderScreen extends StatefulWidget {
  final List<dynamic> surahs;
  final int? initialSurahNumber;
  final int? initialPage;
  final Function(String) onDesignCard;
  const MushafReaderScreen({super.key, required this.surahs, this.initialSurahNumber, this.initialPage, required this.onDesignCard});

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  PageController? _pageController;
  List<List<Map<String, dynamic>>> _pages = [];
  Map<int, int> _surahStartPage = {};
  int _currentPage = 0;
  bool _isPlaying = false;
  int? _playingSurahNum;
  int _lastCapacity = 0;

  double _measureItemsHeight(List<Map<String, dynamic>> items, double maxWidth) {
    double headersHeight = 0;
    final List<InlineSpan> spans = [];
    for (final it in items) {
      if (it['type'] == 'header') {
        headersHeight += 48.0;
      } else {
        spans.add(TextSpan(
          text: "${it['text']} ",
          style: GoogleFonts.amiriQuran(fontSize: 21.0, height: 1.95, color: AppColors.textDark),
        ));
        spans.add(TextSpan(
          text: " ﴿${it['num']}﴾ ",
          style: GoogleFonts.amiri(fontSize: 17.0, height: 1.95, color: AppColors.accentGold, fontWeight: FontWeight.bold),
        ));
      }
    }
    if (spans.isEmpty) return headersHeight;
    final tp = TextPainter(
      text: TextSpan(children: spans),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: maxWidth);
    return headersHeight + tp.height;
  }

  String _lastDims = '';

  void _buildMushafPages(double maxWidth, double maxHeight) {
    final dimsKey = '${maxWidth.round()}x${maxHeight.round()}';
    if (_lastDims == dimsKey && _pages.isNotEmpty) return;
    _lastDims = dimsKey;

    final List<List<Map<String, dynamic>>> allPages = [];
    final Map<int, int> startMap = {};
    List<Map<String, dynamic>> current = [];

    for (final s in widget.surahs) {
      final int sNum = s['number'];
      final String sName = s['name'];
      final List<dynamic> ayahs = s['ayahs'];

      final headerItem = {'type': 'header', 'surahNumber': sNum, 'surahName': sName};
      final testWithFirst = [...current, headerItem];
      if (ayahs.isNotEmpty) {
        testWithFirst.add({'type': 'ayah', 'surahNumber': sNum, 'surahName': sName, 'text': ayahs[0]['text'].toString(), 'num': ayahs[0]['numberInSurah']});
      }
      if (current.isNotEmpty && _measureItemsHeight(testWithFirst, maxWidth) > maxHeight) {
        allPages.add(current);
        current = [];
      }

      startMap[sNum] = allPages.length;
      current.add(headerItem);

      for (final a in ayahs) {
        final item = {'type': 'ayah', 'surahNumber': sNum, 'surahName': sName, 'text': a['text'].toString(), 'num': a['numberInSurah']};
        if (current.isNotEmpty && _measureItemsHeight([...current, item], maxWidth) > maxHeight) {
          allPages.add(current);
          current = [item];
        } else {
          current.add(item);
        }
      }
    }
    if (current.isNotEmpty) allPages.add(current);

    _pages = allPages;
    _surahStartPage = startMap;

    int target = 0;
    if (widget.initialPage != null) {
      target = widget.initialPage!.clamp(0, _pages.length - 1);
    } else if (widget.initialSurahNumber != null) {
      target = (_surahStartPage[widget.initialSurahNumber!] ?? 0).clamp(0, _pages.length - 1);
    }
    _currentPage = target;
    _pageController?.dispose();
    _pageController = PageController(initialPage: _currentPage);
  }

  String _getSurahNameAtPage(int pageIdx) {
    if (_pages.isEmpty) return '';
    final items = _pages[pageIdx.clamp(0, _pages.length - 1)];
    return items.first['surahName'] ?? '';
  }

  int _getSurahNumAtPage(int pageIdx) {
    if (_pages.isEmpty) return 1;
    final items = _pages[pageIdx.clamp(0, _pages.length - 1)];
    return items.first['surahNumber'] ?? 1;
  }

  Future<void> _saveBookmark(int pageIndex) async {
    final prefs = await SharedPreferences.getInstance();
    final sName = _getSurahNameAtPage(pageIndex);
    await prefs.setInt('mushaf_bookmark_page', pageIndex);
    await prefs.setString('mushaf_bookmark_surah', sName);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم حفظ علامة التوقف: $sName - صفحة ${pageIndex + 1}', style: GoogleFonts.cairo()),
          backgroundColor: AppColors.primaryEmerald,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    final currentSurah = _getSurahNumAtPage(_currentPage);
    if (_isPlaying && _playingSurahNum == currentSurah) {
      await _audioPlayer.pause();
      setState(() => _isPlaying = false);
    } else {
      final numStr = currentSurah.toString().padLeft(3, '0');
      final host = 'server8.mp3' + 'quran' + '.net';
      final url = 'https://' + host + '/afs/' + numStr + '.mp3';
      try {
        await _audioPlayer.setUrl(url);
        _audioPlayer.play();
        setState(() {
          _isPlaying = true;
          _playingSurahNum = currentSurah;
        });
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تشغيل التلاوة، تأكد من الاتصال بالإنترنت')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double usableHeight = (constraints.maxHeight - 165).clamp(320, 950);
        final double usableWidth = (constraints.maxWidth - 52).clamp(240, 620);

        _buildMushafPages(usableWidth, usableHeight);
        final activeSurahName = _getSurahNameAtPage(_currentPage);

        return Scaffold(
          appBar: AppBar(
            title: Text(activeSurahName, style: GoogleFonts.amiri(fontSize: 23, fontWeight: FontWeight.bold, color: Colors.white)),
            backgroundColor: AppColors.primaryDark,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              IconButton(
                onPressed: () => _saveBookmark(_currentPage),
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
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  itemBuilder: (context, pageIdx) {
                    final items = _pages[pageIdx];
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.accentGold.withOpacity(0.75), width: 1.8),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(items.first['surahName'], style: GoogleFonts.amiri(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primaryEmerald)),
                                Text('صفحة ${pageIdx + 1} من ${_pages.length}', style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accentGold)),
                              ],
                            ),
                            const Divider(height: 10),
                            Expanded(
                              child: RichText(
                                textAlign: TextAlign.justify,
                                textDirection: TextDirection.rtl,
                                text: TextSpan(
                                  children: items.expand<InlineSpan>((it) {
                                    if (it['type'] == 'header') {
                                      return [
                                        WidgetSpan(
                                          alignment: PlaceholderAlignment.middle,
                                          child: Container(
                                            width: double.infinity,
                                            margin: const EdgeInsets.symmetric(vertical: 4),
                                            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(colors: [AppColors.primaryDark, AppColors.primaryEmerald]),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(color: AppColors.accentGold, width: 1.2),
                                            ),
                                            child: Text(
                                              it['surahName'],
                                              textAlign: TextAlign.center,
                                              style: GoogleFonts.amiri(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.lightGold),
                                            ),
                                          ),
                                        ),
                                      ];
                                    }
                                    final text = it['text'].toString();
                                    final num = it['num'];
                                    final sName = it['surahName'];
                                    return [
                                      TextSpan(
                                        text: "$text ",
                                        style: GoogleFonts.amiriQuran(fontSize: 21.0, height: 1.95, color: AppColors.textDark),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () => widget.onDesignCard("$text ﴿$num﴾\n[$sName]"),
                                      ),
                                      TextSpan(
                                        text: " ﴿$num﴾ ",
                                        style: GoogleFonts.amiri(fontSize: 17.0, height: 1.95, color: AppColors.accentGold, fontWeight: FontWeight.bold),
                                      ),
                                    ];
                                  }).toList(),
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
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: _currentPage > 0 ? () => _pageController?.previousPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut) : null,
                      icon: const Icon(Icons.arrow_back_ios, size: 15),
                      label: Text('السابقة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                    Text('${_currentPage + 1} / ${_pages.length}', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 13)),
                    TextButton.icon(
                      onPressed: _currentPage < _pages.length - 1 ? () => _pageController?.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut) : null,
                      icon: const Icon(Icons.arrow_forward_ios, size: 15),
                      label: Text('التالية', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
