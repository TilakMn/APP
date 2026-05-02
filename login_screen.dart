import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../utils/theme.dart';
import 'home_screen.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _loading = false;
  bool _isSignUp = false;
  String _countryCode = '+91';

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  Future<void> _sendOTP() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty || phone.length < 10) {
      _showError('Enter a valid phone number');
      return;
    }
    setState(() => _loading = true);
    final auth = context.read<AuthService>();
    await auth.sendOTP(
      phoneNumber: '$_countryCode$phone',
      onCodeSent: (vid) {
        setState(() => _loading = false);
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => OtpScreen(phone: '$_countryCode$phone')));
      },
      onError: (err) {
        setState(() => _loading = false);
        _showError(err);
      },
    );
  }

  Future<void> _emailAuth() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      _showError('Fill in all fields');
      return;
    }
    setState(() => _loading = true);
    final auth = context.read<AuthService>();
    String? err;
    if (_isSignUp) {
      final name = _nameCtrl.text.trim();
      if (name.isEmpty) { _showError('Enter a username'); setState(() => _loading = false); return; }
      err = await auth.signUpWithEmail(email, pass, name);
    } else {
      err = await auth.signInWithEmail(email, pass);
    }
    setState(() => _loading = false);
    if (err != null) {
      _showError(err);
    } else {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          TabBar(
            controller: _tab,
            labelColor: AppTheme.primary,
            indicatorColor: AppTheme.primary,
            tabs: const [Tab(text: 'Phone'), Tab(text: 'Email')],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [_buildPhoneTab(), _buildEmailTab()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppTheme.primary,
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
      child: const Column(
        children: [
          Icon(Icons.lock_rounded, size: 64, color: Colors.white),
          SizedBox(height: 12),
          Text('CodeChat',
              style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
          Text('Private groups, your way',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildPhoneTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const Text('Phone number', style: TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Row(children: [
            DropdownButton<String>(
              value: _countryCode,
              underline: const SizedBox(),
              items: ['+91', '+1', '+44', '+971', '+61'].map((c) =>
                DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setState(() => _countryCode = v!),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: '98765 43210'),
              ),
            ),
          ]),
          const SizedBox(height: 24),
          _loading
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  onPressed: _sendOTP,
                  child: const Text('Get OTP'),
                ),
        ],
      ),
    );
  }

  Widget _buildEmailTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton(
              onPressed: () => setState(() => _isSignUp = false),
              child: Text('Log in',
                  style: TextStyle(
                      color: !_isSignUp ? AppTheme.primary : Colors.grey,
                      fontWeight: !_isSignUp ? FontWeight.bold : FontWeight.normal)),
            ),
            const Text('|'),
            TextButton(
              onPressed: () => setState(() => _isSignUp = true),
              child: Text('Sign up',
                  style: TextStyle(
                      color: _isSignUp ? AppTheme.primary : Colors.grey,
                      fontWeight: _isSignUp ? FontWeight.bold : FontWeight.normal)),
            ),
          ]),
          if (_isSignUp) ...[
            const Text('Username'),
            const SizedBox(height: 6),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(hintText: 'Your display name')),
            const SizedBox(height: 14),
          ],
          const Text('Email'),
          const SizedBox(height: 6),
          TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'you@email.com')),
          const SizedBox(height: 14),
          const Text('Password'),
          const SizedBox(height: 6),
          TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(hintText: '••••••••')),
          const SizedBox(height: 24),
          _loading
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  onPressed: _emailAuth,
                  child: Text(_isSignUp ? 'Create account' : 'Log in'),
                ),
        ],
      ),
    );
  }
}
