import 'package:just_audio/just_audio.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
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

  @override
  void initState() {
    super.initState();
    _fetchSurahs();
  }

  Future<void> _fetchSurahs() async {
    try {
      final host = 'api.alquran' + '.cloud';
      final uri = Uri.https(host, '/v1/surah');
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        setState(() {
          _surahs = json.decode(res.body)['data'];
          _isLoading = false;
        });
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('القرآن الكريم', style: GoogleFonts.amiri(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.white)), backgroundColor: AppColors.primaryDark, centerTitle: true),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryEmerald))
          : ListView.separated(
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
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => SurahReaderScreen(surahNumber: s['number'], surahName: s['name'], onDesignCard: (text) { Navigator.pop(context); widget.onDesignCardFromVerse(text); })));
                  },
                );
              },
            ),
    );
  }
}

class SurahReaderScreen extends StatefulWidget {
  final int surahNumber;
  final String surahName;
  final Function(String) onDesignCard;
  const SurahReaderScreen({super.key, required this.surahNumber, required this.surahName, required this.onDesignCard});

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;

  @override
  void dispose() {
    _audioPlayer.dispose();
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
      await _audioPlayer.setUrl(url);
      _audioPlayer.play();
      setState(() => _isPlaying = true);
    }
  }
  List<dynamic> _ayahs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAyahs();
  }

  Future<void> _loadAyahs() async {
    try {
      final host = 'api.alquran' + '.cloud';
      final uri = Uri.https(host, '/v1/surah/${widget.surahNumber}');
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        setState(() {
          _ayahs = json.decode(res.body)['data']['ayahs'];
          _isLoading = false;
        });
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.surahName, style: GoogleFonts.amiri(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)), backgroundColor: AppColors.primaryDark, iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _toggleAudio,
            icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill, color: AppColors.accentGold, size: 30),
            tooltip: 'استماع للسورة',
          )
        ]),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryEmerald))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _ayahs.length,
              itemBuilder: (context, index) {
                final ayah = _ayahs[index];
                final text = ayah['text'];
                final num = ayah['numberInSurah'];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.accentGold.withOpacity(0.35))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('$text ﴿$num﴾', textAlign: TextAlign.justify, style: GoogleFonts.amiri(fontSize: 22, height: 1.9, color: AppColors.textDark, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(onPressed: () => widget.onDesignCard('﴿ $text ﴾\n[${widget.surahName}: $num]'), icon: const Icon(Icons.auto_awesome, size: 16, color: AppColors.primaryEmerald), label: Text('شارك الآية كبطاقة', style: GoogleFonts.cairo(fontSize: 12, color: AppColors.primaryEmerald, fontWeight: FontWeight.bold))),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
