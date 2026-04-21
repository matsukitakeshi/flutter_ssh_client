import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/host_config.dart';
import '../services/storage_service.dart';
import 'host_edit_screen.dart';
import 'terminal_screen.dart';

class HostListScreen extends StatefulWidget {
  const HostListScreen({super.key});

  @override
  State<HostListScreen> createState() => _HostListScreenState();
}

class _HostListScreenState extends State<HostListScreen> {
  late List<HostConfig> _hosts;

  @override
  void initState() {
    super.initState();
    final storage = context.read<StorageService>();
    _hosts = storage.loadHosts();
  }

  Future<void> _openEdit({HostConfig? existing}) async {
    final storage = context.read<StorageService>();
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => HostEditScreen(existing: existing),
      ),
    );
    if (result == true) {
      setState(() => _hosts = storage.loadHosts());
    }
  }

  Future<void> _delete(HostConfig host) async {
    final storage = context.read<StorageService>();
    _hosts.removeWhere((h) => h.id == host.id);
    await storage.saveHosts(_hosts);
    await storage.deletePassword(host.id);
    await storage.deletePrivateKey(host.id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SSH Hosts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _openEdit(),
          ),
        ],
      ),
      body: _hosts.isEmpty
          ? const Center(child: Text('+ ボタンでホストを追加'))
          : ListView.builder(
              itemCount: _hosts.length,
              itemBuilder: (context, index) {
                final host = _hosts[index];
                return ListTile(
                  leading: const Icon(Icons.computer),
                  title: Text(host.label),
                  subtitle: Text('${host.username}@${host.host}:${host.port}'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') _openEdit(existing: host);
                      if (v == 'delete') _delete(host);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('編集')),
                      PopupMenuItem(value: 'delete', child: Text('削除')),
                    ],
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TerminalScreen(config: host),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
