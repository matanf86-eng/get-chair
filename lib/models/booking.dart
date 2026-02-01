import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus {
  pending,
  accepted,
  active,
  completed,
  cancelled,
  expired,
}

class Booking {
  final String id;
  final String bookerId;
  final String? holderId;
  final GeoPoint location;
  final String locationName;
  final BookingStatus status;
  final DateTime requestedTime;
  final int durationMinutes;
  final double basePrice;
  final double coffeeBudget;
  final double totalPrice;
  final double platformFee;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? verificationPhoto;
  final String? cancellationReason;
  final String? cancelledBy;

  Booking({
    required this.id,
    required this.bookerId,
    this.holderId,
    required this.location,
    required this.locationName,
    required this.status,
    required this.requestedTime,
    required this.durationMinutes,
    required this.basePrice,
    required this.coffeeBudget,
    required this.totalPrice,
    required this.platformFee,
    required this.createdAt,
    this.acceptedAt,
    this.startedAt,
    this.completedAt,
    this.verificationPhoto,
    this.cancellationReason,
    this.cancelledBy,
  });

  factory Booking.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Booking(
      id: doc.id,
      bookerId: data['bookerId'] ?? '',
      holderId: data['holderId'],
      location: data['location'] ?? const GeoPoint(0, 0),
      locationName: data['locationName'] ?? '',
      status: BookingStatus.values.firstWhere(
        (e) => e.toString() == 'BookingStatus.${data['status']}',
        orElse: () => BookingStatus.pending,
      ),
      requestedTime: (data['requestedTime'] as Timestamp).toDate(),
      durationMinutes: data['durationMinutes'] ?? 15,
      basePrice: (data['basePrice'] ?? 0).toDouble(),
      coffeeBudget: (data['coffeeBudget'] ?? 0).toDouble(),
      totalPrice: (data['totalPrice'] ?? 0).toDouble(),
      platformFee: (data['platformFee'] ?? 0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      acceptedAt: data['acceptedAt'] != null
          ? (data['acceptedAt'] as Timestamp).toDate()
          : null,
      startedAt: data['startedAt'] != null
          ? (data['startedAt'] as Timestamp).toDate()
          : null,
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      verificationPhoto: data['verificationPhoto'],
      cancellationReason: data['cancellationReason'],
      cancelledBy: data['cancelledBy'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'bookerId': bookerId,
      'holderId': holderId,
      'location': location,
      'locationName': locationName,
      'status': status.toString().split('.').last,
      'requestedTime': Timestamp.fromDate(requestedTime),
      'durationMinutes': durationMinutes,
      'basePrice': basePrice,
      'coffeeBudget': coffeeBudget,
      'totalPrice': totalPrice,
      'platformFee': platformFee,
      'createdAt': Timestamp.fromDate(createdAt),
      'acceptedAt': acceptedAt != null ? Timestamp.fromDate(acceptedAt!) : null,
      'startedAt': startedAt != null ? Timestamp.fromDate(startedAt!) : null,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'verificationPhoto': verificationPhoto,
      'cancellationReason': cancellationReason,
      'cancelledBy': cancelledBy,
    };
  }

  static double calculatePrice(int durationMinutes, double coffeeBudget) {
    // Base rate: ₪20/hour = ₪0.33/minute
    double basePrice = (durationMinutes / 60) * 20;
    return basePrice + coffeeBudget;
  }

  static double calculatePlatformFee(double basePrice) {
    // 20% platform fee
    return basePrice * 0.20;
  }
}
