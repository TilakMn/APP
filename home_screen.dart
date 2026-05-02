import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../models/models.dart';
import '../utils/theme.dart';
import 'chat_screen.dart';
import 'create_group_screen.dart';
import 'join_group_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('CodeChat'),
        actions: [
          IconButton(
            icon: const Icon(Icons.vpn_key_rounded),
            tooltip: 'Join group',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const JoinGroupScreen())),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'logout') {
                await auth.signOut();
                Navigator.pushReplacement(context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()));
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'logout', child: Text('Log out')),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [Tab(text: 'Groups'), Tab(text: 'Direct')],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [_GroupsTab(), _DirectTab()],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accent,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const CreateGroupScreen())),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

// ─── Groups Tab ───────────────────────────────────────────────
class _GroupsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final chat = context.read<ChatService>();
    final uid = auth.firebaseUser?.uid ?? '';

    return StreamBuilder<List<GroupModel>>(
      stream: chat.userGroups(uid),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final groups = snap.data ?? [];
        if (groups.isEmpty) {
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.lock_outline, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('No groups yet', style: TextStyle(fontSize: 18, color: Colors.grey)),
              const SizedBox(height: 8),
              const Text('Create or join a group to get started'),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.vpn_key_rounded),
                label: const Text('Join with code'),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const JoinGroupScreen())),
              ),
            ]),
          );
        }
        return ListView.separated(
          itemCount: groups.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 0, indent: 72),
          itemBuilder: (context, i) {
            final g = groups[i];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: _colorFor(g.id),
                child: Text(g.name.substring(0, 1).toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
              title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(g.lastMessage ?? 'No messages yet',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: g.lastMessageAt != null
                  ? Text(_formatTime(g.lastMessageAt!),
                      style: const TextStyle(fontSize: 12, color: Colors.grey))
                  : null,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ChatScreen(group: g))),
            );
          },
        );
      },
    );
  }

  Color _colorFor(String id) {
    final colors = [AppTheme.primary, const Color(0xFF534AB7), const Color(0xFFD85A30),
      const Color(0xFFBA7517), const Color(0xFF993556)];
    return colors[id.hashCode % colors.length];
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    if (dt.day == now.day) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day}/${dt.month}';
  }
}

// ─── Direct Tab ───────────────────────────────────────────────
class _DirectTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
        SizedBox(height: 16),
        Text('Direct messages', style: TextStyle(fontSize: 18, color: Colors.grey)),
        SizedBox(height: 8),
        Text('Tap a member\'s name in a group to start a DM'),
      ]),
    );
  }
}
