import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:xterm/xterm.dart';
import '../models/host_config.dart';
import '../services/ssh_service.dart';
import '../services/known_hosts_service.dart';
import '../widgets/fingerprint_dialog.dart';
import '../widgets/terminal_keyboard_bar.dart';

class TerminalScreen extends StatefulWidget {
  final HostConfig config;
  const TerminalScreen({super.key, required this.config});

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  final _terminal = Terminal(maxLines: 10000);
  final _terminalController = TerminalController();
  SshSession? _session;
  String? _error;
  bool _connecting = true;
  double _fontSize = 14;
  bool _ctrlActive = false;

  @override
  void initState() {
    super.initState();
    _terminal.onOutput = _handleTerminalOutput;
    _terminal.onResize = (w, h, _, __) => _session?.resize(w, h);
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  void _handleTerminalOutput(String data) {
    if (_ctrlActive && data.length == 1) {
      setState(() => _ctrlActive = false);
      final code = data.codeUnitAt(0);
      final int? ctrlCode;
      if (code >= 97 && code <= 122) {
        ctrlCode = code - 96; // a-z → ^A-^Z (1-26)
      } else if (code >= 64 && code <= 95) {
        ctrlCode = code - 64; // @A-Z[\]^_ → 0-31
      } else {
        ctrlCode = null;
      }
      _session?.write(ctrlCode != null ? String.fromCharCode(ctrlCode) : data);
    } else {
      _session?.write(data);
    }
  }

  Future<void> _connect() async {
    final ssh = context.read<SshService>();
    final kh = context.read<KnownHostsService>();

    try {
      final session = await ssh.connect(widget.config);
      session.stdout.listen(
        (data) => _terminal.write(String.fromCharCodes(data)),
        onDone: () {
          if (mounted) setState(() => _error = '接続が切断されました');
        },
      );
      if (mounted) {
        setState(() {
          _session = session;
          _connecting = false;
        });
      }
    } on FingerprintException catch (e) {
      if (!mounted) return;
      final result = await showFingerprintDialog(
        context,
        host: e.host,
        port: e.port,
        fingerprint: e.fingerprint,
        isMismatch: e.status == FingerprintStatus.mismatch,
      );
      if (result == FingerprintDialogResult.accept) {
        await kh.trust(e.host, e.port, e.fingerprint);
        _connect();
      } else {
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _connecting = false;
        });
      }
    }
  }

  Future<void> _copySelection() async {
    final selection = _terminalController.selection;
    if (selection == null) return;
    final text = _terminal.buffer.getText(selection);
    await Clipboard.setData(ClipboardData(text: text));
    _terminalController.clearSelection();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('コピーしました'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null) {
      _terminal.paste(text);
      _terminalController.clearSelection();
    }
  }

  @override
  void dispose() {
    _session?.close();
    _terminalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.grey[900],
        foregroundColor: Colors.white,
        title: Text(widget.config.label, style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            icon: const Icon(Icons.text_decrease),
            tooltip: '文字を小さく',
            onPressed: () =>
                setState(() => _fontSize = (_fontSize - 1).clamp(8, 32)),
          ),
          IconButton(
            icon: const Icon(Icons.text_increase),
            tooltip: '文字を大きく',
            onPressed: () =>
                setState(() => _fontSize = (_fontSize + 1).clamp(8, 32)),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_connecting) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.green),
            SizedBox(height: 16),
            Text('接続中...', style: TextStyle(color: Colors.white)),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              SelectableText(
                _error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _error = null;
                    _connecting = true;
                  });
                  _connect();
                },
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('再接続'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              TerminalView(
                _terminal,
                controller: _terminalController,
                theme: TerminalThemes.defaultTheme,
                textStyle: TerminalStyle(fontSize: _fontSize),
                autofocus: true,
              ),
              ListenableBuilder(
                listenable: _terminalController,
                builder: (context, _) {
                  if (_terminalController.selection == null) {
                    return const SizedBox.shrink();
                  }
                  return Positioned(
                    top: 8,
                    right: 8,
                    child: ElevatedButton.icon(
                      onPressed: _copySelection,
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        TerminalKeyboardBar(
          onInput: (data) => _session?.write(data),
          onPaste: _paste,
          ctrlActive: _ctrlActive,
          onCtrlToggle: () => setState(() => _ctrlActive = !_ctrlActive),
        ),
      ],
    );
  }
}
