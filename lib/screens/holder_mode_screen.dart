import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/booking.dart';
import '../models/holder.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';
import '../services/auth_service.dart';
import 'dart:async';

class HolderModeScreen extends StatefulWidget {
  const HolderModeScreen({Key? key}) : super(key: key);

  @override
  State<HolderModeScreen> createState() => _HolderModeScreenState();
}

class _HolderModeScreenState extends State<HolderModeScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final LocationService _locationService = LocationService();
  final AuthService _authService = AuthService();

  HolderStatus _status = HolderStatus.offline;
  StreamSubscription? _locationSubscription;
  String? _holderId;

  @override
  void initState() {
    super.initState();
    _initializeHolder();
  }

  Future<void> _initializeHolder() async {
    String? userId = _authService.currentUser?.uid;
    if (userId != null) {
      setState(() {
        _holderId = userId;
      });
      // Check if holder document exists, if not create it
      Holder? holder = await _firebaseService.getHolder(userId);
      if (holder == null) {
        await _createHolderProfile(userId);
      }
    }
  }

  Future<void> _createHolderProfile(String userId) async {
    var position = await _locationService.getCurrentLocation();
    if (position != null) {
      await FirebaseFirestore.instance.collection('holders').doc(userId).set({
        'userId': userId,
        'currentLocation':
            GeoPoint(position.latitude, position.longitude),
        'status': 'offline',
        'activeBookingId': null,
        'rating': 5.0,
        'totalBookings': 0,
        'totalEarnings': 0.0,
        'acceptanceRate': 100.0,
        'cancellationRate': 0.0,
        'lastLocationUpdate': FieldValue.serverTimestamp(),
      });
    }
  }

  void _toggleOnline() async {
    if (_status == HolderStatus.offline) {
      // Go online
      var position = await _locationService.getCurrentLocation();
      if (position != null && _holderId != null) {
        await _firebaseService.updateHolderStatus(
            _holderId!, HolderStatus.available);
        await _firebaseService.updateHolderLocation(
            _holderId!, position.latitude, position.longitude);

        // Start location updates
        _locationSubscription =
            _locationService.getLocationStream().listen((position) {
          if (_holderId != null) {
            _firebaseService.updateHolderLocation(
                _holderId!, position.latitude, position.longitude);
          }
        });

        setState(() {
          _status = HolderStatus.available;
        });
      }
    } else {
      // Go offline
      if (_holderId != null) {
        await _firebaseService.updateHolderStatus(
            _holderId!, HolderStatus.offline);
      }
      _locationSubscription?.cancel();
      setState(() {
        _status = HolderStatus.offline;
      });
    }
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Holder Mode',
          style: TextStyle(color: Colors.black),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _status == HolderStatus.available
                      ? Colors.green
                      : Colors.grey,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _status == HolderStatus.available ? 'Online' : 'Offline',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Stats card
          if (_holderId != null)
            StreamBuilder<Holder?>(
              stream: FirebaseFirestore.instance
                  .collection('holders')
                  .doc(_holderId)
                  .snapshots()
                  .map((doc) => doc.exists ? Holder.fromFirestore(doc) : null),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();
                Holder holder = snapshot.data!;
                return Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem(
                            'Rating',
                            '${holder.rating.toStringAsFixed(1)} ⭐',
                          ),
                          _buildStatItem(
                            'Bookings',
                            '${holder.totalBookings}',
                          ),
                          _buildStatItem(
                            'Earned',
                            '₪${holder.totalEarnings.toStringAsFixed(0)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),

          // Toggle button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ElevatedButton(
              onPressed: _toggleOnline,
              style: ElevatedButton.styleFrom(
                backgroundColor: _status == HolderStatus.available
                    ? Colors.red
                    : Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _status == HolderStatus.available
                        ? Icons.stop
                        : Icons.play_arrow,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _status == HolderStatus.available
                        ? 'Go Offline'
                        : 'Go Online',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Pending requests
          Expanded(
            child: _holderId != null
                ? StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('bookings')
                        .where('status', isEqualTo: 'pending')
                        .orderBy('createdAt', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      List<Booking> pendingBookings = snapshot.data!.docs
                          .map((doc) => Booking.fromFirestore(doc))
                          .toList();

                      if (pendingBookings.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inbox_outlined,
                                  size: 80, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                _status == HolderStatus.available
                                    ? 'Waiting for requests...'
                                    : 'Go online to receive requests',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: pendingBookings.length,
                        itemBuilder: (context, index) {
                          return _buildBookingCard(pendingBookings[index]);
                        },
                      );
                    },
                  )
                : const Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildBookingCard(Booking booking) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.location_on, color: Colors.green[700]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.locationName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${booking.durationMinutes} minutes',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '₪${(booking.basePrice - booking.platformFee + booking.coffeeBudget).toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (booking.coffeeBudget > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.coffee, size: 16, color: Colors.orange[700]),
                    const SizedBox(width: 6),
                    Text(
                      'Coffee budget: ₪${booking.coffeeBudget.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _declineBooking(booking.id);
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Decline',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      _acceptBooking(booking);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Accept',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptBooking(Booking booking) async {
    if (_holderId != null) {
      await _firebaseService.acceptBooking(booking.id, _holderId!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking accepted! Navigate to location'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _status = HolderStatus.busy;
        });
      }
    }
  }

  Future<void> _declineBooking(String bookingId) async {
    await _firebaseService.updateBooking(bookingId, {
      'status': 'cancelled',
      'cancellationReason': 'Declined by holder',
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking declined'),
        ),
      );
    }
  }
}
