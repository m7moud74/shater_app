import 'dart:async';

import 'package:flutter/material.dart';

/// Types [text] letter by letter, pauses, then starts over.
class TypewriterText extends StatefulWidget {
  const TypewriterText(
    this.text, {
    super.key,
    this.style,
    this.speed = const Duration(milliseconds: 55),
    this.pause = const Duration(milliseconds: 1600),
    this.loop = true,
  });

  final String text;
  final TextStyle? style;
  final Duration speed;
  final Duration pause;
  final bool loop;

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> {
  Timer? _timer;
  int _visible = 0;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    _visible = 0;
    _paused = false;
    _timer = Timer.periodic(widget.speed, (timer) {
      if (!mounted) return;
      if (_paused) return;
      setState(() {
        if (_visible < widget.text.length) {
          _visible++;
        } else if (widget.loop) {
          _paused = true;
          Timer(widget.pause, () {
            if (!mounted) return;
            setState(() {
              _visible = 0;
              _paused = false;
            });
          });
        } else {
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(widget.text.substring(0, _visible), style: widget.style);
  }
}
