import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants.dart';
import '../../widgets/house_map.dart';

/// Xem vi tri nha tro tren ban do (toan man hinh).
class MapViewScreen extends StatelessWidget {
  final String title;
  final String address;
  final double latitude;
  final double longitude;

  const MapViewScreen({
    super.key,
    required this.title,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  @override
  Widget build(BuildContext context) {
    final point = LatLng(latitude, longitude);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          if (address.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: Text(address),
            ),
          Expanded(child: HouseMap(center: point, marker: point)),
        ],
      ),
    );
  }
}

/// Chu tro cham len ban do de chon vi tri nha tro.
/// Tra ve LatLng da chon qua Navigator.pop.
class MapPickerScreen extends StatefulWidget {
  final LatLng? initial;

  const MapPickerScreen({super.key, this.initial});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  LatLng? _picked;

  @override
  void initState() {
    super.initState();
    _picked = widget.initial;
  }

  @override
  Widget build(BuildContext context) {
    final center = widget.initial ??
        LatLng(Defaults.mapLatitude, Defaults.mapLongitude);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chọn vị trí nhà trọ'),
        actions: [
          TextButton(
            onPressed: _picked == null ? null : () => Navigator.pop(context, _picked),
            child: const Text('Lưu'),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Text(
              _picked == null
                  ? 'Chạm vào bản đồ để đặt ghim vị trí nhà trọ'
                  : 'Đã chọn: ${_picked!.latitude.toStringAsFixed(5)}, '
                      '${_picked!.longitude.toStringAsFixed(5)}',
            ),
          ),
          Expanded(
            child: HouseMap(
              center: center,
              marker: _picked,
              zoom: widget.initial == null ? 13 : 16,
              onPick: (p) => setState(() => _picked = p),
            ),
          ),
        ],
      ),
    );
  }
}
