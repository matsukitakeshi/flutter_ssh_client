import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/host_config.dart';
import '../services/storage_service.dart';

class HostEditScreen extends StatefulWidget {
  final HostConfig? existing;
  const HostEditScreen({super.key, this.existing});

  @override
  State<HostEditScreen> createState() => _HostEditScreenState();
}

class _HostEditScreenState extends State<HostEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _label;
  late final TextEditingController _host;
  late final TextEditingController _port;
  late final TextEditingController _username;
  late final TextEditingController _password;
  late final TextEditingController _privateKey;
  late AuthType _authType;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _label = TextEditingController(text: e?.label ?? '');
    _host = TextEditingController(text: e?.host ?? '');
    _port = TextEditingController(text: e?.port.toString() ?? '22');
    _username = TextEditingController(text: e?.username ?? '');
    _password = TextEditingController();
    _privateKey = TextEditingController();
    _authType = e?.authType ?? AuthType.password;
  }

  @override
  void dispose() {
    for (final c in [_label, _host, _port, _username, _password, _privateKey]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final storage = context.read<StorageService>();
    final hosts = storage.loadHosts();

    final id = widget.existing?.id ?? const Uuid().v4();
    final config = HostConfig(
      id: id,
      label: _label.text.trim(),
      host: _host.text.trim(),
      port: int.parse(_port.text.trim()),
      username: _username.text.trim(),
      authType: _authType,
    );

    final idx = hosts.indexWhere((h) => h.id == id);
    if (idx >= 0) {
      hosts[idx] = config;
    } else {
      hosts.add(config);
    }
    await storage.saveHosts(hosts);

    if (_authType == AuthType.password && _password.text.isNotEmpty) {
      await storage.savePassword(id, _password.text);
    }
    if (_authType == AuthType.publicKey && _privateKey.text.isNotEmpty) {
      await storage.savePrivateKey(id, _privateKey.text);
    }

    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'ホストを追加' : 'ホストを編集')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _label,
              decoration: const InputDecoration(labelText: '表示名'),
              validator: (v) => v!.trim().isEmpty ? '必須' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _host,
              decoration: const InputDecoration(labelText: 'ホスト / IP'),
              validator: (v) => v!.trim().isEmpty ? '必須' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _port,
              decoration: const InputDecoration(labelText: 'ポート'),
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse(v ?? '');
                if (n == null || n < 1 || n > 65535) return '1〜65535';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _username,
              decoration: const InputDecoration(labelText: 'ユーザー名'),
              validator: (v) => v!.trim().isEmpty ? '必須' : null,
            ),
            const SizedBox(height: 16),
            SegmentedButton<AuthType>(
              segments: const [
                ButtonSegment(
                    value: AuthType.password, label: Text('パスワード')),
                ButtonSegment(
                    value: AuthType.publicKey, label: Text('公開鍵')),
              ],
              selected: {_authType},
              onSelectionChanged: (s) =>
                  setState(() => _authType = s.first),
            ),
            const SizedBox(height: 12),
            if (_authType == AuthType.password)
              TextFormField(
                controller: _password,
                decoration: const InputDecoration(
                  labelText: 'パスワード',
                  helperText: '空のままにすると既存の値を維持します',
                ),
                obscureText: true,
              ),
            if (_authType == AuthType.publicKey)
              TextFormField(
                controller: _privateKey,
                decoration: const InputDecoration(
                  labelText: '秘密鍵 (PEM)',
                  helperText: '-----BEGIN ... PRIVATE KEY----- の内容を貼り付け',
                ),
                maxLines: 6,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('保存')),
          ],
        ),
      ),
    );
  }
}
