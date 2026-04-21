import 'package:shared_preferences/shared_preferences.dart';

enum FingerprintStatus { unknown, match, mismatch }

class KnownHostsService {
  final SharedPreferences _prefs;

  KnownHostsService(this._prefs);

  String _key(String host, int port) => 'kh_${host}_$port';

  FingerprintStatus check(String host, int port, String fingerprint) {
    final stored = _prefs.getString(_key(host, port));
    if (stored == null) return FingerprintStatus.unknown;
    return stored == fingerprint
        ? FingerprintStatus.match
        : FingerprintStatus.mismatch;
  }

  Future<void> trust(String host, int port, String fingerprint) async {
    await _prefs.setString(_key(host, port), fingerprint);
  }

  Future<void> remove(String host, int port) async {
    await _prefs.remove(_key(host, port));
  }
}
