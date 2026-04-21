import 'package:flutter/material.dart';

class TerminalKeyboardBar extends StatelessWidget {
  const TerminalKeyboardBar({
    super.key,
    required this.onInput,
    required this.onPaste,
    required this.ctrlActive,
    required this.onCtrlToggle,
  });

  final void Function(String) onInput;
  final VoidCallback onPaste;
  final bool ctrlActive;
  final VoidCallback onCtrlToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[900],
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        children: [
          _key('ESC', '\x1b'),
          _key('Tab', '\t'),
          _ctrlKey(),
          _divider(),
          _key('↑', '\x1b[A'),
          _key('↓', '\x1b[B'),
          _key('←', '\x1b[D'),
          _key('→', '\x1b[C'),
          _divider(),
          _key('|', '|'),
          _key('`', '`'),
          _key('~', '~'),
          _key('/', '/'),
          _key('-', '-'),
          _divider(),
          _pasteKey(),
        ],
      ),
    );
  }

  Widget _key(String label, String data) => _KeyButton(
        label: label,
        onTap: () => onInput(data),
      );

  Widget _ctrlKey() => _KeyButton(
        label: 'Ctrl',
        active: ctrlActive,
        onTap: onCtrlToggle,
      );

  Widget _pasteKey() => _KeyButton(
        label: 'Paste',
        onTap: onPaste,
      );

  Widget _divider() => Container(
        width: 1,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        color: Colors.grey[700],
      );
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: active ? Colors.teal : Colors.grey[800],
            borderRadius: BorderRadius.circular(4),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ),
    );
  }
}
