import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../models/location_model.dart';
import '../services/api_service.dart';
import '../widgets/add_place_sheet.dart';
import '../widgets/food_style.dart';
import '../widgets/place_detail_sheet.dart';

enum _AddMode { gps, map }

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final ApiService _apiService = ApiService();
  final MapController _mapController = MapController();

  // SESUAIKAN: titik awal peta, ganti dengan koordinat kampusmu.
  static const LatLng _initialCenter = LatLng(-7.2575, 112.7521);

  List<LocationModel> _locations = [];

  // Tugas 1 (Pin Point): status mode pilih di peta.
  bool _pickMode = false;
  LatLng? _pickedPoint;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _fetchLocations();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // GET: ambil daftar tempat makan
  Future<void> _fetchLocations() async {
    try {
      final data = await _apiService.getLocations();
      if (!mounted) return;
      setState(() => _locations = data);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Error: $e');
    }
  }

  // Alur izin GPS yang disarankan geolocator
  Future<Position?> _getPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      _showMessage('Aktifkan GPS terlebih dahulu.');
      return null;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      _showMessage('Izin lokasi ditolak.');
      return null;
    }
    if (permission == LocationPermission.deniedForever) {
      _showMessage('Izin lokasi diblokir. Buka pengaturan aplikasi.');
      await Geolocator.openAppSettings();
      return null;
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  // Nilai tambahan: tombol "lokasi saya".
  Future<void> _goToMyLocation() async {
    try {
      final position = await _getPosition();
      if (position == null || !mounted) return;
      _mapController.move(LatLng(position.latitude, position.longitude), 16);
    } catch (e) {
      _showMessage('Tidak bisa membaca lokasi: $e');
    }
  }

  // Tugas 1: pilihan "Gunakan GPS" atau "Pilih di Peta".
  Future<void> _startAddFlow() async {
    final mode = await showModalBottomSheet<_AddMode>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.my_location, color: Colors.orange),
              title: const Text('Gunakan GPS'),
              subtitle: const Text('Pakai posisimu saat ini'),
              onTap: () => Navigator.pop(sheetContext, _AddMode.gps),
            ),
            ListTile(
              leading: const Icon(Icons.push_pin, color: Colors.red),
              title: const Text('Pilih di Peta'),
              subtitle: const Text('Ketuk peta untuk menaruh pin'),
              onTap: () => Navigator.pop(sheetContext, _AddMode.map),
            ),
          ],
        ),
      ),
    );
    if (mode == null || !mounted) return;

    if (mode == _AddMode.gps) {
      try {
        final position = await _getPosition();
        if (position == null || !mounted) return;
        await _submitPlace(LatLng(position.latitude, position.longitude));
      } catch (e) {
        _showMessage('Tidak bisa membaca lokasi: $e');
      }
    } else {
      setState(() {
        _pickMode = true;
        // Pin awal di tengah peta yang sedang terlihat.
        _pickedPoint = _mapController.camera.center;
      });
    }
  }

  void _cancelPick() {
    setState(() {
      _pickMode = false;
      _pickedPoint = null;
    });
  }

  Future<void> _confirmPick() async {
    final point = _pickedPoint;
    if (point == null) return;
    final saved = await _submitPlace(point);
    if (saved && mounted) _cancelPick();
  }

  // Tugas 2: isi nama dan deskripsi lewat bottom sheet, lalu POST.
  // Mengembalikan true jika data tersimpan.
  Future<bool> _submitPlace(LatLng point) async {
    final input = await showModalBottomSheet<PlaceInput>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AddPlaceSheet(point: point),
    );
    if (input == null || !mounted) return false;

    setState(() => _saving = true);
    try {
      final success = await _apiService.addLocation(LocationModel(
        id: '',
        name: input.name,
        description: input.description,
        latitude: point.latitude,
        longitude: point.longitude,
      ));
      if (!mounted) return false;
      if (success) {
        await _fetchLocations();
        _mapController.move(point, 16);
        _showMessage('Rekomendasi berhasil disimpan!');
        return true;
      }
      _showMessage('Gagal menyimpan data.');
      return false;
    } catch (e) {
      _showMessage('Gagal menyimpan data: $e');
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // Tugas 3: ketuk marker -> detail tempat.
  void _showDetail(LocationModel loc) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => PlaceDetailSheet(location: loc),
    );
  }

  Marker _buildMarker(LocationModel loc) {
    final style = FoodStyle.of(loc); // Nilai tambahan: ikon/warna per jenis
    return Marker(
      point: LatLng(loc.latitude, loc.longitude),
      width: 100,
      height: 80,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showDetail(loc),
        child: Column(
          children: [
            Icon(style.icon, color: style.color, size: 35),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: const [
                  BoxShadow(blurRadius: 3, color: Colors.black26)
                ],
              ),
              child: Text(
                loc.name,
                maxLines: 1,
                style:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Pin sementara untuk fitur Pin Point. alignment topCenter: ujung bawah
  // pin tepat berada di titik yang dipilih.
  Marker _buildPickMarker(LatLng point) {
    return Marker(
      point: point,
      width: 50,
      height: 50,
      alignment: Alignment.topCenter,
      child: const Icon(Icons.location_pin, color: Colors.red, size: 50),
    );
  }

  Widget _buildPickBar() {
    final p = _pickedPoint;
    return Positioned(
      left: 12,
      right: 12,
      bottom: 12,
      child: SafeArea(
        child: Card(
          elevation: 6,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ketuk peta untuk memindahkan pin',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                if (p != null)
                  Text(
                    '${p.latitude.toStringAsFixed(5)}, '
                    '${p.longitude.toStringAsFixed(5)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : _cancelPick,
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saving ? null : _confirmPick,
                        icon: const Icon(Icons.check),
                        label: const Text('Konfirmasi'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final picked = _pickedPoint;

    return Scaffold(
      appBar: AppBar(
        title: const Text('KulinerHunt'),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh), onPressed: _fetchLocations),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: 14,
              // Tugas 1: ketuk peta memindahkan pin sementara.
              onTap: (tapPosition, point) {
                if (_pickMode) setState(() => _pickedPoint = point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                // SESUAIKAN: ganti dengan applicationId aplikasimu.
                userAgentPackageName: 'com.example.kuliner_hunt',
              ),
              MarkerLayer(markers: _locations.map(_buildMarker).toList()),
              if (_pickMode && picked != null)
                MarkerLayer(markers: [_buildPickMarker(picked)]),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors')
                ],
              ),
            ],
          ),
          if (_pickMode) _buildPickBar(),
          if (_saving)
            const Positioned.fill(
              child: ColoredBox(
                color: Colors.black26,
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
      floatingActionButton: _pickMode
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FloatingActionButton.small(
                  heroTag: 'my_location',
                  tooltip: 'Lokasi saya',
                  onPressed: _goToMyLocation,
                  child: const Icon(Icons.my_location),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'add_place',
                  onPressed: _startAddFlow,
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text('Rekomendasiin!'),
                ),
              ],
            ),
    );
  }
}
