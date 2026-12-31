import 'package:flutter/gestures.dart';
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
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.accentGold.withOpacity(0.55), width: 1.5),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Column(
                  children: [
                    Text(
                      "اضغط على أي آية لمشاركتها كبطاقة ✨",
                      style: GoogleFonts.cairo(fontSize: 12, color: AppColors.primaryEmerald, fontWeight: FontWeight.w600),
                    ),
                    const Divider(height: 24),
                    RichText(
                      textAlign: TextAlign.justify,
                      textDirection: TextDirection.rtl,
                      text: TextSpan(
                        children: _ayahs.expand<InlineSpan>((ayah) {
                          final text = ayah['text'].toString();
                          final num = ayah['numberInSurah'];
                          return [
                            TextSpan(
                              text: "$text ",
                              style: GoogleFonts.amiri(fontSize: 24, height: 2.1, color: AppColors.textDark),
                              recognizer: TapGestureRecognizer()
                                ..onTap = () => widget.onDesignCard("$text ﴿$num﴾\n[${widget.surahName}]"),
                            ),
                            TextSpan(
                              text: " ﴿$num﴾ ",
                              style: GoogleFonts.amiri(fontSize: 20, height: 2.1, color: AppColors.accentGold, fontWeight: FontWeight.bold),
                            ),
                          ];
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
