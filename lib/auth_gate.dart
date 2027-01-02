import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const _green = Color(0xFF16834A);

class AuthGate extends StatelessWidget {
  final bool firebaseReady;
  final Widget child;
  const AuthGate({super.key, required this.firebaseReady, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!firebaseReady) return const FirebaseSetupScreen();
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.data == null) return const PhoneOtpScreen();
        return child;
      },
    );
  }
}

class FirebaseSetupScreen extends StatelessWidget {
  const FirebaseSetupScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F8F3),
    body: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: const [
        Icon(Icons.verified_user_outlined, size: 64, color: _green),
        SizedBox(height: 16),
        Text('GariGo OTP লগইন', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        SizedBox(height: 12),
        Text('SMS OTP চালু করতে GariGo-এর মালিকের Firebase প্রকল্পের Android কনফিগারেশন যুক্ত করতে হবে। নিরাপত্তার জন্য এখন ডেমো লগইন দিয়ে প্রবেশ করানো হচ্ছে না।', textAlign: TextAlign.center),
      ]),
    )),
  );
}

class PhoneOtpScreen extends StatefulWidget {
  const PhoneOtpScreen({super.key});
  @override
  State<PhoneOtpScreen> createState() => _PhoneOtpScreenState();
}

class _PhoneOtpScreenState extends State<PhoneOtpScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _verificationId;
  int? _resendToken;
  bool _sending = false;
  bool _verifying = false;
  String _message = 'বাংলাদেশি মোবাইল নম্বর দিয়ে শুরু করুন।';

  String? _normalizedPhone(String input) {
    var value = input.replaceAll(RegExp(r'[\\s-]'), '');
    if (value.startsWith('+880')) value = '0${value.substring(4)}';
    if (value.startsWith('880')) value = '0${value.substring(3)}';
    if (!RegExp(r'^01[3-9][0-9]{8}$').hasMatch(value)) return null;
    return '+88$value';
  }

  Future<void> _sendCode() async {
    final number = _normalizedPhone(_phone.text);
    if (number == null) {
      setState(() => _message = 'সঠিক ১১ সংখ্যার বাংলাদেশি মোবাইল নম্বর লিখুন।');
      return;
    }
    setState(() { _sending = true; _message = 'OTP পাঠানো হচ্ছে...'; });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: number,
        forceResendingToken: _resendToken,
        verificationCompleted: (credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
        },
        verificationFailed: (error) {
          if (mounted) setState(() { _sending = false; _message = 'OTP পাঠানো যায়নি: ${error.message ?? error.code}'; });
        },
        codeSent: (verificationId, resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _sending = false;
            _message = 'SMS-এ পাঠানো ৬ সংখ্যার OTP লিখুন।';
          });
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (error) {
      if (mounted) setState(() { _sending = false; _message = 'সমস্যা হয়েছে: $error'; });
    }
  }

  Future<void> _verifyCode() async {
    if (_verificationId == null || !RegExp(r'^[0-9]{6}$').hasMatch(_code.text.trim())) {
      setState(() => _message = 'সঠিক ৬ সংখ্যার OTP লিখুন।');
      return;
    }
    setState(() { _verifying = true; _message = 'যাচাই করা হচ্ছে...'; });
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!, smsCode: _code.text.trim(),
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      setState(() => _message = 'OTP যাচাই হয়নি: ${error.message ?? error.code}');
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3F8F3),
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.directions_car_filled, color: _green, size: 64),
        const SizedBox(height: 12),
        const Text('GariGo', textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: _green)),
        const Text('গাড়ি খুঁজুন, যাত্রা সহজ করুন।', textAlign: TextAlign.center),
        const SizedBox(height: 32),
        const Text('মোবাইল নম্বর দিয়ে লগইন', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(prefixIcon: Icon(Icons.phone_android), labelText: 'মোবাইল নম্বর', hintText: '01XXXXXXXXX', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        FilledButton(onPressed: _sending ? null : _sendCode, child: Text(_sending ? 'অপেক্ষা করুন...' : _verificationId == null ? 'OTP পাঠান' : 'আবার OTP পাঠান')),
        if (_verificationId != null) ...[
          const SizedBox(height: 12),
          TextField(controller: _code, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(prefixIcon: Icon(Icons.password), labelText: '৬ সংখ্যার OTP', border: OutlineInputBorder())),
          FilledButton(onPressed: _verifying ? null : _verifyCode, child: Text(_verifying ? 'যাচাই হচ্ছে...' : 'OTP যাচাই করে প্রবেশ করুন')),
        ],
        const SizedBox(height: 12),
        Text(_message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black87)),
        const SizedBox(height: 20),
        const Text('আপনার নম্বরটি OTP দিয়ে যাচাই না হওয়া পর্যন্ত অ্যাকাউন্টে প্রবেশ করা যাবে না।', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
    ))),
  );
}
