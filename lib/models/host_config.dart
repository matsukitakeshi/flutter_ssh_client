import 'dart:convert';

enum AuthType { password, publicKey }

class HostConfig {
  final String id;
  final String label;
  final String host;
  final int port;
  final String username;
  final AuthType authType;

  const HostConfig({
    required this.id,
    required this.label,
    required this.host,
    required this.port,
    required this.username,
    required this.authType,
  });

  HostConfig copyWith({
    String? id,
    String? label,
    String? host,
    int? port,
    String? username,
    AuthType? authType,
  }) {
    return HostConfig(
      id: id ?? this.id,
      label: label ?? this.label,
      host: host ?? this.host,
      port: port ?? this.port,
      username: username ?? this.username,
      authType: authType ?? this.authType,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'host': host,
        'port': port,
        'username': username,
        'authType': authType.name,
      };

  factory HostConfig.fromJson(Map<String, dynamic> json) => HostConfig(
        id: json['id'] as String,
        label: json['label'] as String,
        host: json['host'] as String,
        port: json['port'] as int,
        username: json['username'] as String,
        authType: AuthType.values.byName(json['authType'] as String),
      );

  static List<HostConfig> listFromJson(String raw) {
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => HostConfig.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static String listToJson(List<HostConfig> hosts) =>
      jsonEncode(hosts.map((h) => h.toJson()).toList());
}
