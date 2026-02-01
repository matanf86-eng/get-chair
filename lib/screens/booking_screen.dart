import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/booking.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import 'active_booking_screen.dart';

class BookingScreen extends StatefulWidget {
  final LatLng location;
  final String address;

  const BookingScreen({
    Key? key,
    required this.location,
    required this.address,
  }) : super(key: key);

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  final AuthService _authService = AuthService();
  
  int _selectedDuration = 30; // minutes
  double _coffeeBudget = 0;
  bool _isLoading = false;

  final List<int> _durationOptions = [15, 30, 45, 60, 90, 120];
  final List<double> _coffeeOptions = [0, 15, 20, 30];

  double get _basePrice {
    return Booking.calculatePrice(_selectedDuration, 0);
  }

  double get _totalPrice {
    return _basePrice + _coffeeBudget;
  }

  double get _holderEarnings {
    double platformFee = Booking.calculatePlatformFee(_basePrice);
    return _basePrice - platformFee + _coffeeBudget;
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
          'Book a Holder',
          style: TextStyle(color: Colors.black),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Location info
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.location_on, color: Colors.red),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pickup Location',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.address,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Duration selection
                  Text(
                    'How long do you need?',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _durationOptions.map((duration) {
                      bool isSelected = _selectedDuration == duration;
                      return ChoiceChip(
                        label: Text('$duration min'),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedDuration = duration;
                          });
                        },
                        backgroundColor: Colors.grey[100],
                        selectedColor: Colors.black,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 24),

                  // Coffee budget
                  Text(
                    'Coffee budget (optional)',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add budget for holder to buy coffee and look natural',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _coffeeOptions.map((budget) {
                      bool isSelected = _coffeeBudget == budget;
                      return ChoiceChip(
                        label: Text(budget == 0 ? 'No coffee' : '₪$budget'),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _coffeeBudget = budget;
                          });
                        },
                        backgroundColor: Colors.grey[100],
                        selectedColor: Colors.black,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 32),

                  // Price breakdown
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      children: [
                        _buildPriceRow('Base price', '₪${_basePrice.toStringAsFixed(2)}'),
                        if (_coffeeBudget > 0) ...[
                          const SizedBox(height: 8),
                          _buildPriceRow('Coffee budget', '₪${_coffeeBudget.toStringAsFixed(2)}'),
                        ],
                        const Divider(height: 24),
                        _buildPriceRow(
                          'Total',
                          '₪${_totalPrice.toStringAsFixed(2)}',
                          isBold: true,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Holder earns: ₪${_holderEarnings.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom button
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: ElevatedButton(
                onPressed: _isLoading ? null : _createBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        'Request Holder • ₪${_totalPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Future<void> _createBooking() async {
    setState(() {
      _isLoading = true;
    });

    try {
      String? userId = _authService.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not logged in');
      }

      double platformFee = Booking.calculatePlatformFee(_basePrice);

      Booking booking = Booking(
        id: '',
        bookerId: userId,
        location: GeoPoint(widget.location.latitude, widget.location.longitude),
        locationName: widget.address,
        status: BookingStatus.pending,
        requestedTime: DateTime.now(),
        durationMinutes: _selectedDuration,
        basePrice: _basePrice,
        coffeeBudget: _coffeeBudget,
        totalPrice: _totalPrice,
        platformFee: platformFee,
        createdAt: DateTime.now(),
      );

      String bookingId = await _firebaseService.createBooking(booking);

      if (mounted) {
        // Navigate to active booking screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ActiveBookingScreen(bookingId: bookingId),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating booking: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
