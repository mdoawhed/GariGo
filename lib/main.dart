import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  final String from, to, date, vehicle, phone, driver;
  Trip({required this.from, required this.to, required this.date, required this.vehicle, required this.phone, required this.driver});
  Map<String, dynamic> toJson() => {'from': from, 'to': to, 'date': date, 'vehicle': vehicle, 'phone': phone, 'driver': driver};
  factory Trip.fromJson(Map<String, dynamic> json) => Trip(from: json['from'] ?? '', to: json['to'] ?? '', date: json['date'] ?? '', vehicle: json['vehicle'] ?? '', phone: json['phone'] ?? '', driver: json['driver'] ?? '');
}

class GariGoHome extends StatefulWidget {
  const GariGoHome({super.key});
  @override
  State<GariGoHome> createState() => _GariGoHomeState();
}

class _GariGoHomeState extends State<GariGoHome> {
  int tab = 0;
  final from = TextEditingController(text: 'ময়মনসিংহ');
  final to = TextEditingController(text: 'ঢাকা');
  final date = TextEditingController();
  final name = TextEditingController();
  final phone = TextEditingController();
  final vehicle = TextEditingController();
  final tripFrom = TextEditingController();
  final tripTo = TextEditingController();
  final tripDate = TextEditingController();
  final tripPhone = TextEditingController();
  String vehicleType = 'সব গাড়ি';
  bool searchApplied = false;
  bool driverMode = false;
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
      driverMode = prefs.getBool('garigo_driver_mode') ?? false;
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

  bool _validBangladeshPhone(String value) =>
      RegExp(r'^01[3-9]\\d{8}
  Future<void> _saveTrips() async {
    final prefs = await SharedPreferences.getInstance();
    final ownTrips = trips.where((t) => t.driver == 'আপনার পোস্ট').map((t) => t.toJson()).toList();
    await prefs.setString('garigo_trips', jsonEncode(ownTrips));
  }

  @override
  void dispose() {
    from.dispose(); to.dispose(); date.dispose(); name.dispose(); phone.dispose(); vehicle.dispose();
    tripFrom.dispose(); tripTo.dispose(); tripDate.dispose(); tripPhone.dispose(); super.dispose();
  }

  void message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  Future<void> pickDate(TextEditingController controller) async {
    final now = DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: now, firstDate: now, lastDate: now.add(const Duration(days: 365)), helpText: 'যাত্রার তারিখ নির্বাচন করুন');
    if (picked != null) controller.text = '${picked.day}/${picked.month}/${picked.year}';
  }

  Future<void> requestBooking(Trip trip) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('বুকিংয়ের অনুরোধ'),
      content: Text('রুট: ${trip.from} → ${trip.to}\\nগাড়ি: ${trip.vehicle}\\n\\nএটি ডেমো অনুরোধ। বাস্তব বুকিং এখনো চালু হয়নি।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ফিরে যান')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('অনুরোধ দিন')),
      ],
    ));
    if (ok == true && mounted) {
      setState(() {
        bookingRequests.insert(0, {
          'from': trip.from, 'to': trip.to, 'date': trip.date,
          'vehicle': trip.vehicle, 'driver': trip.driver,
          'phone': trip.phone, 'status': 'অপেক্ষমাণ (এই ফোনে সংরক্ষিত)',
        });
      });
      await _saveBookings();
      message('বুকিং অনুরোধ এই ফোনে সংরক্ষণ হয়েছে; চালকের কাছে অনলাইনে যায়নি।');
    }
  }

  void postTrip() {
    if (tripFrom.text.trim().isEmpty || tripTo.text.trim().isEmpty || tripPhone.text.trim().isEmpty) {
      message('কোথা থেকে, কোথায় এবং মোবাইল নম্বর লিখুন।'); return;
    }
    if (!_validBangladeshPhone(tripPhone.text)) {
      message('সঠিক ১১ সংখ্যার বাংলাদেশি মোবাইল নম্বর লিখুন।'); return;
    }
    setState(() {
      trips.insert(0, Trip(from: tripFrom.text.trim(), to: tripTo.text.trim(), date: tripDate.text.isEmpty ? 'তারিখ দেওয়া হয়নি' : tripDate.text, vehicle: vehicle.text.isEmpty ? 'গাড়ি উল্লেখ নেই' : vehicle.text, phone: tripPhone.text.trim(), driver: 'আপনার পোস্ট'));
      tab = 1;
      tripFrom.clear(); tripTo.clear(); tripDate.clear(); tripPhone.clear(); vehicle.clear();
    });
    _saveTrips();
    message('আপনার ট্রিপটি এই ফোনে সংরক্ষণ হয়েছে। অনলাইনে প্রকাশ এখনো চালু হয়নি।');
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['গাড়ি খুঁজুন', 'ফেরত গাড়ি', 'ড্রাইভার', 'পোস্ট', 'প্রোফাইল'];
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('GariGo • ${titles[tab]}', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(driverMode ? 'চালক মোড' : 'যাত্রী মোড', style: const TextStyle(fontSize: 11)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () async { setState(() { driverMode = !driverMode; tab = driverMode ? 3 : 0; }); final prefs = await SharedPreferences.getInstance(); await prefs.setBool('garigo_driver_mode', driverMode); },
              icon: Icon(driverMode ? Icons.person_search : Icons.drive_eta, size: 18),
              label: Text(driverMode ? 'যাত্রী' : 'চালক'),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: tab, children: [searchPage(), returnPage(), driverPage(), postPage(), profilePage()]),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.search), label: 'খুঁজুন'),
        NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'ফেরত গাড়ি'),
        NavigationDestination(icon: Icon(Icons.badge_outlined), label: 'ড্রাইভার'),
        NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'পোস্ট'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'প্রোফাইল'),
      ]),
    );
  }

  Widget searchPage() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(20)), child: const Text('আপনার যাত্রা শুরু হোক সহজে\nবিশ্বস্ত গাড়ি ও ড্রাইভার খুঁজুন এক জায়গায়।', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
    if (driverMode) Card(color: Colors.white, child: ListTile(leading: const Icon(Icons.drive_eta, color: green), title: const Text('চালক মোড চালু আছে'), subtitle: const Text('নিজের গাড়ির ট্রিপ পোস্ট করুন অথবা ড্রাইভার প্রোফাইল দেখুন।'), trailing: TextButton(onPressed: () => setState(() => tab = 3), child: const Text('পোস্ট করুন')))),
    const SizedBox(height: 18), const Text('কোথায় যেতে চান?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10), TextField(controller: from, decoration: const InputDecoration(labelText: 'কোথা থেকে', prefixIcon: Icon(Icons.my_location), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: to, decoration: const InputDecoration(labelText: 'কোথায় যাবেন', prefixIcon: Icon(Icons.location_on_outlined), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: date, readOnly: true, onTap: () => pickDate(date), decoration: const InputDecoration(labelText: 'যাত্রার তারিখ', prefixIcon: Icon(Icons.calendar_month), border: OutlineInputBorder())),
    const SizedBox(height: 10), DropdownButtonFormField<String>(value: vehicleType, decoration: const InputDecoration(labelText: 'গাড়ির ধরন', border: OutlineInputBorder()), items: ['সব গাড়ি', 'প্রাইভেট কার', 'মাইক্রোবাস', 'হাইএস', 'পিকআপ', 'ট্রাক'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => vehicleType = v ?? 'সব গাড়ি')),
    const SizedBox(height: 12), FilledButton.icon(onPressed: () => setState(() { searchApplied = true; tab = 1; }), icon: const Icon(Icons.search), label: const Text('গাড়ি খুঁজুন')),
    const SizedBox(height: 8), const Text('নিচের তালিকাটি নমুনা তথ্য; এখনো বাস্তব বুকিং বা অনলাইন গাড়ির ডেটা যুক্ত হয়নি।', style: TextStyle(color: Colors.black54, fontSize: 12)),
  ]);

  Widget returnPage() {
    final qFrom = from.text.trim().toLowerCase();
    final qTo = to.text.trim().toLowerCase();
    final qDate = date.text.trim();
    final matches = trips.where((t) {
      final routeOk = !searchApplied || ((qFrom.isEmpty || t.from.toLowerCase().contains(qFrom)) && (qTo.isEmpty || t.to.toLowerCase().contains(qTo)));
      final dateOk = !searchApplied || qDate.isEmpty || t.date == qDate;
      final typeOk = vehicleType == 'সব গাড়ি' || t.vehicle == vehicleType;
      return routeOk && dateOk && typeOk;
    }).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('খালি ফেরত আসা গাড়ি', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const Text('ফেরার পথে থাকা গাড়ির পোস্ট দেখুন।'),
      const SizedBox(height: 12),
      if (matches.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('এই অনুসন্ধানে কোনো নমুনা পোস্ট নেই।')),
      ...matches.map((t) => Card(child: ListTile(leading: const CircleAvatar(backgroundColor: green, child: Icon(Icons.local_taxi, color: Colors.white)), title: Text('${t.from} → ${t.to}', style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${t.vehicle} • ${t.date}\nচালক: ${t.driver}\nযোগাযোগ: ${t.phone}'), isThreeLine: true, trailing: IconButton(icon: const Icon(Icons.bookmark_add_outlined, color: green), onPressed: () => requestBooking(t))))),
      const SizedBox(height: 8), OutlinedButton.icon(onPressed: () => setState(() => tab = 3), icon: const Icon(Icons.add), label: const Text('নিজের গাড়ির পোস্ট দিন')),
      const Text('দ্রষ্টব্য: এগুলো পরীক্ষার জন্য নমুনা/এই ডিভাইসে যোগ করা পোস্ট; অন্য ব্যবহারকারীর সঙ্গে এখনো শেয়ার হয় না।', style: TextStyle(fontSize: 12, color: Colors.black54)),
    ]);
  }

  Widget driverPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('ড্রাইভার খুঁজুন', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const Text('ডেমো ড্রাইভার তালিকা ও নমুনা রেটিং'),
    const SizedBox(height: 12),
    ...List.generate(drivers.length, (i) => Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(drivers[i]), subtitle: Text('পেশাদার চালক • ★ ${i == 0 ? '4.8' : i == 1 ? '4.6' : '4.5'} • নমুনা প্রোফাইল'), trailing: IconButton(icon: const Icon(Icons.call, color: green), onPressed: () => message('ডেমো অ্যাপে বাস্তব ফোন নম্বর যুক্ত নেই।'))))),
    const Text('বাস্তব যাচাইকৃত ড্রাইভার ও যোগাযোগের তথ্য যুক্ত করার কাজ বাকি।', style: TextStyle(color: Colors.black54, fontSize: 12)),
  ]);

  Widget postPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('গাড়ির ট্রিপ পোস্ট করুন', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const Text('ফেরার পথে গাড়ি খালি থাকলে যাত্রার তথ্য দিন।'),
    const SizedBox(height: 14),
    TextField(controller: name, decoration: const InputDecoration(labelText: 'আপনার নাম (ঐচ্ছিক)', border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: tripFrom, decoration: const InputDecoration(labelText: 'কোথা থেকে', border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: tripTo, decoration: const InputDecoration(labelText: 'কোথায় যাবেন', border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: tripDate, readOnly: true, onTap: () => pickDate(tripDate), decoration: const InputDecoration(labelText: 'যাত্রার তারিখ', prefixIcon: Icon(Icons.calendar_month), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: vehicle, decoration: const InputDecoration(labelText: 'গাড়ির ধরন (যেমন: হাইএস)', border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: tripPhone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', border: OutlineInputBorder())),
    const SizedBox(height: 14), FilledButton.icon(onPressed: postTrip, icon: const Icon(Icons.publish), label: const Text('পোস্ট প্রকাশ করুন')),
    const SizedBox(height: 8), const Text('এখন পোস্টটি শুধু এই অ্যাপের চলতি সেশনে দেখা যাবে; অনলাইনে প্রকাশের জন্য সার্ভার সংযোগ প্রয়োজন।', style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]);

  Widget profilePage() => ListView(padding: const EdgeInsets.all(16), children: [
    const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 48)),
    const SizedBox(height: 12), const Center(child: Text('GariGo ব্যবহারকারী', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    const SizedBox(height: 18), TextField(controller: name, decoration: const InputDecoration(labelText: 'আপনার নাম', prefixIcon: Icon(Icons.person), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder())),
    const SizedBox(height: 12), FilledButton(onPressed: () async { final prefs = await SharedPreferences.getInstance(); await prefs.setString('garigo_name', name.text.trim()); await prefs.setString('garigo_phone', phone.text.trim()); if (mounted) message('প্রোফাইলের তথ্য এই ফোনে সংরক্ষণ হয়েছে।'); }, child: const Text('প্রোফাইল সংরক্ষণ')),
    const SizedBox(height: 18),
    Card(child: Column(children: [
      ListTile(leading: const Icon(Icons.receipt_long, color: green), title: const Text('আমার বুকিং অনুরোধ'), trailing: CircleAvatar(radius: 14, child: Text('${bookingRequests.length}'))),
      if (bookingRequests.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('এখনো কোনো বুকিং অনুরোধ নেই।')),
      ...bookingRequests.take(10).toList().asMap().entries.map((entry) { final b = entry.value; final i = entry.key; return ListTile(dense: true, leading: const Icon(Icons.pending_actions), title: Text('${b['from']} → ${b['to']}'), subtitle: Text('${b['vehicle']} • ${b['date']}\\n${b['status']}'), trailing: (b['status'] ?? '').contains('অপেক্ষমাণ') ? TextButton(onPressed: () => _changeBookingStatus(i, 'বাতিল (এই ফোনে সংরক্ষিত)'), child: const Text('বাতিল')) : null); }),
    ])),
    const SizedBox(height: 18), const ListTile(leading: Icon(Icons.info_outline), title: Text('অ্যাপ সংস্করণ'), subtitle: Text('GariGo demo 1.5')),
    const Text('OTP লগইন, স্থায়ী প্রোফাইল, অনলাইন বুকিং, লাইভ লোকেশন ও অ্যাডমিন প্যানেল পরবর্তী ধাপে যুক্ত হবে।', style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]);
}
).hasMatch(value.trim());

  Future<void> _saveTrips() async {
    final prefs = await SharedPreferences.getInstance();
    final ownTrips = trips.where((t) => t.driver == 'আপনার পোস্ট').map((t) => t.toJson()).toList();
    await prefs.setString('garigo_trips', jsonEncode(ownTrips));
  }

  @override
  void dispose() {
    from.dispose(); to.dispose(); date.dispose(); name.dispose(); phone.dispose(); vehicle.dispose();
    tripFrom.dispose(); tripTo.dispose(); tripDate.dispose(); tripPhone.dispose(); super.dispose();
  }

  void message(String value) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  Future<void> pickDate(TextEditingController controller) async {
    final now = DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: now, firstDate: now, lastDate: now.add(const Duration(days: 365)), helpText: 'যাত্রার তারিখ নির্বাচন করুন');
    if (picked != null) controller.text = '${picked.day}/${picked.month}/${picked.year}';
  }

  Future<void> requestBooking(Trip trip) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('বুকিংয়ের অনুরোধ'),
      content: Text('রুট: ${trip.from} → ${trip.to}\\nগাড়ি: ${trip.vehicle}\\n\\nএটি ডেমো অনুরোধ। বাস্তব বুকিং এখনো চালু হয়নি।'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ফিরে যান')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('অনুরোধ দিন')),
      ],
    ));
    if (ok == true && mounted) {
      setState(() {
        bookingRequests.insert(0, {
          'from': trip.from, 'to': trip.to, 'date': trip.date,
          'vehicle': trip.vehicle, 'driver': trip.driver,
          'phone': trip.phone, 'status': 'অপেক্ষমাণ (এই ফোনে সংরক্ষিত)',
        });
      });
      await _saveBookings();
      message('বুকিং অনুরোধ এই ফোনে সংরক্ষণ হয়েছে; চালকের কাছে অনলাইনে যায়নি।');
    }
  }

  void postTrip() {
    if (tripFrom.text.trim().isEmpty || tripTo.text.trim().isEmpty || tripPhone.text.trim().isEmpty) {
      message('কোথা থেকে, কোথায় এবং মোবাইল নম্বর লিখুন।'); return;
    }
    setState(() {
      trips.insert(0, Trip(from: tripFrom.text.trim(), to: tripTo.text.trim(), date: tripDate.text.isEmpty ? 'তারিখ দেওয়া হয়নি' : tripDate.text, vehicle: vehicle.text.isEmpty ? 'গাড়ি উল্লেখ নেই' : vehicle.text, phone: tripPhone.text.trim(), driver: 'আপনার পোস্ট'));
      tab = 1;
      tripFrom.clear(); tripTo.clear(); tripDate.clear(); tripPhone.clear(); vehicle.clear();
    });
    _saveTrips();
    message('আপনার ট্রিপটি এই ফোনে সংরক্ষণ হয়েছে। অনলাইনে প্রকাশ এখনো চালু হয়নি।');
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['গাড়ি খুঁজুন', 'ফেরত গাড়ি', 'ড্রাইভার', 'পোস্ট', 'প্রোফাইল'];
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('GariGo • ${titles[tab]}', style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(driverMode ? 'চালক মোড' : 'যাত্রী মোড', style: const TextStyle(fontSize: 11)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () async { setState(() { driverMode = !driverMode; tab = driverMode ? 3 : 0; }); final prefs = await SharedPreferences.getInstance(); await prefs.setBool('garigo_driver_mode', driverMode); },
              icon: Icon(driverMode ? Icons.person_search : Icons.drive_eta, size: 18),
              label: Text(driverMode ? 'যাত্রী' : 'চালক'),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: tab, children: [searchPage(), returnPage(), driverPage(), postPage(), profilePage()]),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.search), label: 'খুঁজুন'),
        NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'ফেরত গাড়ি'),
        NavigationDestination(icon: Icon(Icons.badge_outlined), label: 'ড্রাইভার'),
        NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'পোস্ট'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'প্রোফাইল'),
      ]),
    );
  }

  Widget searchPage() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(20)), child: const Text('আপনার যাত্রা শুরু হোক সহজে\nবিশ্বস্ত গাড়ি ও ড্রাইভার খুঁজুন এক জায়গায়।', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
    if (driverMode) Card(color: Colors.white, child: ListTile(leading: const Icon(Icons.drive_eta, color: green), title: const Text('চালক মোড চালু আছে'), subtitle: const Text('নিজের গাড়ির ট্রিপ পোস্ট করুন অথবা ড্রাইভার প্রোফাইল দেখুন।'), trailing: TextButton(onPressed: () => setState(() => tab = 3), child: const Text('পোস্ট করুন')))),
    const SizedBox(height: 18), const Text('কোথায় যেতে চান?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10), TextField(controller: from, decoration: const InputDecoration(labelText: 'কোথা থেকে', prefixIcon: Icon(Icons.my_location), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: to, decoration: const InputDecoration(labelText: 'কোথায় যাবেন', prefixIcon: Icon(Icons.location_on_outlined), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: date, readOnly: true, onTap: () => pickDate(date), decoration: const InputDecoration(labelText: 'যাত্রার তারিখ', prefixIcon: Icon(Icons.calendar_month), border: OutlineInputBorder())),
    const SizedBox(height: 10), DropdownButtonFormField<String>(value: vehicleType, decoration: const InputDecoration(labelText: 'গাড়ির ধরন', border: OutlineInputBorder()), items: ['সব গাড়ি', 'প্রাইভেট কার', 'মাইক্রোবাস', 'হাইএস', 'পিকআপ', 'ট্রাক'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => vehicleType = v ?? 'সব গাড়ি')),
    const SizedBox(height: 12), FilledButton.icon(onPressed: () => setState(() { searchApplied = true; tab = 1; }), icon: const Icon(Icons.search), label: const Text('গাড়ি খুঁজুন')),
    const SizedBox(height: 8), const Text('নিচের তালিকাটি নমুনা তথ্য; এখনো বাস্তব বুকিং বা অনলাইন গাড়ির ডেটা যুক্ত হয়নি।', style: TextStyle(color: Colors.black54, fontSize: 12)),
  ]);

  Widget returnPage() {
    final qFrom = from.text.trim().toLowerCase();
    final qTo = to.text.trim().toLowerCase();
    final qDate = date.text.trim();
    final matches = trips.where((t) {
      final routeOk = !searchApplied || ((qFrom.isEmpty || t.from.toLowerCase().contains(qFrom)) && (qTo.isEmpty || t.to.toLowerCase().contains(qTo)));
      final dateOk = !searchApplied || qDate.isEmpty || t.date == qDate;
      final typeOk = vehicleType == 'সব গাড়ি' || t.vehicle == vehicleType;
      return routeOk && dateOk && typeOk;
    }).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('খালি ফেরত আসা গাড়ি', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const Text('ফেরার পথে থাকা গাড়ির পোস্ট দেখুন।'),
      const SizedBox(height: 12),
      if (matches.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('এই অনুসন্ধানে কোনো নমুনা পোস্ট নেই।')),
      ...matches.map((t) => Card(child: ListTile(leading: const CircleAvatar(backgroundColor: green, child: Icon(Icons.local_taxi, color: Colors.white)), title: Text('${t.from} → ${t.to}', style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('${t.vehicle} • ${t.date}\nচালক: ${t.driver}\nযোগাযোগ: ${t.phone}'), isThreeLine: true, trailing: IconButton(icon: const Icon(Icons.bookmark_add_outlined, color: green), onPressed: () => requestBooking(t))))),
      const SizedBox(height: 8), OutlinedButton.icon(onPressed: () => setState(() => tab = 3), icon: const Icon(Icons.add), label: const Text('নিজের গাড়ির পোস্ট দিন')),
      const Text('দ্রষ্টব্য: এগুলো পরীক্ষার জন্য নমুনা/এই ডিভাইসে যোগ করা পোস্ট; অন্য ব্যবহারকারীর সঙ্গে এখনো শেয়ার হয় না।', style: TextStyle(fontSize: 12, color: Colors.black54)),
    ]);
  }

  Widget driverPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('ড্রাইভার খুঁজুন', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const Text('ডেমো ড্রাইভার তালিকা ও নমুনা রেটিং'),
    const SizedBox(height: 12),
    ...List.generate(drivers.length, (i) => Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(drivers[i]), subtitle: Text('পেশাদার চালক • ★ ${i == 0 ? '4.8' : i == 1 ? '4.6' : '4.5'} • নমুনা প্রোফাইল'), trailing: IconButton(icon: const Icon(Icons.call, color: green), onPressed: () => message('ডেমো অ্যাপে বাস্তব ফোন নম্বর যুক্ত নেই।'))))),
    const Text('বাস্তব যাচাইকৃত ড্রাইভার ও যোগাযোগের তথ্য যুক্ত করার কাজ বাকি।', style: TextStyle(color: Colors.black54, fontSize: 12)),
  ]);

  Widget postPage() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('গাড়ির ট্রিপ পোস্ট করুন', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const Text('ফেরার পথে গাড়ি খালি থাকলে যাত্রার তথ্য দিন।'),
    const SizedBox(height: 14),
    TextField(controller: name, decoration: const InputDecoration(labelText: 'আপনার নাম (ঐচ্ছিক)', border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: tripFrom, decoration: const InputDecoration(labelText: 'কোথা থেকে', border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: tripTo, decoration: const InputDecoration(labelText: 'কোথায় যাবেন', border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: tripDate, readOnly: true, onTap: () => pickDate(tripDate), decoration: const InputDecoration(labelText: 'যাত্রার তারিখ', prefixIcon: Icon(Icons.calendar_month), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: vehicle, decoration: const InputDecoration(labelText: 'গাড়ির ধরন (যেমন: হাইএস)', border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: tripPhone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', border: OutlineInputBorder())),
    const SizedBox(height: 14), FilledButton.icon(onPressed: postTrip, icon: const Icon(Icons.publish), label: const Text('পোস্ট প্রকাশ করুন')),
    const SizedBox(height: 8), const Text('এখন পোস্টটি শুধু এই অ্যাপের চলতি সেশনে দেখা যাবে; অনলাইনে প্রকাশের জন্য সার্ভার সংযোগ প্রয়োজন।', style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]);

  Widget profilePage() => ListView(padding: const EdgeInsets.all(16), children: [
    const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 48)),
    const SizedBox(height: 12), const Center(child: Text('GariGo ব্যবহারকারী', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
    const SizedBox(height: 18), TextField(controller: name, decoration: const InputDecoration(labelText: 'আপনার নাম', prefixIcon: Icon(Icons.person), border: OutlineInputBorder())),
    const SizedBox(height: 10), TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', prefixIcon: Icon(Icons.phone), border: OutlineInputBorder())),
    const SizedBox(height: 12), FilledButton(onPressed: () async { final prefs = await SharedPreferences.getInstance(); await prefs.setString('garigo_name', name.text.trim()); await prefs.setString('garigo_phone', phone.text.trim()); if (mounted) message('প্রোফাইলের তথ্য এই ফোনে সংরক্ষণ হয়েছে।'); }, child: const Text('প্রোফাইল সংরক্ষণ')),
    const SizedBox(height: 18),
    Card(child: Column(children: [
      ListTile(leading: const Icon(Icons.receipt_long, color: green), title: const Text('আমার বুকিং অনুরোধ'), trailing: CircleAvatar(radius: 14, child: Text('${bookingRequests.length}'))),
      if (bookingRequests.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('এখনো কোনো বুকিং অনুরোধ নেই।')),
      ...bookingRequests.take(10).map((b) => ListTile(dense: true, leading: const Icon(Icons.pending_actions), title: Text('${b['from']} → ${b['to']}'), subtitle: Text('${b['vehicle']} • ${b['date']}\\n${b['status']}'))),
    ])),
    const SizedBox(height: 18), const ListTile(leading: Icon(Icons.info_outline), title: Text('অ্যাপ সংস্করণ'), subtitle: Text('GariGo demo 1.4')),
    const Text('OTP লগইন, স্থায়ী প্রোফাইল, অনলাইন বুকিং, লাইভ লোকেশন ও অ্যাডমিন প্যানেল পরবর্তী ধাপে যুক্ত হবে।', style: TextStyle(fontSize: 12, color: Colors.black54)),
  ]);
}
