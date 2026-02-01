import 'package:cloud_firestore/cloud_firestore.dart';

enum HolderStatus {
  available,
  busy,
  offline,
}

class Holder {
  final String id;
  final String userId;
  final GeoPoint currentLocation;
  final HolderStatus status;
  final String? activeBookingId;
  final double rating;
  final int totalBookings;
  final double totalEarnings;
  final double acceptanceRate;
  final double cancellationRate;
  final DateTime? lastLocationUpdate;

  Holder({
    required this.id,
    required this.userId,
    required this.currentLocation,
    required this.status,
    this.activeBookingId,
    required this.rating,
    required this.totalBookings,
    required this.totalEarnings,
    required this.acceptanceRate,
    required this.cancellationRate,
    this.lastLocationUpdate,
  });

  factory Holder.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Holder(
      id: doc.id,
      userId: data['userId'] ?? '',
      currentLocation: data['currentLocation'] ?? const GeoPoint(0, 0),
      status: HolderStatus.values.firstWhere(
        (e) => e.toString() == 'HolderStatus.${data['status']}',
        orElse: () => HolderStatus.offline,
      ),
      activeBookingId: data['activeBookingId'],
      rating: (data['rating'] ?? 0).toDouble(),
      totalBookings: data['totalBookings'] ?? 0,
      totalEarnings: (data['totalEarnings'] ?? 0).toDouble(),
      acceptanceRate: (data['acceptanceRate'] ?? 0).toDouble(),
      cancellationRate: (data['cancellationRate'] ?? 0).toDouble(),
      lastLocationUpdate: data['lastLocationUpdate'] != null
          ? (data['lastLocationUpdate'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'currentLocation': currentLocation,
      'status': status.toString().split('.').last,
      'activeBookingId': activeBookingId,
      'rating': rating,
      'totalBookings': totalBookings,
      'totalEarnings': totalEarnings,
      'acceptanceRate': acceptanceRate,
      'cancellationRate': cancellationRate,
      'lastLocationUpdate': lastLocationUpdate != null
          ? Timestamp.fromDate(lastLocationUpdate!)
          : null,
    };
  }
}
