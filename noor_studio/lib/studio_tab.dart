import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:screenshot/screenshot.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'theme.dart';

class CardStudioTab extends StatefulWidget {
  final String? initialMessage;
  const CardStudioTab({super.key, this.initialMessage});

  @override
  State<CardStudioTab> createState() => _CardStudioTabState();
}

class _CardStudioTabState extends State<CardStudioTab> {
  final ScreenshotController _screenshotController = ScreenshotController();
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();

  String _selectedMessage = 'جُمُعَةٌ مُبَارَكَةٌ\nطَيَّبَ اللَّهُ أَيَّامَكُمْ بِالْخَيْرِ وَالْبَرَكَةِ';
  String _senderName = '';
  int _selectedBgIndex = 0;
  int _selectedFontIndex = 0;
  int _frameStyleIndex = 0;
  bool _removeWatermark = false;
  bool _isStoryFormat = false;
  RewardedAd? _rewardedAd;

  final List<Map<String, String>> _presets = [
    {'title': 'جمعة مباركة', 'text': 'جُمُعَةٌ مُبَارَكَةٌ\nطَيَّبَ اللَّهُ أَيَّامَكُمْ بِالْخَيْرِ وَالْبَرَكَةِ'},
    {'title': 'عيد مبارك', 'text': 'عِيدٌ مُبَارَكٌ\nتَقَبَّلَ اللَّهُ مِنَّا وَمِنْكُمْ صَالِحَ الْأَعْمَالِ'},
    {'title': 'رمضان كريم', 'text': 'رَمَضَانُ كَرِيمٌ\nمُبَارَكٌ عَلَيْكُمُ الشَّهْرُ الْفَضِيلُ'},
    {'title': 'تهنئة زواج', 'text': 'بَارَكَ اللَّهُ لَكُمَا وَبَارَكَ عَلَيْكُمَا\nوَجَمَعَ بَيْنَكُمَا فِي خَيْرٍ'},
    {'title': 'مولود جديد', 'text': 'بُورِكَ لَكُمَا فِي الْمَوْهُوبِ\nوَشَكَرْتُمُ الْوَاهِبَ وَبَلَغَ أَشُدَّهُ'},
    {'title': 'دعاء شفاء', 'text': 'أَسْأَلُ اللَّهَ الْعَظِيمَ رَبَّ الْعَرْشِ الْعَظِيمِ\nأَنْ يَشْفِيَكَ شِفَاءً لَا يُغَادِرُ سَقَمًا'},
    {'title': 'صباح الخير', 'text': 'صَبَاحُ الْخَيْرِ وَالْبَرَكَةِ\nجَعَلَ اللَّهُ يَوْمَكُمْ مَلِيئًا بِالْفَرَحِ'},
  ];

  // Arrière-plans artistiques (Photos islamiques HD + Dégradés)
  final List<String?> _bgPhotoIds = [
    'photo-1591604129939-f1efa4d9f7fa', // Kaaba illuminée
    'photo-1542816417-0983c9c9ad53', // Lanternes orientales
    'photo-1584551246679-0daf3d275d0f', // Motifs géométriques dorés
    'photo-1564769625905-50e93615e769', // Mosquée au coucher du soleil
    'photo-1519817650390-64a93db51149', // Croissant et ciel étoilé
    'photo-1548013146-72479768bada', // Architecture islamique
    null, // Dégradé Émeraude Royal
    null, // Dégradé Nuit Dorée
  ];

  String _getPhotoUrl(String id) {
    final host = 'images.un' + 'splash' + '.com';
    return 'https://$host/$id?w=800&q=85';
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialMessage != null && widget.initialMessage!.isNotEmpty) {
      _selectedMessage = widget.initialMessage!;
    }
    _messageController.text = _selectedMessage;
    _loadRewardedAd();
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917',
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (error) => _rewardedAd = null,
      ),
    );
  }

  TextStyle _getSelectedFontStyle() {
    const shadows = [Shadow(color: Colors.black87, blurRadius: 8, offset: Offset(0, 2))];
    switch (_selectedFontIndex) {
      case 0:
        return GoogleFonts.amiri(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white, height: 1.5, shadows: shadows);
      case 1:
        return GoogleFonts.arefRuqaa(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white, height: 1.5, shadows: shadows);
      default:
        return GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white, height: 1.5, shadows: shadows);
    }
  }

  void _unlockWatermarkWithAd() {
    if (_rewardedAd != null) {
      _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          setState(() => _removeWatermark = true);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إزالة العلامة المائية بنجاح!')));
        },
      );
      _loadRewardedAd();
    } else {
      setState(() => _removeWatermark = true);
    }
  }

  Future<void> _shareCard() async {
    final Uint8List? imageBytes = await _screenshotController.capture(pixelRatio: 3.0);
    if (imageBytes != null) {
      final directory = await getTemporaryDirectory();
      final imagePath = await File('${directory.path}/noor_card.png').create();
      await imagePath.writeAsBytes(imageBytes);
      await Share.shareXFiles([XFile(imagePath.path)], text: 'صُممت عبر تطبيق نور ستوديو ✨');
    }
  }
  @override
  Widget build(BuildContext context) {
    final photoId = _bgPhotoIds[_selectedBgIndex];
    return Scaffold(
      appBar: AppBar(
        title: Text('استوديو البطاقات الإبداعي', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppColors.primaryDark,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Screenshot(
                controller: _screenshotController,
                child: Container(
                  width: _isStoryFormat ? 270 : 330,
                  height: _isStoryFormat ? 460 : 330,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.accentGold, width: _frameStyleIndex == 2 ? 0 : 3),
                    gradient: photoId == null
                        ? LinearGradient(
                            colors: _selectedBgIndex == 6
                                ? [const Color(0xFF062C22), const Color(0xFF146B52)]
                                : [const Color(0xFF1A1A2E), const Color(0xFF8C6239)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          )
                        : null,
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (photoId != null)
                        Image.network(_getPhotoUrl(photoId), fit: BoxFit.cover),
                      // Voile sombre dégradé pour faire ressortir la calligraphie blanche et dorée
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.black.withOpacity(0.55), Colors.black.withOpacity(0.35), Colors.black.withOpacity(0.65)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      // Cadres décoratifs selon le style choisi
                      if (_frameStyleIndex == 0)
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.accentGold.withOpacity(0.75), width: 1.5),
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      if (_frameStyleIndex == 1)
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.white.withOpacity(0.6), width: 2),
                              borderRadius: BorderRadius.circular(40),
                            ),
                          ),
                        ),
                      // Contenu texte de la carte
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.auto_awesome, color: AppColors.accentGold, size: 28),
                              const SizedBox(height: 12),
                              Text(_selectedMessage, textAlign: TextAlign.center, style: _getSelectedFontStyle()),
                              if (_senderName.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryDark.withOpacity(0.75),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.accentGold.withOpacity(0.6)),
                                  ),
                                  child: Text(_senderName, style: GoogleFonts.cairo(color: AppColors.lightGold, fontSize: 13, fontWeight: FontWeight.bold)),
                                ),
                              ]
                            ],
                          ),
                        ),
                      ),
                      if (!_removeWatermark)
                        Positioned(bottom: 10, left: 16, child: Text('نور ستوديو', style: GoogleFonts.cairo(color: Colors.white.withOpacity(0.6), fontSize: 10))),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(label: const Text('مربع (1:1)'), selected: !_isStoryFormat, onSelected: (_) => setState(() => _isStoryFormat = false)),
                const SizedBox(width: 10),
                ChoiceChip(label: const Text('ستوري واتساب (9:16)'), selected: _isStoryFormat, onSelected: (_) => setState(() => _isStoryFormat = true)),
              ],
            ),
            const SizedBox(height: 10),
            Text('اختر الخلفية الفنية:', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 54,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _bgPhotoIds.length,
                itemBuilder: (context, index) {
                  final id = _bgPhotoIds[index];
                  final isSelected = _selectedBgIndex == index;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedBgIndex = index),
                    child: Container(
                      margin: const EdgeInsets.only(left: 10),
                      width: 54,
                      height: 54,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isSelected ? AppColors.accentGold : Colors.grey.shade400, width: isSelected ? 3 : 1),
                        gradient: id == null
                            ? LinearGradient(colors: index == 6 ? [const Color(0xFF062C22), const Color(0xFF146B52)] : [const Color(0xFF1A1A2E), const Color(0xFF8C6239)])
                            : null,
                      ),
                      child: id != null ? Image.network(_getPhotoUrl(id), fit: BoxFit.cover) : const Icon(Icons.gradient, color: Colors.white),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            Text('قوالب جاهزة:', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _presets.length,
                itemBuilder: (context, index) {
                  final item = _presets[index];
                  final isSelected = _selectedMessage == item['text'];
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(item['title']!),
                      selected: isSelected,
                      selectedColor: AppColors.accentGold.withOpacity(0.35),
                      onSelected: (_) {
                        setState(() {
                          _selectedMessage = item['text']!;
                          _messageController.text = item['text']!;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _messageController,
              maxLines: 3,
              decoration: InputDecoration(labelText: 'اكتب نص البطاقة بحرية', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
              onChanged: (val) => setState(() => _selectedMessage = val),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(labelText: 'توقيعك أو اسم المرسل إليه (اختياري)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
              onChanged: (val) => setState(() => _senderName = val),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                DropdownButton<int>(
                  value: _frameStyleIndex,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('إطار ملكي ذهبي')),
                    DropdownMenuItem(value: 1, child: Text('إطار مقوّس عصري')),
                    DropdownMenuItem(value: 2, child: Text('بدون إطار')),
                  ],
                  onChanged: (val) => setState(() => _frameStyleIndex = val ?? 0),
                ),
                DropdownButton<int>(
                  value: _selectedFontIndex,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('خط أميري')),
                    DropdownMenuItem(value: 1, child: Text('خط الرقعة')),
                    DropdownMenuItem(value: 2, child: Text('خط كايرو')),
                  ],
                  onChanged: (val) => setState(() => _selectedFontIndex = val ?? 0),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!_removeWatermark)
              OutlinedButton.icon(
                onPressed: _unlockWatermarkWithAd,
                icon: const Icon(Icons.play_circle_fill, color: AppColors.primaryEmerald),
                label: const Text('إزالة العلامة المائية مجاناً (شاهد إعلان)'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), side: const BorderSide(color: AppColors.primaryEmerald), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _shareCard,
              icon: const Icon(Icons.share, color: Colors.white),
              label: Text('مشاركة البطاقة عبر واتساب', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ],
        ),
      ),
    );
  }
}
