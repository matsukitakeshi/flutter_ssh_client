import 'dart:async';
import 'dart:typed_data';
import 'package:dartssh2/dartssh2.dart';
import '../models/host_config.dart';
import 'known_hosts_service.dart';
import 'storage_service.dart';

class FingerprintException implements Exception {
  final String host;
  final int port;
  final String fingerprint;
  final FingerprintStatus status;
  const FingerprintException(
      this.host, this.port, this.fingerprint, this.status);
}

class SshSession {
  final SSHClient client;
  final SSHSession session;
  final Stream<Uint8List> stdout;

  const SshSession({
    required this.client,
    required this.session,
    required this.stdout,
  });

  void write(String data) {
    session.stdin.add(Uint8List.fromList(data.codeUnits));
  }

  void resize(int width, int height) {
    session.resizeTerminal(width, height);
  }

  void close() {
    session.close();
    client.close();
  }
}

class SshService {
  final StorageService storage;
  final KnownHostsService knownHosts;

  SshService({required this.storage, required this.knownHosts});

  Future<SshSession> connect(HostConfig config) async {
    final socket = await SSHSocket.connect(config.host, config.port);

    final client = SSHClient(
      socket,
      username: config.username,
      onVerifyHostKey: (type, fingerprint) {
        // fingerprint は Uint8List — hex 文字列に変換して比較
        final hex = fingerprint
            .map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join(':');
        final status = knownHosts.check(config.host, config.port, hex);
        if (status == FingerprintStatus.mismatch) {
          throw FingerprintException(
              config.host, config.port, hex, FingerprintStatus.mismatch);
        }
        if (status == FingerprintStatus.unknown) {
          throw FingerprintException(
              config.host, config.port, hex, FingerprintStatus.unknown);
        }
        return true;
      },
      onPasswordRequest: () async {
        if (config.authType == AuthType.password) {
          return await storage.loadPassword(config.id) ?? '';
        }
        return '';
      },
      identities: config.authType == AuthType.publicKey
          ? await _loadIdentities(config.id)
          : null,
    );

    await client.authenticated;

    final session = await client.shell(
      pty: const SSHPtyConfig(
        type: 'xterm-256color',
        width: 80,
        height: 24,
      ),
    );

    final stdout = StreamController<Uint8List>.broadcast();
    session.stdout.listen(stdout.add, onDone: stdout.close);
    session.stderr.listen(stdout.add);

    return SshSession(
      client: client,
      session: session,
      stdout: stdout.stream,
    );
  }

  Future<List<SSHKeyPair>> _loadIdentities(String hostId) async {
    final pem = await storage.loadPrivateKey(hostId);
    if (pem == null) return [];
    return SSHKeyPair.fromPem(pem);
  }
}
