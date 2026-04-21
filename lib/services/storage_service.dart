import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/host_config.dart';

const _hostsKey = 'ssh_hosts';

class StorageService {
  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure;

  StorageService(this._prefs) : _secure = const FlutterSecureStorage();

  SharedPreferences get prefs => _prefs;

  // ホスト設定 -----------------------------------------------------------

  List<HostConfig> loadHosts() {
    final raw = _prefs.getString(_hostsKey);
    if (raw == null || raw.isEmpty) return [];
    return HostConfig.listFromJson(raw);
  }

  Future<void> saveHosts(List<HostConfig> hosts) async {
    await _prefs.setString(_hostsKey, HostConfig.listToJson(hosts));
  }

  // パスワード -----------------------------------------------------------

  Future<void> savePassword(String hostId, String password) async {
    await _secure.write(key: 'pw_$hostId', value: password);
  }

  Future<String?> loadPassword(String hostId) async {
    return _secure.read(key: 'pw_$hostId');
  }

  Future<void> deletePassword(String hostId) async {
    await _secure.delete(key: 'pw_$hostId');
  }

  // 秘密鍵 --------------------------------------------------------------

  Future<void> savePrivateKey(String hostId, String pem) async {
    await _secure.write(key: 'key_$hostId', value: pem);
  }

  Future<String?> loadPrivateKey(String hostId) async {
    return _secure.read(key: 'key_$hostId');
  }

  Future<void> deletePrivateKey(String hostId) async {
    await _secure.delete(key: 'key_$hostId');
  }
}

Future<StorageService> createStorageService() async {
  final prefs = await SharedPreferences.getInstance();
  return StorageService(prefs);
}
