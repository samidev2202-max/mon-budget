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
    'photo-1591604129939-f1efa4d9f7fa', 'photo-1542816417-0983c9c9ad53', 'photo-1584551246679-0daf3d275d0f',
    'photo-1564769625905-50e93615e769', 'photo-1519817650390-64a93db51149', 'photo-1609599006353-e629aaabfeae',
    'photo-1580418827493-f2b22c0a76cb', 'photo-1566438480900-0609be27a4be', 'photo-1575936123452-b67c3203c357',
    'photo-1512453979798-5ea266f8880c', 'photo-1518684079-3c830dcef090', 'photo-1548013146-72479768bada',
    'photo-1587614382346-4ec70e388b28', 'photo-1590076215667-875d4ef2d7de', 'photo-1565552645632-d725f8bfc19a',
    'photo-1578895101408-1a36b834405b', 'photo-1551041777-ed277b8dd348', 'photo-1542314831-068cd1dbfeeb',
    'photo-1524231757912-21f4fe3a7200', 'photo-1527838832700-5059252407fa', 'photo-1541432901042-2d8bd64b4a9b',
    'photo-1560703650-ef3e0f254ae0', 'photo-1534447677768-be436bb09401', 'photo-1507525428034-b723cf961d3e',
    'photo-1519681393784-d120267933ba', 'photo-1506744038136-46273834b3fb', 'photo-1470071459604-3b5ec3a7fe05',
    'photo-1464822759023-fed622ff2c3b', 'photo-1500530855697-b586d89ba3ee', 'photo-1532274402911-5a369e4c4bb5',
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
      await Share.shareXFiles([XFile(file.path)], text: 'خلفية إسلامية من تطبيق نور ستوديو ✨');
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
