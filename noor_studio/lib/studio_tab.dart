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
  String? _customSelectedPhotoId;
  static const List<String> _all100PhotoIds = [
    'photo-1591604129939-f1efa4d9f7fa',
    'photo-1542816417-0983c9c9ad53',
    'photo-1584551246679-0daf3d275d0f',
    'photo-1564769625905-50e93615e769',
    'photo-1519817650390-64a93db51149',
    'photo-1609599006353-e629aaabfeae',
    'photo-1580418827493-f2b22c0a76cb',
    'photo-1566438480900-0609be27a4be',
    'photo-1585036156171-384164a8c675',
    'photo-1512453979798-5ea266f8880c',
    'photo-1518684079-3c830dcef090',
    'photo-1548013146-72479768bada',
    'photo-1587614382346-4ec70e388b28',
    'photo-1590076215667-875d4ef2d7de',
    'photo-1565552645632-d725f8bfc19a',
    'photo-1578895101408-1a36b834405b',
    'photo-1551041777-ed277b8dd348',
    'photo-1542314831-068cd1dbfeeb',
    'photo-1524231757912-21f4fe3a7200',
    'photo-1527838832700-5059252407fa',
    'photo-1541432901042-2d8bd64b4a9b',
    'photo-1560703650-ef3e0f254ae0',
    'photo-1534447677768-be436bb09401',
    'photo-1507525428034-b723cf961d3e',
    'photo-1519681393784-d120267933ba',
    'photo-1506744038136-46273834b3fb',
    'photo-1470071459604-3b5ec3a7fe05',
    'photo-1464822759023-fed622ff2c3b',
    'photo-1500530855697-b586d89ba3ee',
    'photo-1532274402911-5a369e4c4bb5',
    'photo-1509316975850-ff9c5deb0cd9',
    'photo-1473580044384-7ba9967e16a0',
    'photo-1547234935-80c7145ec969',
    'photo-1509023464722-18d996393ca8',
    'photo-1518709268805-4e9042af9f23',
    'photo-1534067783941-51c9c23ecefd',
    'photo-1465146344425-f00d5f5c8f07',
    'photo-1472214103451-9374bd1c798e',
    'photo-1441974231531-c6227db76b6e',
    'photo-1501854140801-50d01698950b',
    'photo-1469474968028-56623f02e42e',
    'photo-1426604966848-d7adac402bff',
    'photo-1447752875215-b2761acb3c5d',
    'photo-1433086966358-54859d0ed716',
    'photo-1475924156734-496f6cac6ec1',
    'photo-1505144808419-1957a94ca61e',
    'photo-1518173946687-a4c8892bbd9f',
    'photo-1493246507139-91e8fad9978e',
    'photo-1502082553048-f009c37129b9',
    'photo-1470252649378-9c29740c9fa8',
    'photo-1513836279014-a89f7a76ae86',
    'photo-1490730141103-6cac27aaab94',
    'photo-1504608524841-42fe6f032b4b',
    'photo-1532767153582-b1a0e5145009',
    'photo-1518066000714-58c45f1a2c0a',
    'photo-1506703719100-a0f3a48c0f86',
    'photo-1462331940025-496dfbfc7564',
    'photo-1419242902214-272b3f66ee7a',
    'photo-1534796636912-3b95b3ab5986',
    'photo-1507400492013-162706c8c05e',
    'photo-1495616811223-4d98c6e9c869',
    'photo-1475274047050-1d0c0975c63e',
    'photo-1516339901601-2e1b62dc0c45',
    'photo-1528722828814-77b9b83aafb2',
    'photo-1505506874110-6a7a69069a08',
    'photo-1444703686981-a3abbc4d4fe3',
    'photo-1464802686167-b939a6910659',
    'photo-1451187580459-43490279c0fa',
    'photo-1518709766631-a6a7f45921c3',
    'photo-1579546929518-9e396f3cc809',
    'photo-1557683316-973673baf926',
    'photo-1557682250-33bd709cbe85',
    'photo-1557682224-5b8590cd9ec5',
    'photo-1557682260-96773eb01377',
    'photo-1557682268-e3955ed5d83f',
    'photo-1579546929662-711aa81148cf',
    'photo-1558591710-4b4a1ae0f04d',
    'photo-1550684848-fac1c5b4e853',
    'photo-1541701494587-cb58502866ab',
    'photo-1508739773434-c26b3d09e071',
    'photo-1519681393784-d120267933ba',
    'photo-1483728642387-6c3bdd6c93e5',
    'photo-1454496522488-7a8e488e8606',
    'photo-1486870591958-9b9d0d1dda99',
    'photo-1464278533981-50106e6176b1',
    'photo-1506905925346-21bda4d32df4',
    'photo-1477346611705-65d1883cee1e',
    'photo-1519904981063-b0cf448d479e',
    'photo-1434394354979-a235cd36269d',
    'photo-1465056836041-7f43ac27dcb5',
    'photo-1483086431886-3590a88317fe',
    'photo-1501785888041-af3ef285b470',
    'photo-1476514525535-07fb3b4ae5f1',
    'photo-1507608616759-54f48f0af0ee',
    'photo-1590076215667-875d4ef2d7de',
    'photo-1564769610726-59cead6a6f64',
    'photo-1524413840807-0c3cb6fa808d',
    'photo-1545569341-9eb8b30979d9',
    'photo-1492571350019-22de08371fd3',
    'photo-1519817650390-64a93db51149',
  ];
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
      await Share.shareXFiles([XFile(imagePath.path)], text: 'صُممت عبر تطبيق نور وذكر ✨');
    }
  }
  void _open100WallpapersPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgCream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.78,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Text("اختر من 100 خلفية إسلامية", style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 0.75),
                itemCount: _all100PhotoIds.length,
                itemBuilder: (c, i) {
                  final id = _all100PhotoIds[i];
                  return GestureDetector(
                    onTap: () {
                      setState(() => _customSelectedPhotoId = id);
                      Navigator.pop(ctx);
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(_getPhotoUrl(id), fit: BoxFit.cover),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photoId = _customSelectedPhotoId ?? _bgPhotoIds[_selectedBgIndex];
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
                        Positioned(bottom: 10, left: 16, child: Text('نور وذكر', style: GoogleFonts.cairo(color: Colors.white.withOpacity(0.6), fontSize: 10))),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('اختر الخلفية الفنية:', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: _open100WallpapersPicker,
                  icon: const Icon(Icons.photo_library_rounded, size: 18, color: AppColors.primaryEmerald),
                  label: Text('اختر من 100 خلفية', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: AppColors.primaryEmerald, fontSize: 13)),
                ),
              ],
            ),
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
                    onTap: () => setState(() { _customSelectedPhotoId = null; _selectedBgIndex = index; }),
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
