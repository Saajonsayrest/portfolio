import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'buttons.dart';

/// A small quiet button that copies [text] to the clipboard and says so for two seconds.
/// The clipboard is only touched when the visitor presses it.
class CopyButton extends StatefulWidget {
  const CopyButton({
    required this.text,
    required this.label,
    required this.doneLabel,
    this.semanticLabel,
    super.key,
  });

  final String text;
  final String label;
  final String doneLabel;
  final String? semanticLabel;

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  Timer? _timer;
  bool _done = false;

  /// How wide the button was when it was pressed. It keeps at least that width while it says
  /// [CopyButton.doneLabel], so nothing beside it moves.
  double _width = 0;

  Future<void> _copy() async {
    if (!_done) {
      _width = context.size?.width ?? 0;
    }
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) {
      return;
    }
    setState(() => _done = true);
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _done = false);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: IntrinsicWidth(
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: _done ? _width : 0),
          child: GhostButton(
            label: _done ? widget.doneLabel : widget.label,
            small: true,
            expand: true,
            semanticLabel: _done ? widget.doneLabel : widget.semanticLabel,
            onPressed: _copy,
          ),
        ),
      ),
    );
  }
}
