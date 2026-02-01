import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../models/user.dart';
import '../models/holder.dart';
import '../models/booking.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;

  // User operations
  Future<User?> getUser(String userId) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return User.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting user: $e');
      return null;
    }
  }

  Future<void> createUser(User user) async {
    await _firestore.collection('users').doc(user.id).set(user.toMap());
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(userId).update(data);
  }

  // Holder operations
  Stream<List<Holder>> getAvailableHolders() {
    return _firestore
        .collection('holders')
        .where('status', isEqualTo: 'available')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Holder.fromFirestore(doc)).toList());
  }

  Future<Holder?> getHolder(String holderId) async {
    try {
      DocumentSnapshot doc =
          await _firestore.collection('holders').doc(holderId).get();
      if (doc.exists) {
        return Holder.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting holder: $e');
      return null;
    }
  }

  Future<void> updateHolderLocation(
      String holderId, double lat, double lng) async {
    await _firestore.collection('holders').doc(holderId).update({
      'currentLocation': GeoPoint(lat, lng),
      'lastLocationUpdate': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateHolderStatus(
      String holderId, HolderStatus status) async {
    await _firestore.collection('holders').doc(holderId).update({
      'status': status.toString().split('.').last,
    });
  }

  // Booking operations
  Future<String> createBooking(Booking booking) async {
    DocumentReference docRef =
        await _firestore.collection('bookings').add(booking.toMap());
    return docRef.id;
  }

  Future<void> updateBooking(
      String bookingId, Map<String, dynamic> data) async {
    await _firestore.collection('bookings').doc(bookingId).update(data);
  }

  Stream<Booking?> getBooking(String bookingId) {
    return _firestore
        .collection('bookings')
        .doc(bookingId)
        .snapshots()
        .map((doc) => doc.exists ? Booking.fromFirestore(doc) : null);
  }

  Stream<List<Booking>> getUserBookings(String userId) {
    return _firestore
        .collection('bookings')
        .where('bookerId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Booking.fromFirestore(doc)).toList());
  }

  Stream<List<Booking>> getHolderBookings(String holderId) {
    return _firestore
        .collection('bookings')
        .where('holderId', isEqualTo: holderId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => Booking.fromFirestore(doc)).toList());
  }

  // Accept booking
  Future<void> acceptBooking(String bookingId, String holderId) async {
    await _firestore.collection('bookings').doc(bookingId).update({
      'holderId': holderId,
      'status': 'accepted',
      'acceptedAt': FieldValue.serverTimestamp(),
    });

    // Update holder status
    await updateHolderStatus(holderId, HolderStatus.busy);
    await _firestore.collection('holders').doc(holderId).update({
      'activeBookingId': bookingId,
    });
  }

  // Start holding (holder arrived at location)
  Future<void> startBooking(String bookingId) async {
    await _firestore.collection('bookings').doc(bookingId).update({
      'status': 'active',
      'startedAt': FieldValue.serverTimestamp(),
    });
  }

  // Complete booking
  Future<void> completeBooking(String bookingId, String holderId) async {
    await _firestore.collection('bookings').doc(bookingId).update({
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
    });

    // Update holder status
    await updateHolderStatus(holderId, HolderStatus.available);
    await _firestore.collection('holders').doc(holderId).update({
      'activeBookingId': null,
    });
  }

  // Cancel booking
  Future<void> cancelBooking(
      String bookingId, String cancelledBy, String reason) async {
    await _firestore.collection('bookings').doc(bookingId).update({
      'status': 'cancelled',
      'cancelledBy': cancelledBy,
      'cancellationReason': reason,
      'completedAt': FieldValue.serverTimestamp(),
    });
  }
}
