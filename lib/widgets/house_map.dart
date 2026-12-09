import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Ban do OpenStreetMap (package flutter_map) - khong can API key.
///
/// - Che do xem: hien vi tri nha tro bang ghim do.
/// - Che do chon (truyen [onPick]): cham len ban do de dat ghim.
class HouseMap extends StatelessWidget {
  final LatLng center;
  final LatLng? marker;
  final double zoom;
  final ValueChanged<LatLng>? onPick;

  const HouseMap({
    super.key,
    required this.center,
    this.marker,
    this.zoom = 16,
    this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: zoom,
            onTap: onPick == null ? null : (tapPosition, point) => onPick!(point),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.prm393.smart_tro',
            ),
            if (marker != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: marker!,
                    width: 48,
                    height: 48,
                    child: const Icon(Icons.location_on, color: Colors.red, size: 44),
                  ),
                ],
              ),
          ],
        ),
        // Ghi nguon theo yeu cau ban quyen cua OpenStreetMap.
        Positioned(
          right: 4,
          bottom: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            color: Colors.white.withValues(alpha: 0.8),
            child: const Text(
              '© OpenStreetMap contributors',
              style: TextStyle(fontSize: 10, color: Colors.black87),
            ),
          ),
        ),
      ],
    );
  }
}
