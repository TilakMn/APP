import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../utils/theme.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});
  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _maxCtrl = TextEditingController(text: '50');
  bool _codeExpires = false;
  bool _limitMembers = true;
  bool _loading = false;
  String _generatedCode = '';

  @override
  void initState() {
    super.initState();
    _generatedCode = _makeCode();
  }

  String _makeCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final buf = StringBuffer();
    final seed = DateTime.now().millisecondsSinceEpoch;
    for (int i = 0; i < 6; i++) {
      buf.write(chars[(seed ~/ (i + 1)) % chars.length]);
    }
    return buf.toString();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a group name')));
      return;
    }
    setState(() => _loading = true);
    final auth = context.read<AuthService>();
    final chat = context.read<ChatService>();
    final uid = auth.firebaseUser?.uid ?? '';
    final err = await chat.createGroup(
      name: name,
      description: _descCtrl.text.trim(),
      adminUid: uid,
      maxMembers: _limitMembers ? int.tryParse(_maxCtrl.text) ?? 50 : null,
      codeExpires: _codeExpires,
    );
    setState(() => _loading = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err), backgroundColor: Colors.red));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Group created!'), backgroundColor: Colors.green));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create group')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Group name *', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(hintText: 'e.g. Project Alpha')),
            const SizedBox(height: 16),
            const Text('Description', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            TextField(controller: _descCtrl, maxLines: 2,
                decoration: const InputDecoration(hintText: 'What is this group about?')),
            const SizedBox(height: 24),

            // Generated code display
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE1F5EE),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1D9E75)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                const Text('Join code', style: TextStyle(color: Color(0xFF0F6E56), fontSize: 13)),
                const SizedBox(height: 8),
                Text(_generatedCode,
                    style: const TextStyle(
                        fontSize: 30, fontWeight: FontWeight.bold,
                        letterSpacing: 6, color: Color(0xFF085041),
                        fontFamily: 'monospace')),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  TextButton.icon(
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Regenerate'),
                    style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
                    onPressed: () => setState(() => _generatedCode = _makeCode()),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy'),
                    style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: _generatedCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Code copied!')));
                    },
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 16),

            // Options
            Card(
              child: Column(children: [
                SwitchListTile(
                  value: _codeExpires,
                  activeColor: AppTheme.primary,
                  onChanged: (v) => setState(() => _codeExpires = v),
                  title: const Text('Code expiration'),
                  subtitle: const Text('Code expires after 24 hours'),
                ),
                const Divider(height: 0),
                SwitchListTile(
                  value: _limitMembers,
                  activeColor: AppTheme.primary,
                  onChanged: (v) => setState(() => _limitMembers = v),
                  title: const Text('Limit members'),
                  subtitle: const Text('Set a maximum member count'),
                ),
                if (_limitMembers) ...[
                  const Divider(height: 0),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(children: [
                      const Text('Max members:'),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 80,
                        child: TextField(
                          controller: _maxCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 28),
            _loading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton(onPressed: _create, child: const Text('Create group')),
          ],
        ),
      ),
    );
  }
}
