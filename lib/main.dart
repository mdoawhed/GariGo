import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data/garigo_repository.dart';

String? firebaseStartupError;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    // Keep Firebase UID-based Firestore ownership without showing an OTP screen.
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  } catch (e) {
    // Keep the real Firebase error: a failed sign-in is not proof that the
    // phone has no internet connection.
    firebaseStartupError = e.toString();
  }
  runApp(const GariGoApp());
}

const green = Color(0xFF16834A);
const pale = Color(0xFFF3F8F3);

class GariGoApp extends StatelessWidget {
  const GariGoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'GariGo', debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: green), scaffoldBackgroundColor: pale, useMaterial3: true, appBarTheme: const AppBarTheme(backgroundColor: pale)),
    home: const GariGoHome(),
  );
}

class Trip {
  final String id, driverId, from, to, date, vehicle, phone, driver;
  final bool emptyReturn;
  final int seats;
  Trip({this.id = '', this.driverId = '', required this.from, required this.to, required this.date, required this.vehicle, required this.phone, required this.driver, this.emptyReturn = false, this.seats = 0});
  Map<String, dynamic> toJson() => {'from': from, 'to': to, 'date': date, 'vehicle': vehicle, 'phone': phone, 'driver': driver, 'emptyReturn': emptyReturn};
  factory Trip.fromJson(Map<String, dynamic> json) => Trip(id: json['id'] ?? '', driverId: json['driverId'] ?? '', from: json['from'] ?? '', to: json['to'] ?? '', date: json['date'] ?? '', vehicle: json['vehicleType'] ?? json['vehicle'] ?? '', phone: json['phone'] ?? '', driver: json['driverName'] ?? json['driver'] ?? 'চালক', emptyReturn: json['emptyReturn'] == true, seats: (json['availableSeats'] as num?)?.toInt() ?? 0);
}

class GariGoHome extends StatefulWidget {
  const GariGoHome({super.key});
  @override
  State<GariGoHome> createState() => _GariGoHomeState();
}

class _GariGoHomeState extends State<GariGoHome> {
  int tab = 0;
  GariGoRepository get repository => GariGoRepository();
  bool get online { try { return FirebaseAuth.instance.currentUser != null; } catch (_) { return false; } }
  final from = TextEditingController(text: 'ময়মনসিংহ');
  final to = TextEditingController(text: 'ঢাকা');
  final date = TextEditingController();
  final name = TextEditingController();
  final phone = TextEditingController();
  final vehicle = TextEditingController();
  final tripFrom = TextEditingController();
  final tripTo = TextEditingController();
  final tripDate = TextEditingController();
  final tripTime = TextEditingController();
  final tripPhone = TextEditingController();
  final tripSeats = TextEditingController(text: '4');
  final tripPrice = TextEditingController();
  final tripNotes = TextEditingController();
  File? selectedVehicleImage;
  bool uploadingTrip = false;
  String? editingTripId;
  String? editingPhotoUrl;
  String vehicleType = 'সব গাড়ি';
  bool searchApplied = false;
  bool showSearchForm = false;
  bool showAllTrips = false;
  bool driverMode = false;
  bool emptyReturnOnly = true;
  String locationLabel = 'লোকেশন এখনো নেওয়া হয়নি';
  String verificationStatus = 'আবেদন করা হয়নি';
  final List<Map<String, String>> bookingRequests = [];
  final List<Trip> trips = [
    Trip(from: 'ময়মনসিংহ', to: 'ঢাকা', date: 'আজ', vehicle: 'প্রাইভেট কার', phone: '01XXXXXXXXX', driver: 'রহিম'),
    Trip(from: 'ঢাকা', to: 'ময়মনসিংহ', date: 'আগামীকাল', vehicle: 'মাইক্রোবাস', phone: '01XXXXXXXXX', driver: 'করিম'),
    Trip(from: 'গফরগাঁও', to: 'ঢাকা', date: 'আজ', vehicle: 'হাইএস', phone: '01XXXXXXXXX', driver: 'জামাল'),
  ];
  final List<String> drivers = ['মোঃ রহিম উদ্দিন', 'মোঃ করিম মিয়া', 'মোঃ জামাল হোসেন'];
  @override
  void initState() {
    super.initState();
    _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedTrips = prefs.getString('garigo_trips');
    final savedBookings = prefs.getString('garigo_bookings');
    if (savedBookings != null) {
      try {
        final decodedBookings = jsonDecode(savedBookings) as List;
        bookingRequests.addAll(decodedBookings.map((e) => Map<String, String>.from(e)));
      } catch (_) {}
    }
    if (savedTrips != null) {
      try {
        final decoded = jsonDecode(savedTrips) as List;
        if (!mounted) return;
        setState(() {
          trips.removeWhere((t) => t.driver == 'আপনার পোস্ট');
          trips.addAll(decoded.map((e) => Trip.fromJson(Map<String, dynamic>.from(e))));
        });
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      name.text = prefs.getString('garigo_name') ?? '';
      phone.text = prefs.getString('garigo_phone') ?? '';
      tripPhone.text = phone.text;
      driverMode = prefs.getBool('garigo_driver_mode') ?? false;
      verificationStatus = prefs.getString('garigo_driver_verification_status') ?? 'আবেদন করা হয়নি';
    });
  }

  Future<void> _saveBookings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('garigo_bookings', jsonEncode(bookingRequests));
  }

  Future<void> _changeBookingStatus(int index, String status) async {
    if (index < 0 || index >= bookingRequests.length) return;
    setState(() => bookingRequests[index]['status'] = status);
    await _saveBookings();
  }

  Future<void> _getCurrentLocation() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        message('লোকেশন অনুমতি দেওয়া হয়নি। ফোনের Settings থেকে অনুমতি দিন।');
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        message('ফোনের Location/GPS চালু করুন।');
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() => locationLabel = 'অক্ষাংশ: ${position.latitude.toStringAsFixed(5)}, দ্রাঘিমাংশ: ${position.longitude.toStringAsFixed(5)}');
    } catch (_) {
      message('বর্তমান লোকেশন নেওয়া যায়নি। পরে আবার চেষ্টা করুন।');
    }
  }

  Future<void> _applyDriverVerification() async {
    if (!online) {
      message(firebaseStartupError == null
          ? 'Firebase অ্যাকাউন্ট তৈরি হয়নি। অ্যাপটি বন্ধ করে আবার খুলুন।'
          : 'Firebase চালু হয়নি: $firebaseStartupError');
      return;
    }
    final license = TextEditingController();
    final vehicleReg = TextEditingController();
    final applicant = TextEditingController(text: name.text);
    final result = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('চালক যাচাইয়ের আবেদন'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: applicant, decoration: const InputDecoration(labelText: 'চালকের নাম')),
        TextField(controller: license, decoration: const InputDecoration(labelText: 'ড্রাইভিং লাইসেন্স নম্বর')),
        TextField(controller: vehicleReg, decoration: const InputDecoration(labelText: 'গাড়ির রেজিস্ট্রেশন নম্বর')),
        const SizedBox(height: 8),
        const Text('তথ্য প্রশাসকের পর্যালোচনার জন্য পাঠানো হবে। আবেদন করলেই যাচাইকৃত হওয়া যাবে না.', style: TextStyle(fontSize: 12)),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('আবেদন পাঠান')),
      ],
    ));
    if (result == true) {
      if (applicant.text.trim().isEmpty || license.text.trim().isEmpty || vehicleReg.text.trim().isEmpty) {
        message('নাম, লাইসেন্স ও গাড়ির রেজিস্ট্রেশন নম্বর পূরণ করুন।');
      } else {
        try {
          await repository.submitDriverVerification(name: applicant.text, licenseNumber: license.text, vehicleRegistration: vehicleReg.text);
          if (mounted) { setState(() => verificationStatus = 'পর্যালোচনার অপেক্ষায়'); message('যাচাইয়ের আবেদন অনলাইনে পাঠানো হয়েছে।'); }
        } catch (e) { if (mounted) message('আবেদন পাঠানো যায়নি: $e'); }
      }
    }
    license.dispose(); vehicleReg.dispose(); applicant.dispose();
  }

  Future<void> _rateDriver(Map<String, dynamic> booking) async {
    int behavior = 5, safety = 5, trafficRules = 5;
    final comment = TextEditingController();
    final result = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('চালককে রেটিং দিন'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${booking['from'] ?? ''} → ${booking['to'] ?? ''}'),
          const SizedBox(height: 10),
          _ratingPicker('আচরণ', behavior, (v) => setDialogState(() => behavior = v)),
          _ratingPicker('নিরাপত্তা ও সতর্কতা', safety, (v) => setDialogState(() => safety = v)),
          _ratingPicker('ট্রাফিক আইন মেনে চলা', trafficRules, (v) => setDialogState(() => trafficRules = v)),
          TextField(controller: comment, maxLines: 2, decoration: const InputDecoration(labelText: 'মন্তব্য (ঐচ্ছিক)')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('পরে')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('রেটিং জমা দিন')),
        ],
      ),
    ));
    if (result == true) {
      try {
        await repository.submitDriverRating(
          bookingId: booking['id'], driverId: booking['driverId'],
          behavior: behavior, safety: safety, trafficRules: trafficRules,
          comment: comment.text,
        );
        if (mounted) message('আপনার রেটিং জমা হয়েছে।');
      } catch (e) { if (mounted) message('রেটিং জমা হয়নি: $e'); }
    }
    comment.dispose();
  }

  Widget _ratingPicker(String label, int value, ValueChanged<int> onChanged) => Row(
    children: [
      Expanded(child: Text(label)),
      DropdownButton<int>(
        value: value,
        items: List.generate(5, (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1} / 5'))),
        onChanged: (v) { if (v != null) onChanged(v); },
      ),
    ],
  );

  Future<void> _adminSetVerification(String uid, String status) async {
    try {
      await repository.setDriverVerificationStatus(uid, status);
      if (mounted) message(status == 'approved' ? 'চালক যাচাই অনুমোদন হয়েছে।' : 'আবেদন প্রত্যাখ্যান হয়েছে।');
    } catch (e) { if (mounted) message('আপডেট করা যায়নি: $e'); }
  }

  Future<void> _adminSetComplaint(String id, String status) async {
    try {
      await repository.setComplaintStatus(id, status);
      if (mounted) message('অভিযোগের অবস্থা আপডেট হয়েছে।');
    } catch (e) { if (mounted) message('অভিযোগ আপডেট হয়নি: $e'); }
  }

  Widget _adminPanel() {
    if (!online) return const SizedBox.shrink();
    return FutureBuilder<IdTokenResult>(
    future: FirebaseAuth.instance.currentUser?.getIdTokenResult(true),
    builder: (context, tokenSnapshot) {
      final isAdmin = tokenSnapshot.data?.claims?['admin'] == true;
      if (tokenSnapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator());
      if (!isAdmin) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Divider(height: 32),
        const Text('অ্যাডমিন প্যানেল', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const Text('শুধু অনুমোদিত অ্যাডমিন অ্যাকাউন্টে এই অংশ দেখা যাবে।'),
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: repository.watchPendingVerifications(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text('যাচাই আবেদন লোড হয়নি: ${snapshot.error}');
            final items = snapshot.data ?? [];
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const ListTile(title: Text('চালক যাচাইয়ের অপেক্ষমাণ আবেদন')),
              if (items.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('নতুন আবেদন নেই।')),
              ...items.map((v) => Card(child: ListTile(
                title: Text(v['name'] ?? 'নাম নেই'),
                subtitle: Text('লাইসেন্স: ${v['licenseNumber'] ?? ''}\nগাড়ি: ${v['vehicleRegistration'] ?? ''}\nUID: ${v['id'] ?? ''}'),
                isThreeLine: true,
                trailing: Wrap(children: [
                  IconButton(tooltip: 'অনুমোদন', icon: const Icon(Icons.verified, color: green), onPressed: () => _adminSetVerification(v['id'], 'approved')),
                  IconButton(tooltip: 'প্রত্যাখ্যান', icon: const Icon(Icons.close, color: Colors.red), onPressed: () => _adminSetVerification(v['id'], 'rejected')),
                ]),
              ))),
            ]);
          },
        ),
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: repository.watchOpenComplaints(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text('অভিযোগ লোড হয়নি: ${snapshot.error}');
            final items = snapshot.data ?? [];
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const ListTile(title: Text('খোলা অভিযোগ')),
              if (items.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('খোলা অভিযোগ নেই।')),
              ...items.map((v) => Card(child: ListTile(
                title: Text(v['category'] ?? 'অভিযোগ'),
                subtitle: Text(v['description'] ?? ''),
                trailing: IconButton(tooltip: 'পর্যালোচিত', icon: const Icon(Icons.done_all, color: green), onPressed: () => _adminSetComplaint(v['id'], 'reviewed')),
              ))),
            ]);
          },
        ),
      ]);
    },
      );
  }
  bool _validBangladeshPhone(String value) {
    final number = value.trim();
    if (number.length != 11 || !number.startsWith('01')) return false;
    if (!'3456789'.contains(number[2])) return false;
    return number.codeUnits.every((unit) => unit >= 48 && unit <= 57);
  }

  Future<void> _deleteOwnTrip(Trip trip) async {
    if (trip.driver != 'আপনার পোস্ট') return;
    setState(() => trips.remove(trip));
    await _saveTrips();
    message('আপনার পোস্টটি এই ফোন থেকে মুছে ফেলা হয়েছে।');
  }

  void _clearSearch() {
    setState(() {
      from.clear();
      to.clear();
      date.clear();
      vehicleType = 'সব গাড়ি';
      searchApplied = false;
    });
  }

  Future<void> _saveTrips() async {
    final prefs = await SharedPreferences.getInstance();
    final ownTrips = trips.where((t) => t.driver == 'আপনার পোস্ট').map((t) => t.toJson()).toList();
    await prefs.setString('garigo_trips', jsonEncode(ownTrips));
  }

  @override
  void dispose() {
    from.dispose(); to.dispose(); date.dispose(); name.dispose(); phone.dispose(); vehicle.dispose();
    tripFrom.dispose(); tripTo.dispose(); tripDate.dispose(); tripTime.dispose(); tripPhone.dispose(); tripSeats.dispose(); tripPrice.dispose(); tripNotes.dispose(); super.dispose();
  }

  void message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  Future<void> pickDate(TextEditingController controller) async {
    final now = DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: now, firstDate: now, lastDate: now.add(const Duration(days: 365)), helpText: 'যাত্রার তারিখ নির্বাচন করুন');
    if (picked != null) controller.text = '${picked.day}/${picked.month}/${picked.year}';
  }

  Future<void> pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'গাড়ি খালি হওয়ার সময় নির্বাচন করুন');
    if (picked != null) tripTime.text = picked.format(context);
  }

  Future<void> requestBooking(Trip trip) async {
    if (!online) { message('অনলাইন সংযোগ পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।'); return; }
    if (trip.id.isEmpty || trip.driverId.isEmpty) { message('এই নমুনা পোস্টে অনলাইন বুকিং সম্ভব নয়।'); return; }
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('বুকিংয়ের অনুরোধ'),
      content: Text('রুট: ${trip.from} → ${trip.to}\nগাড়ি: ${trip.vehicle}\nচালককে বুকিং অনুরোধ পাঠাবেন?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ফিরে যান')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('অনুরোধ দিন')),
      ],
    ));
    if (ok == true && mounted) {
      try {
        await repository.requestBooking(tripId: trip.id, driverId: trip.driverId, from: trip.from, to: trip.to, date: trip.date, vehicleType: trip.vehicle);
        message('বুকিং অনুরোধ চালকের কাছে পাঠানো হয়েছে।');
      } catch (e) { message('বুকিং পাঠানো যায়নি: $e'); }
    }
  }

  Future<void> _pickVehicleImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 78,
        maxWidth: 1400,
      );
      if (picked != null && mounted) {
        final file = File(picked.path);
        if (await file.length() > 5 * 1024 * 1024) {
          message('ছবির সাইজ ৫ এমবির কম হতে হবে।');
          return;
        }
        setState(() => selectedVehicleImage = file);
      }
    } catch (e) {
      if (mounted) message('ছবি নির্বাচন করা যায়নি: $e');
    }
  }

  Future<void> postTrip() async {
    if (!online) {
      message(firebaseStartupError == null ? 'Firebase অ্যাকাউন্ট তৈরি হয়নি। অ্যাপটি বন্ধ করে আবার খুলুন।' : 'Firebase চালু হয়নি: $firebaseStartupError');
      return;
    }
    final seatCount = int.tryParse(tripSeats.text.trim());
    final fareText = tripPrice.text.trim();
    final fare = fareText.isEmpty ? null : int.tryParse(fareText);
    if (name.text.trim().isEmpty || !_validBangladeshPhone(tripPhone.text) ||
        tripFrom.text.trim().isEmpty || tripTo.text.trim().isEmpty ||
        tripFrom.text.trim().toLowerCase() == tripTo.text.trim().toLowerCase() ||
        vehicle.text.trim().isEmpty || tripDate.text.trim().isEmpty ||
        tripTime.text.trim().isEmpty || seatCount == null || seatCount < 1 || seatCount > 20 ||
        (fareText.isNotEmpty && (fare == null || fare < 0))) {
      message('নাম, সঠিক মোবাইল, ভিন্ন দুটি স্থান, তারিখ, সময়, গাড়ির মডেল এবং ১–২০ আসন দিন। ভাড়া দিলে শুধু সংখ্যা লিখুন।');
      return;
    }
    setState(() => uploadingTrip = true);
    String? photoUrl;
    try {
      if (selectedVehicleImage != null) {
        final uid = FirebaseAuth.instance.currentUser!.uid;
        final ref = FirebaseStorage.instance.ref().child(
          'trip_photos/$uid/${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        final upload = await ref.putFile(
          selectedVehicleImage!,
          SettableMetadata(contentType: 'image/jpeg'),
        );
        photoUrl = await upload.ref.getDownloadURL();
      }
      await repository.saveProfile(name: name.text, phone: tripPhone.text.trim());
      final details = {
        'from': tripFrom.text.trim(), 'to': tripTo.text.trim(),
        'date': tripDate.text.trim(), 'availabilityTime': tripTime.text.trim(),
        'vehicleType': vehicle.text.trim(), 'availableSeats': seatCount,
        'emptyReturn': true, 'driverName': name.text.trim(),
        'driverPhone': tripPhone.text.trim(), 'price': fare,
        'notes': tripNotes.text.trim(),
        if (photoUrl != null) 'photoUrl': photoUrl,
      };
      if (editingTripId != null) {
        await repository.updateTrip(editingTripId!, details);
      } else {
        await repository.publishTrip(
          from: tripFrom.text, to: tripTo.text, date: tripDate.text,
          vehicleType: vehicle.text, availableSeats: seatCount,
          emptyReturn: true, driverName: name.text.trim(),
          driverPhone: tripPhone.text.trim(), photoUrl: photoUrl,
          availabilityTime: tripTime.text.trim(), price: fare,
          notes: tripNotes.text.trim(),
        );
      }
      if (!mounted) return;
      setState(() {
        tab = 0;
        showAllTrips = true;
        tripFrom.clear();
        tripTo.clear();
        editingTripId = null;
        editingPhotoUrl = null;
        tripDate.clear(); tripTime.clear(); tripPhone.clear();
        tripSeats.text = '4'; tripPrice.clear(); tripNotes.clear();
        vehicle.clear(); selectedVehicleImage = null;
      });
      message('গাড়ির তথ্য খালি গাড়ির তালিকায় প্রকাশ হয়েছে।');
    } catch (e) {
      if (mounted) message('গাড়ি যোগ করা যায়নি: $e');
    } finally {
      if (mounted) setState(() => uploadingTrip = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageTitle = tab == 3 ? 'গাড়ি যোগ করুন' : tab == 1 ? 'খালি গাড়ি' : 'GariGo';
    final isHome = tab == 0 && !showSearchForm && !showAllTrips;
    return Scaffold(
      appBar: AppBar(
        leading: isHome ? null : IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() { tab = 0; showSearchForm = false; showAllTrips = false; }),
        ),
        elevation: 0,
        backgroundColor: green,
        foregroundColor: Colors.white,
        titleSpacing: 18,
        title: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.directions_car_filled_rounded, color: green, size: 25),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('GariGo', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 21, letterSpacing: .3)),
            Text(isHome ? 'গাড়ি খুঁজুন, যাত্রা সহজ করুন।' : pageTitle,
              style: const TextStyle(fontSize: 10, color: Colors.white70)),
          ]),
        ]),
      ),
      body: tab == 3 ? postPage()
          : tab == 1 ? returnPage()
          : (showSearchForm ? searchPage() : showAllTrips ? allTripsPage() : homePage()),
    );
  }

  Widget homePage() => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFFEAF6EE), Color(0xFFF7FAF7), Colors.white],
      ),
    ),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF16834A), Color(0xFF075D35)],
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [BoxShadow(color: green.withOpacity(.20), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(30)),
                child: const Text('সহজ যাত্রার বিশ্বস্ত সঙ্গী', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 17),
              const Text('আপনার যাত্রা\nহোক আরও সহজ!', style: TextStyle(color: Colors.white, fontSize: 27, height: 1.25, fontWeight: FontWeight.w800)),
              const SizedBox(height: 9),
              const Text('গাড়ি খুঁজুন অথবা আপনার গাড়ি যুক্ত করুন এক জায়গায়।', style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5)),
              const SizedBox(height: 12),
              const Align(alignment: Alignment.centerRight, child: Icon(Icons.directions_car_filled_rounded, color: Colors.white24, size: 62)),
            ]),
          ),
          const SizedBox(height: 28),
          const Text('আপনি কী করতে চান?', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF173B28))),
          const SizedBox(height: 6),
          const Text('নিচের একটি অপশন বেছে নিন', style: TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 17),
          _homeActionCard(
            icon: Icons.add_road_rounded,
            title: 'গাড়ি যোগ করুন',
            subtitle: 'আপনার গাড়ির তথ্য ও যাত্রার রুট পোস্ট করুন',
            tag: 'চালকদের জন্য',
            onTap: () => setState(() { tab = 3; showSearchForm = false; showAllTrips = false; }),
          ),
          const SizedBox(height: 15),
          _homeActionCard(
            icon: Icons.travel_explore_rounded,
            title: 'খালি গাড়ি খুঁজুন',
            subtitle: 'আপনার গন্তব্যের পথে কোন গাড়ি যাচ্ছে খুঁজে নিন',
            tag: 'যাত্রীদের জন্য',
            onTap: () => setState(() { showSearchForm = true; showAllTrips = false; }),
          ),
          const SizedBox(height: 15),
          _homeActionCard(
            icon: Icons.directions_car_filled_rounded,
            title: 'খালি গাড়ির তালিকা',
            subtitle: 'চালকদের পোস্ট করা সব সক্রিয় গাড়ির বিস্তারিত দেখুন',
            tag: 'সব গাড়ি এক জায়গায়',
            onTap: () => setState(() { showAllTrips = true; showSearchForm = false; }),
          ),
          const SizedBox(height: 25),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.verified_user_outlined, size: 15, color: green.withOpacity(.8)),
            const SizedBox(width: 6),
            const Text('সহজ • নিরাপদ • সুবিধাজনক', style: TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w500)),
          ]),
        ],
      ),
    ),
  );


  Widget allTripsPage() => StreamBuilder<List<Map<String, dynamic>>>(
    stream: online ? repository.watchAvailableTrips() : null,
    builder: (context, snapshot) {
      final items = snapshot.data ?? [];
      return ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          IconButton(onPressed: () => setState(() => showAllTrips = false), icon: const Icon(Icons.arrow_back)),
          const Expanded(child: Text('খালি গাড়ির তালিকা', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold))),
          IconButton(onPressed: () => setState(() {}), tooltip: 'রিফ্রেশ', icon: const Icon(Icons.refresh)),
        ]),
        const Text('চালকদের পোস্ট করা সব সক্রিয় গাড়ির তথ্য এখানে দেখা যাবে।'),
        if (!online) const Padding(padding: EdgeInsets.all(12), child: Text('অনলাইন সংযোগ পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।')),
        if (snapshot.hasError) Text('ডেটা লোড হয়নি: ${snapshot.error}'),
        if (online && snapshot.connectionState == ConnectionState.waiting) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
        if (online && !snapshot.hasError && snapshot.connectionState != ConnectionState.waiting && items.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Text('এখনো কোনো সক্রিয় গাড়ির পোস্ট নেই।')),
        ...items.map((m) {
          final driverName = (m['driverName'] ?? 'নাম দেওয়া হয়নি').toString();
          final driverPhone = (m['driverPhone'] ?? '').toString();
          return Card(
            margin: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if ((m['photoUrl'] ?? '').toString().isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      m['photoUrl'].toString(),
                      width: double.infinity,
                      height: 175,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                if ((m['photoUrl'] ?? '').toString().isNotEmpty) const SizedBox(height: 10),
                Row(children: [
                  const CircleAvatar(backgroundColor: Color(0xFFE8F5EC), child: Icon(Icons.directions_car, color: green)),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${m['from'] ?? ''} → ${m['to'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                ]),
                const Divider(),
                _detailLine(Icons.directions_car_filled, 'গাড়ি', (m['vehicleType'] ?? 'উল্লেখ নেই').toString()),
                _detailLine(Icons.person_outline, 'চালক', driverName),
                _detailLine(Icons.phone_outlined, 'মোবাইল নম্বর', driverPhone.isEmpty ? 'নম্বর পাওয়া যায়নি' : driverPhone),
                _detailLine(Icons.calendar_month, 'তারিখ', (m['date'] ?? 'উল্লেখ নেই').toString()),
                _detailLine(Icons.access_time, 'খালি হওয়ার সময়', (m['availabilityTime'] ?? 'সময় দেওয়া হয়নি').toString()),
                _detailLine(Icons.event_seat_outlined, 'খালি আসন', (m['availableSeats'] ?? 0).toString()),
                if (m['price'] != null) _detailLine(Icons.payments_outlined, 'আনুমানিক ভাড়া', '৳${m['price']}'),
                _detailLine(Icons.info_outline, 'ধরন', m['emptyReturn'] == true ? 'খালি ফেরত গাড়ি' : 'সাধারণ ট্রিপ'),
                if ((m['notes'] ?? '').toString().isNotEmpty) _detailLine(Icons.notes, 'অতিরিক্ত তথ্য', m['notes'].toString()),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: driverPhone.trim().isEmpty ? null : () async {
                          final uri = Uri(scheme: 'tel', path: driverPhone.trim());
                          try {
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri);
                            } else if (mounted) {
                              message('ফোনের কল অপশন খোলা যায়নি।');
                            }
                          } catch (_) {
                            if (mounted) message('ফোনের কল অপশন খোলা যায়নি।');
                          }
                        },
                        icon: const Icon(Icons.call),
                        label: const Text('যোগাযোগ করুন'),
                      ),
                      TextButton.icon(
                        onPressed: () => requestBooking(Trip(
                          id: (m['id'] ?? '').toString(), driverId: (m['driverId'] ?? '').toString(),
                          from: (m['from'] ?? '').toString(), to: (m['to'] ?? '').toString(),
                          date: (m['date'] ?? '').toString(), vehicle: (m['vehicleType'] ?? '').toString(),
                          phone: driverPhone, driver: driverName,
                          emptyReturn: m['emptyReturn'] == true,
                          seats: (m['availableSeats'] as num?)?.toInt() ?? 0,
                        )),
                        icon: const Icon(Icons.bookmark_add_outlined), label: const Text('বুকিং অনুরোধ'),
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          );
        }),
      ]);
    },
  );

  Widget _detailLine(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Icon(icon, size: 18, color: green),
      const SizedBox(width: 8),
      Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
      Expanded(child: Text(value)),
    ]),
  );

  Widget _homeActionCard({
    required IconData icon, required String title, required String subtitle,
    required String tag, required VoidCallback onTap,
  }) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFDCEBE0)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.035), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Row(children: [
          Container(
            width: 58, height: 58,
            decoration: BoxDecoration(color: const Color(0xFFE8F5EC), borderRadius: BorderRadius.circular(18)),
            child: Icon(icon, color: green, size: 31),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tag, style: const TextStyle(fontSize: 10, color: green, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 17, color: Color(0xFF173B28), fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.black54, height: 1.4)),
          ])),
          const SizedBox(width: 5),
          const Icon(Icons.arrow_forward_ios_rounded, size: 17, color: green),
        ]),
      ),
    ),
  );

  Widget searchPage() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(20)), child: const Text('আপনার যাত্রা শুরু হোক সহজে\nবিশ্বস্ত গাড়ি ও ড্রাইভার খুঁজুন এক জায়গায়।', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
    if (driverMode) Card(color: Colors.white, child: ListTile(leading: const Icon(Icons.drive_eta, color: green), title: const Text('চালক মোড চালু আছে'), subtitle: const Text('নিজের গাড়ির ট্রিপ পোস্ট করুন অথবা ড্রাইভার প্রোফাইল দেখুন।'), trailing: TextButton(onPressed: () => setState(() => tab = 3), child: const Text('পোস্ট করুন')))),
    const SizedBox(height: 18), const Text('কোথায় যেতে চান?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10), TextField(controller: from, decoration: const InputDecoration(labelText: 'কোথা থেকে', prefixIcon: Icon(Icons.my_location), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: to, decoration: const InputDecoration(labelText: 'কোথায় যাবেন', prefixIcon: Icon(Icons.location_on_outlined), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: date, readOnly: true, onTap: () => pickDate(date), decoration: const InputDecoration(labelText: 'যাত্রার তারিখ', prefixIcon: Icon(Icons.calendar_month), border: OutlineInputBorder())),
    const SizedBox(height: 10), DropdownButtonFormField<String>(value: vehicleType, decoration: const InputDecoration(labelText: 'গাড়ির ধরন', border: OutlineInputBorder()), items: ['সব গাড়ি', 'প্রাইভেট কার', 'মাইক্রোবাস', 'হাইএস', 'পিকআপ', 'ট্রাক'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => vehicleType = v ?? 'সব গাড়ি')),
    const SizedBox(height: 12), FilledButton.icon(onPressed: () => setState(() { searchApplied = true; tab = 1; }), icon: const Icon(Icons.search), label: const Text('গাড়ি খুঁজুন')),
    const SizedBox(height: 8), OutlinedButton.icon(onPressed: _clearSearch, icon: const Icon(Icons.clear_all), label: const Text('অনুসন্ধান মুছুন')),
    const SizedBox(height: 8), OutlinedButton.icon(onPressed: _getCurrentLocation, icon: const Icon(Icons.my_location), label: const Text('আমার বর্তমান লোকেশন নিন')),
    Text(locationLabel, style: const TextStyle(fontSize: 12, color: Colors.black54)),
    const SizedBox(height: 8), const Text('গাড়ির তথ্য দেখতে ইন্টারনেট সংযোগ চালু রাখুন।', style: TextStyle(color: Colors.black54, fontSize: 12)),
  ]);

  Widget returnPage() {
    final qFrom = from.text.trim().toLowerCase();
    final qTo = to.text.trim().toLowerCase();
    final qDate = date.text.trim();
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: online ? repository.watchAvailableTrips() : null,
      builder: (context, snapshot) {
        final liveTrips = snapshot.data ?? [];
        final matches = liveTrips.map((m) => Trip(
          id: m['id'] ?? '', driverId: m['driverId'] ?? '',
          from: (m['from'] ?? '').toString(), to: (m['to'] ?? '').toString(),
          date: (m['date'] ?? '').toString(),
          vehicle: (m['vehicleType'] ?? m['vehicle'] ?? '').toString(),
          phone: (m['driverPhone'] ?? m['phone'] ?? '').toString(),
          driver: (m['driverName'] ?? m['driver'] ?? 'GariGo চালক').toString(),
          emptyReturn: m['emptyReturn'] == true,
          seats: (m['availableSeats'] as num?)?.toInt() ?? 0,
        )).where((t) {
          final routeOk = !searchApplied ||
              ((qFrom.isEmpty || t.from.toLowerCase().contains(qFrom)) &&
               (qTo.isEmpty || t.to.toLowerCase().contains(qTo)));
          final dateOk = !searchApplied || qDate.isEmpty || t.date.trim() == qDate;
          final typeOk = vehicleType == 'সব গাড়ি' || t.vehicle == vehicleType;
          return routeOk && dateOk && typeOk && t.seats > 0;
        }).toList();
        return ListView(padding: const EdgeInsets.all(16), children: [
          const Text('অনলাইনে পাওয়া গাড়ি', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
          const Text('অন্য চালকদের প্রকাশ করা সক্রিয় ট্রিপ এখানে দেখা যাবে।'),
          if (!online) const Padding(padding: EdgeInsets.all(12), child: Text('অনলাইন সংযোগ পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।')),
          if (snapshot.hasError) Text('ডেটা লোড হয়নি: ${snapshot.error}'),
          if (snapshot.connectionState == ConnectionState.waiting && online) const Center(child: CircularProgressIndicator()),
          if (online && !snapshot.hasError && snapshot.connectionState != ConnectionState.waiting && matches.isEmpty)
            const Padding(padding: EdgeInsets.all(20), child: Text('এখনো কোনো অনলাইন গাড়ির পোস্ট নেই।')),
          ...matches.map((t) => Card(child: Column(children: [
            ListTile(
              leading: const CircleAvatar(backgroundColor: green, child: Icon(Icons.local_taxi, color: Colors.white)),
              title: Text('${t.from} → ${t.to}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${t.vehicle} • ${t.date}\nচালক: ${t.driver}${t.phone.isNotEmpty ? '\\nযোগাযোগ: ${t.phone}' : ''}\nখালি আসন: ${t.seats}\n${t.emptyReturn ? 'খালি ফেরত গাড়ি' : 'যাত্রীসহ ট্রিপ'}'),
              isThreeLine: true,
              trailing: IconButton(tooltip: 'বুকিং অনুরোধ', icon: const Icon(Icons.bookmark_add_outlined, color: green), onPressed: () => requestBooking(t)),
            ),
            if (t.driverId.isNotEmpty) StreamBuilder<List<Map<String, dynamic>>>(
              stream: repository.watchDriverRatings(t.driverId),
              builder: (context, ratingSnapshot) {
                final ratings = ratingSnapshot.data ?? [];
                if (ratings.isEmpty) return const Padding(padding: EdgeInsets.only(left: 16, right: 16, bottom: 12), child: Align(alignment: Alignment.centerLeft, child: Text('এখনো কোনো যাচাইকৃত যাত্রার রেটিং নেই।', style: TextStyle(fontSize: 12, color: Colors.black54))));
                double avg(String key) => ratings.map((r) => (r[key] as num?)?.toDouble() ?? 0).fold<double>(0, (a, b) => a + b) / ratings.length;
                return Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Align(alignment: Alignment.centerLeft, child: Text('রেটিং • আচরণ ${avg('behavior').toStringAsFixed(1)} / নিরাপত্তা ${avg('safety').toStringAsFixed(1)} / ট্রাফিক আইন ${avg('trafficRules').toStringAsFixed(1)}', style: const TextStyle(fontSize: 12, color: Colors.black87))));
              },
            ),
          ]))),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () => setState(() => tab = 3), icon: const Icon(Icons.add), label: const Text('নিজের গাড়ির পোস্ট দিন')),
        ]);
      },
    );
  }

  Widget driverPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('চালকের বুকিং অনুরোধ', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const Text('আপনার ট্রিপের জন্য যাত্রীদের পাঠানো অনুরোধ এখানে দেখাবে।'),
    const SizedBox(height: 12),
    if (!online) const Text('অনলাইন সংযোগ পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।'),
    if (online) StreamBuilder<List<Map<String, dynamic>>>(
      stream: repository.watchDriverBookings(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text('বুকিং লোড হয়নি: ${snapshot.error}');
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        final items = snapshot.data ?? [];
        if (items.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('এখনো কোনো বুকিং অনুরোধ আসেনি।'));
        return Column(children: items.map((b) {
          final status = b['status'] ?? 'pending';
          final label = status == 'pending' ? 'অপেক্ষমাণ' : status == 'accepted' ? 'গৃহীত' : status == 'rejected' ? 'বাতিল' : status == 'completed' ? 'সম্পন্ন' : status;
          return Card(child: ListTile(
            title: Text('${b['from'] ?? ''} → ${b['to'] ?? ''}'),
            subtitle: Text('${b['vehicleType'] ?? ''} • ${b['date'] ?? ''}\nঅবস্থা: $label'),
            isThreeLine: true,
            trailing: status == 'pending' ? Wrap(spacing: 2, children: [
              IconButton(tooltip: 'গ্রহণ করুন', icon: const Icon(Icons.check_circle, color: green), onPressed: () => _setOnlineBookingStatus(b['id'], 'accepted')),
              IconButton(tooltip: 'বাতিল করুন', icon: const Icon(Icons.cancel_outlined, color: Colors.red), onPressed: () => _setOnlineBookingStatus(b['id'], 'rejected')),
            ]) : status == 'accepted' ? IconButton(tooltip: 'যাত্রা সম্পন্ন', icon: const Icon(Icons.flag_outlined, color: green), onPressed: () => _setOnlineBookingStatus(b['id'], 'completed')) : null,
          ));
        }).toList());
      },
    ),
    const Divider(height: 28),
    const Text('আমার গাড়ির পোস্ট', style: TextStyle(fontWeight: FontWeight.bold)),
    if (online) StreamBuilder<List<Map<String, dynamic>>>(
      stream: repository.watchMyTrips(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text('নিজের পোস্ট লোড হয়নি: ${snapshot.error}');
        if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator());
        final ownTrips = snapshot.data ?? [];
        if (ownTrips.isEmpty) return const Padding(padding: EdgeInsets.all(8), child: Text('আপনার কোনো সক্রিয় পোস্ট নেই।'));
        return Column(children: ownTrips.where((t) => t['status'] == 'active').map((t) => Card(child: ListTile(
          title: Text('${t['from'] ?? ''} → ${t['to'] ?? ''}'),
          subtitle: Text('${t['vehicleType'] ?? ''} • খালি আসন: ${t['availableSeats'] ?? 0}\nতারিখ: ${t['date'] ?? ''} • সময়: ${t['availabilityTime'] ?? 'দেওয়া হয়নি'}'),
          trailing: Wrap(spacing: 0, children: [
            IconButton(tooltip: 'সম্পাদনা', icon: const Icon(Icons.edit_outlined, color: green), onPressed: () => _editOnlineTrip(t)),
            IconButton(tooltip: 'পোস্ট বন্ধ করুন', icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => _cancelOnlineTrip(t['id'])),
          ]),
        ))).toList());
      },
    ),
    if (!online) const Text('অনলাইন সংযোগ পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।'),
    const Divider(height: 28),
    const Text('চালক যাচাই', style: TextStyle(fontWeight: FontWeight.bold)),
    Card(child: ListTile(leading: const Icon(Icons.verified_user_outlined, color: green), title: const Text('চালক যাচাই আবেদন'), subtitle: Text('আবেদনের অবস্থা: $verificationStatus'), trailing: const Icon(Icons.chevron_right), onTap: _applyDriverVerification)),
    if (online) StreamBuilder<Map<String, dynamic>?>(
      stream: repository.watchMyVerification(),
      builder: (context, snapshot) {
        final status = snapshot.data?['status'];
        if (status == null) return const SizedBox.shrink();
        final label = status == 'approved' ? 'অনুমোদিত' : status == 'rejected' ? 'প্রত্যাখ্যাত' : 'পর্যালোচনার অপেক্ষায়';
        return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text('অনলাইন যাচাইয়ের অবস্থা: $label'));
      },
    ),
    const Text('লাইসেন্স ও গাড়ির কাগজপত্র প্রশাসনিকভাবে যাচাই না হওয়া পর্যন্ত চালক যাচাইকৃত হিসেবে দেখানো হবে না.', style: TextStyle(color: Colors.black54, fontSize: 12)),
    _adminPanel(),
  ]);

  Future<void> _submitComplaint() async {
    if (!online) { message('অনলাইন সংযোগ পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।'); return; }
    final description = TextEditingController();
    String category = 'নিরাপত্তা';
    final ok = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('অভিযোগ / নিরাপত্তা রিপোর্ট'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(labelText: 'বিষয়'),
            items: ['নিরাপত্তা', 'খারাপ আচরণ', 'ভাড়া / বুকিং সমস্যা', 'অন্যান্য'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) { if (v != null) setDialogState(() => category = v); },
          ),
          TextField(controller: description, maxLines: 4, decoration: const InputDecoration(labelText: 'ঘটনার বিবরণ')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('বাতিল')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('পাঠান')),
        ],
      ),
    ));
    if (ok == true) {
      if (description.text.trim().length < 8) { message('অন্তত ৮ অক্ষরে ঘটনার বিবরণ লিখুন।'); }
      else {
        try { await repository.submitComplaint(category: category, description: description.text); if (mounted) message('অভিযোগ প্রশাসকের কাছে পাঠানো হয়েছে।'); }
        catch (e) { if (mounted) message('অভিযোগ পাঠানো যায়নি: $e'); }
      }
    }
    description.dispose();
  }

  void _editOnlineTrip(Map<String, dynamic> trip) {
    setState(() {
      editingTripId = (trip['id'] ?? '').toString();
      editingPhotoUrl = (trip['photoUrl'] ?? '').toString();
      name.text = (trip['driverName'] ?? name.text).toString();
      tripPhone.text = (trip['driverPhone'] ?? '').toString();
      tripFrom.text = (trip['from'] ?? '').toString();
      tripTo.text = (trip['to'] ?? '').toString();
      tripDate.text = (trip['date'] ?? '').toString();
      tripTime.text = (trip['availabilityTime'] ?? '').toString();
      tripSeats.text = (trip['availableSeats'] ?? 4).toString();
      tripPrice.text = (trip['price'] ?? '').toString();
      tripNotes.text = (trip['notes'] ?? '').toString();
      vehicle.text = (trip['vehicleType'] ?? '').toString();
      selectedVehicleImage = null;
      tab = 3;
    });
  }

  void _clearTripForm() {
    setState(() {
      editingTripId = null;
      editingPhotoUrl = null;
      tripFrom.clear(); tripTo.clear(); tripDate.clear(); tripTime.clear();
      tripPhone.clear(); tripSeats.text = '4'; tripPrice.clear(); tripNotes.clear();
      vehicle.clear(); selectedVehicleImage = null;
    });
  }

  Future<void> _cancelOnlineTrip(String id) async {
    try { await repository.cancelTrip(id); if (mounted) message('গাড়ির পোস্ট বন্ধ করা হয়েছে।'); }
    catch (e) { if (mounted) message('পোস্ট বন্ধ করা যায়নি: $e'); }
  }

  Future<void> _setOnlineBookingStatus(String id, String status) async {
    try {
      await repository.updateBookingStatus(id, status);
      if (mounted) message(status == 'accepted' ? 'বুকিং গ্রহণ করা হয়েছে।' : status == 'rejected' ? 'বুকিং বাতিল করা হয়েছে।' : 'যাত্রা সম্পন্ন হিসেবে চিহ্নিত হয়েছে।');
    } catch (e) { if (mounted) message('অবস্থা আপডেট হয়নি: $e'); }
  }

  Widget postPage() => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      Text(editingTripId == null ? 'গাড়ি যোগ করুন' : 'গাড়ির তথ্য সম্পাদনা', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: Color(0xFF173B28))),
      const SizedBox(height: 6),
      const Text('আপনার খালি গাড়ির তথ্য দিন। প্রকাশ করলে খালি গাড়ির তালিকায় দেখা যাবে।', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 20),
      _formField(
        controller: name,
        label: 'চালকের নাম',
        hint: 'আপনার পুরো নাম লিখুন',
        icon: Icons.person_outline,
      ),
      const SizedBox(height: 13),
      _formField(
        controller: tripPhone,
        label: 'চালকের মোবাইল নম্বর',
        hint: 'যেমন: 01XXXXXXXXX',
        icon: Icons.phone_outlined,
        keyboardType: TextInputType.phone,
      ),
      const SizedBox(height: 13),
      _formField(
        controller: tripFrom,
        label: 'কোথা থেকে খালি আসবে',
        hint: 'যেমন: ঢাকা',
        icon: Icons.trip_origin,
      ),
      const SizedBox(height: 13),
      _formField(
        controller: tripTo,
        label: 'কোথায় আসবে',
        hint: 'যেমন: গফরগাঁও',
        icon: Icons.location_on_outlined,
      ),
      const SizedBox(height: 13),
      TextField(
        controller: tripDate,
        readOnly: true,
        onTap: () => pickDate(tripDate),
        decoration: const InputDecoration(
          labelText: 'কত তারিখে গাড়ি খালি আসবে',
          hintText: 'তারিখ নির্বাচন করুন',
          prefixIcon: Icon(Icons.calendar_month),
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 13),
      TextField(controller: tripTime, readOnly: true, onTap: pickTime, decoration: const InputDecoration(labelText: 'কখন গাড়ি খালি হবে', hintText: 'সময় নির্বাচন করুন', prefixIcon: Icon(Icons.access_time), border: OutlineInputBorder())),
      const SizedBox(height: 13),
      _formField(controller: tripSeats, label: 'কয়টি আসন খালি আছে', hint: '১ থেকে ২০', icon: Icons.event_seat_outlined, keyboardType: TextInputType.number),
      const SizedBox(height: 13),
      _formField(controller: tripPrice, label: 'আনুমানিক ভাড়া (ঐচ্ছিক)', hint: 'টাকায়, যেমন ২৫০০', icon: Icons.payments_outlined, keyboardType: TextInputType.number),
      const SizedBox(height: 13),
      _formField(controller: tripNotes, label: 'অতিরিক্ত তথ্য (ঐচ্ছিক)', hint: 'যেমন: লাগেজ নেওয়া যাবে', icon: Icons.notes),
      const SizedBox(height: 13),
      _formField(
        controller: vehicle,
        label: 'গাড়ির নাম ও মডেল',
        hint: 'যেমন: Toyota Hiace 2018',
        icon: Icons.directions_car_outlined,
      ),
      const SizedBox(height: 17),
      const Text('গাড়ির ছবি (ঐচ্ছিক)', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      InkWell(
        onTap: _pickVehicleImage,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 150,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF5ED),
            border: Border.all(color: const Color(0xFFB8D9C2)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: selectedVehicleImage != null
              ? ClipRRect(borderRadius: BorderRadius.circular(13), child: Stack(fit: StackFit.expand, children: [Image.file(selectedVehicleImage!, fit: BoxFit.cover), Positioned(top: 6, right: 6, child: IconButton.filled(onPressed: () => setState(() => selectedVehicleImage = null), icon: const Icon(Icons.close)))]))
              : (editingPhotoUrl != null && editingPhotoUrl!.isNotEmpty)
                  ? ClipRRect(borderRadius: BorderRadius.circular(13), child: Image.network(editingPhotoUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Center(child: Text('আগের ছবিটি লোড হয়নি'))))
                  : const Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_a_photo_outlined, size: 34, color: green),
                    SizedBox(height: 7),
                    Text('গাড়ির ছবি যোগ করুন'),
                    Text('ছবি না দিলেও গাড়ি যোগ করা যাবে', style: TextStyle(fontSize: 11, color: Colors.black54)),
                  ],
                ))
              ,
        ),
      ),
      const SizedBox(height: 22),
      FilledButton.icon(
        onPressed: uploadingTrip ? null : postTrip,
        icon: uploadingTrip
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.publish),
        label: Text(uploadingTrip ? 'সংরক্ষণ হচ্ছে...' : editingTripId == null ? 'গাড়ি যোগ করুন' : 'পরিবর্তন সংরক্ষণ'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
      if (editingTripId != null) TextButton(onPressed: uploadingTrip ? null : _clearTripForm, child: const Text('সম্পাদনা বাতিল করুন')),
      const SizedBox(height: 8),
      const Text('তথ্য প্রকাশের পর অন্য ব্যবহারকারীরা খালি গাড়ির তালিকায় দেখতে পারবেন।', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
    ],
  );

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) => TextField(
    keyboardType: keyboardType,
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: const OutlineInputBorder(),
    ),
  );

  Widget profilePage() => ListView(padding: const EdgeInsets.all(16), children: [
    const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 48)),
    const SizedBox(height: 12), const Center(child: Text('GariGo ব্যবহারকারী', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    const SizedBox(height: 18), TextField(controller: name, decoration: const InputDecoration(labelText: 'আপনার নাম', prefixIcon: Icon(Icons.person), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder())),
    const SizedBox(height: 12), FilledButton(onPressed: () async {
      if (phone.text.trim().isNotEmpty && !_validBangladeshPhone(phone.text)) { message('সঠিক ১১ সংখ্যার বাংলাদেশি মোবাইল নম্বর লিখুন।'); return; }
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('garigo_name', name.text.trim());
        await prefs.setString('garigo_phone', phone.text.trim());
        if (online) await repository.saveProfile(name: name.text);
        if (mounted) message(online ? 'প্রোফাইল অনলাইনে সংরক্ষণ হয়েছে।' : 'নাম এই ফোনে সংরক্ষণ হয়েছে।');
      } catch (e) { if (mounted) message('প্রোফাইল সংরক্ষণ হয়নি: $e'); }
    }, child: const Text('প্রোফাইল সংরক্ষণ')),
    const SizedBox(height: 8), OutlinedButton.icon(onPressed: _submitComplaint, icon: const Icon(Icons.report_gmailerrorred), label: const Text('অভিযোগ / নিরাপত্তা রিপোর্ট পাঠান')),
    const SizedBox(height: 18),
    Card(child: Column(children: [
      ListTile(leading: const Icon(Icons.receipt_long, color: green), title: const Text('আমার বুকিং অনুরোধ')),
      if (!online) const Padding(padding: EdgeInsets.all(12), child: Text('অনলাইন সংযোগ পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করুন।')),
      if (online) StreamBuilder<List<Map<String, dynamic>>>(
        stream: repository.watchMyBookings(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Padding(padding: const EdgeInsets.all(12), child: Text('বুকিং লোড হয়নি: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator());
          final items = snapshot.data ?? [];
          if (items.isEmpty) return const Padding(padding: EdgeInsets.all(12), child: Text('এখনো কোনো বুকিং অনুরোধ নেই।'));
          return Column(children: items.map((b) {
            final status = b['status'] ?? 'pending';
            final label = status == 'pending' ? 'অপেক্ষমাণ' : status == 'accepted' ? 'গৃহীত' : status == 'rejected' ? 'বাতিল' : status == 'completed' ? 'সম্পন্ন' : status == 'cancelled' ? 'আপনি বাতিল করেছেন' : status;
            return ListTile(dense: true, leading: const Icon(Icons.pending_actions), title: Text('${b['from'] ?? ''} → ${b['to'] ?? ''}'), subtitle: Text('${b['vehicleType'] ?? ''} • ${b['date'] ?? ''}\nঅবস্থা: $label'), trailing: status == 'pending' ? TextButton(onPressed: () => _setOnlineBookingStatus(b['id'], 'cancelled'), child: const Text('বাতিল')) : status == 'completed' ? TextButton(onPressed: () => _rateDriver(b), child: const Text('রেটিং')) : null);
          }).toList());
        },
      ),
    ])),
    const SizedBox(height: 18),
    if (online) ListTile(leading: const Icon(Icons.logout), title: const Text('লগআউট'), onTap: () async { await FirebaseAuth.instance.signOut(); }),
    const ListTile(leading: Icon(Icons.info_outline), title: Text('অ্যাপ সংস্করণ'), subtitle: Text('GariGo • পরীক্ষামূলক সংস্করণ')),
    const Text('GariGo • গাড়ি খুঁজুন, যাত্রা সহজ করুন।', style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]);
}
