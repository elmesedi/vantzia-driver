/*

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../providers/location_provider.dart';
import '../utils/app_theme.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  LatLng currentCenter = const LatLng(30.0444, 31.2357);

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);
    final pos = locationProvider.currentPosition;
    final isOnline = locationProvider.isOnline;
    final status = locationProvider.status;

    // [REQ] AUTOMATICALLY MOVE MAP when location changes (Only if Online)
    if (pos != null && isOnline) {
      currentCenter = LatLng(pos.latitude, pos.longitude);

      // Auto-center camera on driver without clicking
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(currentCenter, 15.0);
      });
    }

    return Scaffold(
      body: Stack(
        children: [
          // 1. THE MAP
          ColorFiltered(
            colorFilter: isOnline
                ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply)
                : const ColorFilter.mode(Colors.grey, BlendMode.saturation),
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: currentCenter,
                initialZoom: 15.0,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  // [FIX] Prevents "Connection Reset" error
                  userAgentPackageName: 'com.example.rent_ca',
                ),
                if (isOnline)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: currentCenter,
                        width: 100, height: 100,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)]
                              ),
                              child: const Icon(Icons.directions_car, color: AppTheme.primaryColor, size: 30),
                            ),
                            const Icon(Icons.arrow_drop_down, color: Colors.white, size: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // 2. OFFLINE OVERLAY
          if (!isOnline)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  "YOU ARE OFFLINE",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                ),
              ),
            ),

          // 3. BIG TOGGLE BUTTON
          Positioned(
            bottom: 40, left: 0, right: 0,
            child: Center(
              child: GestureDetector(
                onTap: () => locationProvider.toggleOnlineStatus(),
                child: Container(
                  width: 250, height: 60,
                  decoration: BoxDecoration(
                    color: isOnline ? AppTheme.errorColor : AppTheme.successColor,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: AppTheme.strongShadow,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(isOnline ? Icons.power_settings_new : Icons.play_circle_fill, color: Colors.white),
                      const SizedBox(width: 12),
                      Text(
                        isOnline ? "GO OFFLINE" : "GO ONLINE",
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 4. Status Text
          Positioned(
            bottom: 110, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(12)),
                child: Text(status, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

*/