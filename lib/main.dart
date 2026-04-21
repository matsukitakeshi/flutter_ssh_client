import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/storage_service.dart';
import 'services/known_hosts_service.dart';
import 'services/ssh_service.dart';
import 'screens/host_list_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await createStorageService();
  final knownHosts = KnownHostsService(storage.prefs);

  runApp(
    MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        Provider<KnownHostsService>.value(value: knownHosts),
        ProxyProvider2<StorageService, KnownHostsService, SshService>(
          update: (_, s, kh, __) =>
              SshService(storage: s, knownHosts: kh),
        ),
      ],
      child: const SshClientApp(),
    ),
  );
}

class SshClientApp extends StatelessWidget {
  const SshClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SSH Client',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HostListScreen(),
    );
  }
}
