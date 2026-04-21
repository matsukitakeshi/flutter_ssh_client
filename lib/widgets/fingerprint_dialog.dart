import 'package:flutter/material.dart';

enum FingerprintDialogResult { accept, reject }

class FingerprintDialog extends StatelessWidget {
  final String host;
  final int port;
  final String fingerprint;
  final bool isMismatch;

  const FingerprintDialog({
    super.key,
    required this.host,
    required this.port,
    required this.fingerprint,
    this.isMismatch = false,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(isMismatch ? '警告: ホスト鍵が変わっています' : 'ホストを信頼しますか？'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMismatch)
            const Text(
              'このホストの鍵が以前と異なります。中間者攻撃の可能性があります。',
              style: TextStyle(color: Colors.red),
            ),
          if (!isMismatch)
            Text('$host:$port への初回接続です。'),
          const SizedBox(height: 12),
          const Text('フィンガープリント:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          SelectableText(
            fingerprint,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(context).pop(FingerprintDialogResult.reject),
          child: const Text('拒否'),
        ),
        if (!isMismatch)
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop(FingerprintDialogResult.accept),
            child: const Text('信頼して接続'),
          ),
      ],
    );
  }
}

Future<FingerprintDialogResult?> showFingerprintDialog(
  BuildContext context, {
  required String host,
  required int port,
  required String fingerprint,
  bool isMismatch = false,
}) {
  return showDialog<FingerprintDialogResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => FingerprintDialog(
      host: host,
      port: port,
      fingerprint: fingerprint,
      isMismatch: isMismatch,
    ),
  );
}
