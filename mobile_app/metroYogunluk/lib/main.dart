import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const AnkaraMetroApp());
}

class AnkaraMetroApp extends StatelessWidget {
  const AnkaraMetroApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ankara Metro Vagon Takip',
      theme: ThemeData(
        // ARKA PLAN BEYAZ
        scaffoldBackgroundColor: Colors.white,
        primarySwatch: Colors.blue,
        useMaterial3: true,
        // APPBAR AYARLARI (BEYAZ ZEMİN, SİYAH YAZI)
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Colors.black,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      home: const WagonListScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

/// 1. EKRAN: VAGON LİSTESİ
class WagonListScreen extends StatelessWidget {
  const WagonListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Metro Vagonları'),
      ),
      // LİSTE GÖRÜNÜMÜ - 4 VAGON
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: 4, // BURAYI 4 YAPTIK
        separatorBuilder: (context, index) => const SizedBox(height: 20),
        itemBuilder: (context, index) {
          final wagonNumber = index + 1;

          return GestureDetector(
            onTap: () {
              // Vagona tıklandığında detay sayfasına git
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => WagonDetailScreen(
                    wagonName: 'Vagon $wagonNumber',
                    // Python tarafındaki 'station_1', 'station_2' verilerini çeker
                    dataId: 'station_$wagonNumber',
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.grey[100], // Hafif gri kutucuk
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // SİYAH TREN İKONU (ANA EKRANDA)
                  const Icon(
                      Icons.directions_subway_filled,
                      size: 60,
                      color: Colors.black
                  ),
                  const SizedBox(width: 25),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Vagon 1, Vagon 2 yazısı
                      Text(
                        'Vagon $wagonNumber',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Detayları görüntüle >',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 2. EKRAN: VAGON DETAY VE RENK DEĞİŞİMİ
class WagonDetailScreen extends StatefulWidget {
  final String wagonName;
  final String dataId; // station_1, station_2 vb.

  const WagonDetailScreen({
    Key? key,
    required this.wagonName,
    required this.dataId,
  }) : super(key: key);

  @override
  State<WagonDetailScreen> createState() => _WagonDetailScreenState();
}

class _WagonDetailScreenState extends State<WagonDetailScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  int _occupancyRate = 0;
  int _kisiSayisi = 0;
  int _sonGuncelleme = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDensity();
    _listenToUpdates();
  }

  Future<void> _fetchDensity() async {
    setState(() => _isLoading = true);
    final data = await _firebaseService.getStationData(widget.dataId);

    if (mounted) {
      setState(() {
        _occupancyRate = data['density'];
        _kisiSayisi = data['kisi_sayisi'];
        _sonGuncelleme = data['son_guncelleme'];
        _isLoading = false;
      });
    }
  }

  void _listenToUpdates() {
    _firebaseService.listenToStationData(widget.dataId).listen((data) {
      if (mounted) {
        setState(() {
          _occupancyRate = data['density'];
          _kisiSayisi = data['kisi_sayisi'];
          _sonGuncelleme = data['son_guncelleme'];
        });
      }
    });
  }

  // RENK MANTIĞI: MAVİ - SARI - KIRMIZI
  Color _getDensityColor() {
    if (_occupancyRate <= 33) {
      return Colors.blue; // Düşük (Mavi)
    } else if (_occupancyRate <= 66) {
      return Colors.amber; // Orta (Sarı)
    } else {
      return Colors.red; // Yüksek (Kırmızı)
    }
  }

  String _getDensityText() {
    if (_occupancyRate <= 33) return 'Düşük Yoğunluk';
    if (_occupancyRate <= 66) return 'Orta Yoğunluk';
    return 'Yüksek Yoğunluk';
  }

  String _getLastUpdateText() {
    if (_sonGuncelleme == 0) return 'Veri bekleniyor...';
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final diff = now - _sonGuncelleme;
    if (diff < 60) return 'Az önce';
    if (diff < 3600) return '${diff ~/ 60} dk önce';
    return '${diff ~/ 3600} saat önce';
  }

  @override
  Widget build(BuildContext context) {
    final color = _getDensityColor();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.wagonName),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // DETAY EKRANINDA RENKLİ İKON
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1), // Arkaplana hafif renk
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.train, // Büyük Vagon Logosu
                size: 150,
                color: color, // Rengi veriye göre değişir
              ),
            ),
            const SizedBox(height: 40),

            // Yüzdelik Göstergesi
            Text(
              '%$_occupancyRate',
              style: TextStyle(
                fontSize: 60,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),

            // Durum Yazısı
            Text(
              _getDensityText(),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),

            const SizedBox(height: 40),

            // Alt Bilgi Kutusu
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 40),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Yolcu Sayısı:", style: TextStyle(fontSize: 16)),
                      Text(
                          "$_kisiSayisi",
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Son Veri:", style: TextStyle(fontSize: 16)),
                      Text(
                        _getLastUpdateText(),
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}