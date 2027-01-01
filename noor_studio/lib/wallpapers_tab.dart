import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'theme.dart';

class WallpapersTab extends StatefulWidget {
  const WallpapersTab({super.key});

  @override
  State<WallpapersTab> createState() => _WallpapersTabState();
}

class _WallpapersTabState extends State<WallpapersTab> {
  final List<String> _photoIds = const [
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

  bool _isSharing = false;

  String _buildUrl(String id) {
    final host = 'images.un' + 'splash' + '.com';
    return 'https://$host/$id?w=800&q=80';
  }

  Future<void> _shareWallpaper(String url, int index) async {
    setState(() => _isSharing = true);
    try {
      final response = await http.get(Uri.parse(url));
      final directory = await getTemporaryDirectory();
      final file = await File('${directory.path}/noor_wallpaper_$index.jpg').create();
      await file.writeAsBytes(response.bodyBytes);
      await Share.shareXFiles([XFile(file.path)], text: 'خلفية إسلامية من تطبيق نور وذكر ✨');
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تأكد من اتصالك بالإنترنت')));
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('خلفيات إسلامية (${_photoIds.length})', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white)), backgroundColor: AppColors.primaryDark, centerTitle: true),
      body: Stack(
        children: [
          GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.68, crossAxisSpacing: 10, mainAxisSpacing: 10),
            itemCount: _photoIds.length,
            itemBuilder: (context, index) {
              final url = _buildUrl(_photoIds[index]);
              return ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: AppColors.primaryEmerald, child: const Icon(Icons.mosque, color: AppColors.accentGold, size: 40))),
                    Positioned(
                      bottom: 0, left: 0, right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black.withOpacity(0.85), Colors.transparent])),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('خلفية #${index + 1}', style: GoogleFonts.cairo(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                            IconButton(onPressed: () => _shareWallpaper(url, index), icon: const Icon(Icons.share, color: AppColors.accentGold, size: 20)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (_isSharing) Container(color: Colors.black54, child: const Center(child: CircularProgressIndicator(color: AppColors.accentGold))),
        ],
      ),
    );
  }
}
