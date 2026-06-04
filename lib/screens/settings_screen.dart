import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/oauth_service.dart';
import '../core/token_store.dart';
import '../core/widget_position_store.dart';
import '../integrations/google_classroom/classroom_provider.dart';
import '../integrations/google_calendar/calendar_provider.dart';
import '../integrations/gmail/gmail_provider.dart';
import '../integrations/github/github_provider.dart';
import '../widgets/glass_panel.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _googleConnected = false;
  bool _githubConnected = false;
  bool _connectingGoogle = false;
  final _patController = TextEditingController();
  bool _patObscured = true;

  @override
  void initState() {
    super.initState();
    _loadConnectionStatus();
  }

  @override
  void dispose() {
    _patController.dispose();
    super.dispose();
  }

  Future<void> _loadConnectionStatus() async {
    final g = await TokenStore.isGoogleConnected();
    final gh = await TokenStore.isGithubConnected();
    final pat = await TokenStore.getGithubPat();
    if (mounted) {
      setState(() {
        _googleConnected = g;
        _githubConnected = gh;
        if (pat != null) _patController.text = pat;
      });
    }
  }

  Future<void> _connectGoogle() async {
    setState(() => _connectingGoogle = true);
    final ok = await OAuthService.connectGoogle();
    if (mounted) {
      setState(() {
        _connectingGoogle = false;
        _googleConnected = ok;
      });
      if (ok) {
        ref.invalidate(classroomProvider);
        ref.invalidate(calendarProvider);
        ref.invalidate(gmailProvider);
        _showSnack(ok ? 'Google connected!' : 'Connection failed. Check credentials.');
      }
    }
  }

  Future<void> _disconnectGoogle() async {
    await TokenStore.clearGoogle();
    if (mounted) setState(() => _googleConnected = false);
  }

  Future<void> _saveGithubPat() async {
    final pat = _patController.text.trim();
    if (pat.isEmpty) return;
    await TokenStore.saveGithubPat(pat);
    setState(() => _githubConnected = true);
    ref.invalidate(githubProvider);
    _showSnack('GitHub token saved!');
  }

  Future<void> _disconnectGithub() async {
    await TokenStore.clearGithub();
    _patController.clear();
    setState(() => _githubConnected = false);
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: const Color(0xFF1E1E2E), duration: const Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Settings', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D0D1A), Color(0xFF111130), Color(0xFF0D1A2E)],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _SectionLabel('Accounts'),
            const SizedBox(height: 10),
            _GoogleSection(
              connected: _googleConnected,
              connecting: _connectingGoogle,
              onConnect: _connectGoogle,
              onDisconnect: _disconnectGoogle,
            ),
            const SizedBox(height: 10),
            _GithubSection(
              connected: _githubConnected,
              controller: _patController,
              obscured: _patObscured,
              onToggleObscure: () => setState(() => _patObscured = !_patObscured),
              onSave: _saveGithubPat,
              onDisconnect: _disconnectGithub,
            ),
            const SizedBox(height: 24),
            _SectionLabel('Widget'),
            const SizedBox(height: 10),
            _SettingsTile(
              icon: Icons.grid_view_rounded,
              label: 'Reset panel positions',
              onTap: () async {
                await WidgetPositionStore.resetAll();
                _showSnack('Positions reset. Restart to apply.');
              },
            ),
            const SizedBox(height: 24),
            _SectionLabel('About'),
            const SizedBox(height: 10),
            _InfoTile(label: 'School Life Widget', value: 'v1.0.0'),
            _InfoTile(label: 'Flutter', value: '3.44.1'),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w600),
  );
}

class _GoogleSection extends StatelessWidget {
  final bool connected, connecting;
  final VoidCallback onConnect, onDisconnect;
  const _GoogleSection({required this.connected, required this.connecting, required this.onConnect, required this.onDisconnect});

  @override
  Widget build(BuildContext context) {
    return _GlassTile(
      child: Row(
        children: [
          const Text('🔑', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Google Account', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(
                connected ? 'Connected — Gmail, Calendar, Classroom' : 'Not connected',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11),
              ),
            ]),
          ),
          if (connecting)
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0x66FFFFFF)))
          else if (connected)
            _SmallButton(label: 'Disconnect', color: const Color(0x33FF6B6B), onTap: onDisconnect)
          else
            _SmallButton(label: 'Connect', color: const Color(0x2264B4FF), onTap: onConnect),
        ],
      ),
    );
  }
}

class _GithubSection extends StatelessWidget {
  final bool connected, obscured;
  final TextEditingController controller;
  final VoidCallback onToggleObscure, onSave, onDisconnect;
  const _GithubSection({required this.connected, required this.obscured, required this.controller, required this.onToggleObscure, required this.onSave, required this.onDisconnect});

  @override
  Widget build(BuildContext context) {
    return _GlassTile(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('🐙', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('GitHub', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
            Text(connected ? 'Connected via PAT' : 'Paste a Personal Access Token', style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11)),
          ])),
          if (connected) _SmallButton(label: 'Disconnect', color: const Color(0x33FF6B6B), onTap: onDisconnect),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscured,
              style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
              decoration: InputDecoration(
                hintText: 'ghp_xxxxxxxxxxxxxxxxxxxx',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.2), fontSize: 12),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                suffixIcon: IconButton(
                  icon: Icon(obscured ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 16, color: Colors.white.withValues(alpha: 0.3)),
                  onPressed: onToggleObscure,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _SmallButton(label: 'Save', color: const Color(0x2264B4FF), onTap: onSave),
        ]),
        const SizedBox(height: 6),
        Text(
          'Needs: repo, notifications scopes. Create at github.com/settings/tokens',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.25), fontSize: 10),
        ),
      ]),
    );
  }
}

class _GlassTile extends StatelessWidget {
  final Widget child;
  const _GlassTile({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.8),
    ),
    child: child,
  );
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SettingsTile({required this.icon, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: _GlassTile(child: Row(children: [
      Icon(icon, color: Colors.white.withValues(alpha: 0.5), size: 18),
      const SizedBox(width: 12),
      Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 13))),
      Icon(Icons.chevron_right_rounded, color: Colors.white.withValues(alpha: 0.3), size: 18),
    ])),
  );
}

class _InfoTile extends StatelessWidget {
  final String label, value;
  const _InfoTile({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      Expanded(child: Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12))),
      Text(value, style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 12)),
    ]),
  );
}

class _SmallButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _SmallButton({required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
    ),
  );
}
