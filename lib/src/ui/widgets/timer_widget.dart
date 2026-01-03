import 'dart:async';
import 'package:flutter/material.dart';

class CountdownTimer extends StatefulWidget {
  final DateTime endsAt;

  const CountdownTimer({super.key, required this.endsAt});

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer> {
  late Duration _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (t) => _updateRemaining(),
    );
  }

  void _updateRemaining() {
    final now = DateTime.now();
    setState(() {
      _remaining = widget.endsAt.difference(now);
      if (_remaining.isNegative) _remaining = Duration.zero;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hours = _remaining.inHours.remainder(24).toString().padLeft(2, '0');
    final mins = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    return Row(
      children: [
        _timeBox(hours),
        const SizedBox(width: 6),
        _timeBox(mins),
        const SizedBox(width: 6),
        _timeBox(secs),
      ],
    );
  }

  Widget _timeBox(String txt) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.black,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      txt,
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    ),
  );
}

/// Simple timer widget that displays time remaining as text
class TimerWidget extends StatefulWidget {
  final DateTime endsAt;
  final TextStyle? style;

  const TimerWidget({super.key, required this.endsAt, this.style});

  @override
  State<TimerWidget> createState() => _TimerWidgetState();
}

class _TimerWidgetState extends State<TimerWidget> {
  late Duration _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (t) => _updateRemaining(),
    );
  }

  void _updateRemaining() {
    if (!mounted) return;
    final now = DateTime.now();
    setState(() {
      _remaining = widget.endsAt.difference(now);
      if (_remaining.isNegative) _remaining = Duration.zero;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative || _remaining == Duration.zero) {
      return Text('Ended', style: widget.style);
    }

    final days = _remaining.inDays;
    final hours = _remaining.inHours.remainder(24);
    final mins = _remaining.inMinutes.remainder(60);
    final secs = _remaining.inSeconds.remainder(60);

    String timeText;
    if (days > 0) {
      timeText = '${days}d ${hours}h';
    } else if (hours > 0) {
      timeText = '${hours}h ${mins}m';
    } else if (mins > 0) {
      timeText = '${mins}m ${secs}s';
    } else {
      timeText = '${secs}s';
    }

    return Text(timeText, style: widget.style);
  }
}
