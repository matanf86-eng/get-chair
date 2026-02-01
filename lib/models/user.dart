import 'package:cloud_firestore/cloud_firestore.dart';

class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? profileImage;
  final bool isHolder;
  final bool isVerified;
  final double rating;
  final int totalBookings;
  final DateTime createdAt;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.profileImage,
    required this.isHolder,
    required this.isVerified,
    required this.rating,
    required this.totalBookings,
    required this.createdAt,
  });

  factory User.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return User(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      profileImage: data['profileImage'],
      isHolder: data['isHolder'] ?? false,
      isVerified: data['isVerified'] ?? false,
      rating: (data['rating'] ?? 0).toDouble(),
      totalBookings: data['totalBookings'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'profileImage': profileImage,
      'isHolder': isHolder,
      'isVerified': isVerified,
      'rating': rating,
      'totalBookings': totalBookings,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
