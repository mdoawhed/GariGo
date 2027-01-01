import 'package:flutter/material.dart';

void main() => runApp(const GariGoApp());

const green = Color(0xFF16834A);

class GariGoApp extends StatelessWidget {
  const GariGoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'GariGo',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: green), useMaterial3: true),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selected = 0;
  final pages = const [SearchTab(), InfoTab(title: 'ফেরত যাত্রার গাড়ি', icon: Icons.swap_horiz, description: 'খালি ফেরত আসা গাড়ির পোস্ট এখানে দেখা যাবে।'), InfoTab(title: 'ড্রাইভার কর্নার', icon: Icons.badge_outlined, description: 'ড্রাইভারদের তালিকা এখানে দেখা যাবে।'), TripTab(), InfoTab(title: 'আমার প্রোফাইল', icon: Icons.person_outline, description: 'প্রোফাইল ও অ্যাকাউন্ট সুবিধা শিগগিরই আসছে।')];
  final labels = ['GariGo', 'ফেরত গাড়ি', 'ড্রাইভার', 'পোস্ট', 'প্রোফাইল'];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(labels[selected], style: const TextStyle(fontWeight: FontWeight.bold)), const Text('গাড়ি খুঁজুন, যাত্রা সহজ করুন।', style: TextStyle(fontSize: 11))])),
    body: pages[selected],
    bottomNavigationBar: NavigationBar(selectedIndex: selected, onDestinationSelected: (i) => setState(() => selected = i), destinations: const [
      NavigationDestination(icon: Icon(Icons.search), label: 'খুঁজুন'),
      NavigationDestination(icon: Icon(Icons.swap_horiz), label: 'ফেরত গাড়ি'),
      NavigationDestination(icon: Icon(Icons.badge_outlined), label: 'ড্রাইভার'),
      NavigationDestination(icon: Icon(Icons.add_circle_outline), label: 'পোস্ট'),
      NavigationDestination(icon: Icon(Icons.person_outline), label: 'প্রোফাইল'),
    ]),
  );
}

class SearchTab extends StatelessWidget {
  const SearchTab({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(20)), child: const Text('আপনার যাত্রা শুরু হোক সহজে\nবিশ্বস্ত গাড়ি ও ড্রাইভার খুঁজুন এক জায়গায়।', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
    const SizedBox(height: 20),
    const Text('কোথায় যেতে চান?', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
    const SizedBox(height: 10),
    const TextField(decoration: InputDecoration(labelText: 'কোথা থেকে', prefixIcon: Icon(Icons.my_location), border: OutlineInputBorder())),
    const SizedBox(height: 10),
    const TextField(decoration: InputDecoration(labelText: 'কোথায় যাবেন', prefixIcon: Icon(Icons.location_on_outlined), border: OutlineInputBorder())),
    const SizedBox(height: 10),
    const TextField(decoration: InputDecoration(labelText: 'যাত্রার তারিখ', prefixIcon: Icon(Icons.calendar_month), border: OutlineInputBorder())),
    const SizedBox(height: 14),
    FilledButton.icon(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('অনলাইন গাড়ি খোঁজার সেবা এখনো চালু হয়নি।'))), icon: const Icon(Icons.search), label: const Text('গাড়ি খুঁজুন')),
  ]);
}

class InfoTab extends StatelessWidget {
  final String title, description;
  final IconData icon;
  const InfoTab({super.key, required this.title, required this.description, required this.icon});
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 64, color: green), const SizedBox(height: 14), Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text(description, textAlign: TextAlign.center)])));
}

class TripTab extends StatefulWidget {
  const TripTab({super.key});
  @override
  State<TripTab> createState() => _TripTabState();
}
class _TripTabState extends State<TripTab> {
  final from = TextEditingController(), to = TextEditingController(), phone = TextEditingController();
  @override
  void dispose() { from.dispose(); to.dispose(); phone.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('যাত্রার তথ্য দিন', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    TextField(controller: from, decoration: const InputDecoration(labelText: 'কোথা থেকে', border: OutlineInputBorder())),
    const SizedBox(height: 10),
    TextField(controller: to, decoration: const InputDecoration(labelText: 'কোথায় যাবেন', border: OutlineInputBorder())),
    const SizedBox(height: 10),
    TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', border: OutlineInputBorder())),
    const SizedBox(height: 14),
    FilledButton(onPressed: () { final msg = from.text.isEmpty || to.text.isEmpty || phone.text.isEmpty ? 'সব তথ্য পূরণ করুন।' : 'ডেমো ফর্ম: অনলাইন পোস্টিং এখনো চালু হয়নি।'; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg))); }, child: const Text('তথ্য জমা দিন')),
  ]);
}
