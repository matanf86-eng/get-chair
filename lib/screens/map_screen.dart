import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../models/holder.dart';
import '../services/location_service.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import 'booking_screen.dart';
import 'holder_mode_screen.dart';
import 'profile_screen.dart';
import 'active_booking_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  final LocationService _locationService = LocationService();
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  
  Position? _currentPosition;
  Set<Marker> _markers = {};
  LatLng _selectedLocation = const LatLng(32.0853, 34.7818); // Tel Aviv default
  String _selectedAddress = '';
  bool _isSelectingLocation = false;

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    Position? position = await _locationService.getCurrentLocation();
    if (position != null) {
      setState(() {
        _currentPosition = position;
        _selectedLocation = LatLng(position.latitude, position.longitude);
      });
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_selectedLocation, 15),
      );
      _updateAddress();
    }
  }

  Future<void> _updateAddress() async {
    String? address = await _locationService.getAddressFromCoordinates(
      _selectedLocation.latitude,
      _selectedLocation.longitude,
    );
    if (address != null) {
      setState(() {
        _selectedAddress = address;
      });
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  void _onCameraMove(CameraPosition position) {
    if (_isSelectingLocation) {
      setState(() {
        _selectedLocation = position.target;
      });
    }
  }

  void _onCameraIdle() {
    if (_isSelectingLocation) {
      _updateAddress();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Map
          StreamBuilder<List<Holder>>(
            stream: _firebaseService.getAvailableHolders(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                _updateHolderMarkers(snapshot.data!);
              }
              return GoogleMap(
                onMapCreated: _onMapCreated,
                initialCameraPosition: CameraPosition(
                  target: _selectedLocation,
                  zoom: 15,
                ),
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                markers: _markers,
                onCameraMove: _onCameraMove,
                onCameraIdle: _onCameraIdle,
              );
            },
          ),

          // Center pin for location selection
          if (_isSelectingLocation)
            Center(
              child: Icon(
                Icons.location_pin,
                size: 50,
                color: Colors.black,
              ),
            ),

          // Top bar
          SafeArea(
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Menu button for profile
                  IconButton(
                    icon: const Icon(Icons.menu, color: Colors.black),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProfileScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.location_on, color: Colors.black),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _selectedAddress.isEmpty
                          ? 'Select pickup location'
                          : _selectedAddress,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!_isSelectingLocation) ...[
                        _buildServiceCard(
                          icon: Icons.event_seat,
                          title: 'Reserve a Seat',
                          subtitle: 'Get someone to hold your spot',
                          onTap: () {
                            setState(() {
                              _isSelectingLocation = true;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        _buildServiceCard(
                          icon: Icons.attach_money,
                          title: 'Become a Holder',
                          subtitle: 'Earn money by holding seats',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const HolderModeScreen(),
                              ),
                            );
                          },
                        ),
                      ] else ...[
                        Text(
                          'Where do you need a seat?',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Move the map to select location',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  setState(() {
                                    _isSelectingLocation = false;
                                  });
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  side: BorderSide(color: Colors.black),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => BookingScreen(
                                        location: _selectedLocation,
                                        address: _selectedAddress,
                                      ),
                                    ),
                                  );
                                  setState(() {
                                    _isSelectingLocation = false;
                                  });
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                ),
                                child: const Text(
                                  'Confirm',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // My location button
          Positioned(
            right: 16,
            bottom: 200,
            child: FloatingActionButton(
              backgroundColor: Colors.white,
              onPressed: () async {
                Position? position = await _locationService.getCurrentLocation();
                if (position != null) {
                  _mapController?.animateCamera(
                    CameraUpdate.newLatLngZoom(
                      LatLng(position.latitude, position.longitude),
                      15,
                    ),
                  );
                }
              },
              child: const Icon(Icons.my_location, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  void _updateHolderMarkers(List<Holder> holders) {
    Set<Marker> markers = {};
    for (var holder in holders) {
      markers.add(
        Marker(
          markerId: MarkerId(holder.id),
          position: LatLng(
            holder.currentLocation.latitude,
            holder.currentLocation.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: InfoWindow(
            title: 'Available Holder',
            snippet: '${holder.rating}⭐ • ${holder.totalBookings} bookings',
          ),
        ),
      );
    }
    setState(() {
      _markers = markers;
    });
  }
}
