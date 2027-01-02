import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Firestore data layer. All records are scoped to the authenticated Firebase UID.
class GariGoRepository {
  GariGoRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String get uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('লগইন প্রয়োজন।');
    return user.uid;
  }

  Stream<List<Map<String, dynamic>>> watchMyTrips() => _db
      .collection('trips')
      .where('driverId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  Future<void> updateTrip(String tripId, Map<String, dynamic> details) async {
    await _db.collection('trips').doc(tripId).update({
      ...details,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelTrip(String tripId) => _db.collection('trips').doc(tripId).update({
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Stream<List<Map<String, dynamic>>> watchAvailableTrips() => _db
      .collection('trips')
      .where('status', isEqualTo: 'active')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  Future<String> publishTrip({
    required String from,
    required String to,
    required String date,
    required String vehicleType,
    required int availableSeats,
    required bool emptyReturn,
    String? driverName,
    String? driverPhone,
    String? photoUrl,
    String? availabilityTime,
    int? price,
    String? notes,
  }) async {
    final id = uid;
    final ref = await _db.collection('trips').add({
      'driverId': id,
      'driverName': (driverName ?? '').trim(),
      'driverPhone': (driverPhone ?? '').trim(),
      if (photoUrl != null && photoUrl.trim().isNotEmpty) 'photoUrl': photoUrl.trim(),
      'from': from.trim(),
      'to': to.trim(),
      'date': date,
      if (availabilityTime != null && availabilityTime.trim().isNotEmpty) 'availabilityTime': availabilityTime.trim(),
      'vehicleType': vehicleType.trim(),
      'availableSeats': availableSeats,
      'emptyReturn': emptyReturn,
      if (price != null) 'price': price,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> removeTrip(String tripId) =>
      _db.collection('trips').doc(tripId).delete();

  Future<String> requestBooking({
    required String tripId,
    required String driverId,
    required String from,
    required String to,
    required String date,
    required String vehicleType,
  }) async {
    final ref = await _db.collection('bookings').add({
      'tripId': tripId,
      'passengerId': uid,
      'driverId': driverId,
      'from': from,
      'to': to,
      'date': date,
      'vehicleType': vehicleType,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Stream<List<Map<String, dynamic>>> watchMyBookings() => _db
      .collection('bookings')
      .where('passengerId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  Stream<List<Map<String, dynamic>>> watchDriverBookings() => _db
      .collection('bookings')
      .where('driverId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  Future<void> updateBookingStatus(String bookingId, String status) async {
    if (!['accepted', 'rejected', 'completed', 'cancelled'].contains(status)) {
      throw ArgumentError.value(status, 'status');
    }
    final bookingRef = _db.collection('bookings').doc(bookingId);
    if (status == 'accepted') {
      await _db.runTransaction((transaction) async {
        final booking = await transaction.get(bookingRef);
        if (!booking.exists || booking.data()?['driverId'] != uid || booking.data()?['status'] != 'pending') {
          throw StateError('এই বুকিং গ্রহণ করার অনুমতি নেই বা বুকিংটি আর অপেক্ষমাণ নয়।');
        }
        final tripRef = _db.collection('trips').doc(booking.data()?['tripId']);
        final trip = await transaction.get(tripRef);
        final seats = (trip.data()?['availableSeats'] as num?)?.toInt() ?? 0;
        if (!trip.exists || trip.data()?['driverId'] != uid || trip.data()?['status'] != 'active' || seats < 1) {
          throw StateError('এই ট্রিপে আর আসন খালি নেই।');
        }
        transaction.update(tripRef, {
          'availableSeats': seats - 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.update(bookingRef, {
          'status': 'accepted',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
      return;
    }
    await bookingRef.update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveProfile({required String name, String? phone}) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('লগইন প্রয়োজন।');
    final profileRef = _db.collection('users').doc(user.uid);
    final existing = await profileRef.get();
    await profileRef.set({
      'uid': user.uid,
      'name': name.trim(),
      'phone': (phone ?? user.phoneNumber ?? '').trim(),
      'updatedAt': FieldValue.serverTimestamp(),
      if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _db.collection('driver_public_profiles').doc(user.uid).set({
      'uid': user.uid,
      'name': name.trim(),
      'phone': (phone ?? user.phoneNumber ?? '').trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> submitDriverVerification({
    required String name,
    required String licenseNumber,
    required String vehicleRegistration,
  }) => _db.collection('driver_verifications').doc(uid).set({
        'uid': uid,
        'name': name.trim(),
        'phone': _auth.currentUser?.phoneNumber ?? '',
        'licenseNumber': licenseNumber.trim(),
        'vehicleRegistration': vehicleRegistration.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

  Stream<Map<String, dynamic>?> watchMyVerification() => _db
      .collection('driver_verifications')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? d.data() : null);

  Future<void> submitDriverRating({
    required String bookingId,
    required String driverId,
    required int behavior,
    required int safety,
    required int trafficRules,
    String? comment,
  }) async {
    for (final value in [behavior, safety, trafficRules]) {
      if (value < 1 || value > 5) throw ArgumentError('রেটিং ১ থেকে ৫ হতে হবে।');
    }
    await _db.collection('driver_ratings').doc(bookingId).set({
      'bookingId': bookingId,
      'driverId': driverId,
      'reviewerId': uid,
      'behavior': behavior,
      'safety': safety,
      'trafficRules': trafficRules,
      'comment': (comment ?? '').trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> watchDriverRatings(String driverId) =>
      _db.collection('driver_ratings').where('driverId', isEqualTo: driverId)
          .orderBy('createdAt', descending: true).snapshots()
          .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  Stream<List<Map<String, dynamic>>> watchPendingVerifications() => _db
      .collection('driver_verifications')
      .where('status', isEqualTo: 'pending')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  Stream<List<Map<String, dynamic>>> watchOpenComplaints() => _db
      .collection('complaints')
      .where('status', isEqualTo: 'open')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());

  Future<void> setDriverVerificationStatus(String driverUid, String status) {
    if (!['approved', 'rejected'].contains(status)) {
      throw ArgumentError.value(status, 'status');
    }
    return _db.collection('driver_verifications').doc(driverUid).update({
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': uid,
    });
  }

  Future<void> setComplaintStatus(String complaintId, String status) {
    if (!['reviewed', 'resolved', 'dismissed'].contains(status)) {
      throw ArgumentError.value(status, 'status');
    }
    return _db.collection('complaints').doc(complaintId).update({
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': uid,
    });
  }

  Future<void> submitComplaint({
    required String category,
    required String description,
    String? bookingId,
  }) => _db.collection('complaints').add({
        'userId': uid,
        if (bookingId != null) 'bookingId': bookingId,
        'category': category,
        'description': description.trim(),
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
}
