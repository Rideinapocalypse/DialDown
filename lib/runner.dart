import 'language.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

int points(int score, int streak, double seconds, bool correct) => max(
  0,
  score +
      (seconds <= 0
          ? -50
          : correct
          ? 100 + (seconds * 3).round() + 15 * streak
          : -30),
);

class Runner extends StatefulWidget {
  final List<Map> tickets;
  final ValueChanged<int>? onFinish;
  const Runner(this.tickets, {super.key, this.onFinish});
  @override
  State<Runner> createState() => _RunnerState();
}

class _RunnerState extends State<Runner> {
  Timer? timer;
  final watch = Stopwatch();
  int limit = 0, index = 0, score = 0, streak = 0, correct = 0;
  int? choice;
  double total = 0, left = 0;
  void start(int seconds) {
    widget.tickets.shuffle();
    limit = seconds;
    index = score = streak = correct = 0;
    total = 0;
    next();
  }

  void next() {
    setState(() {
      choice = null;
      left = limit.toDouble();
    });
    watch
      ..reset()
      ..start();
    timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (watch.elapsedMilliseconds >= limit * 1000) {
        answer(-1);
        return;
      }
      setState(() => left = limit - watch.elapsedMilliseconds / 1000);
    });
  }

  void answer(int option) {
    if (choice != null) return;
    timer?.cancel();
    watch.stop();
    setState(() {
      left = max(0.0, limit - watch.elapsedMilliseconds / 1000);
      total += limit - left;
      choice = left == 0 ? -1 : option;
      final ok = choice == widget.tickets[index]['correct'];
      score = points(score, streak, left, ok);
      if (ok) {
        correct++;
        streak++;
      } else {
        streak = 0;
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.tickets.length;
    final done = index == count;
    final row = done ? null : widget.tickets[index];
    return ListView(
      key: ValueKey(index),
      padding: const EdgeInsets.all(20),
      children: [
        if (done) ...[
          Text(
            '$score ${tr('points')}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          Text(
            '${tr('Accuracy')} ${(100 * correct / count).round()}% · ${tr('Average handle time')} ${(total / count).round()}s',
          ),
          const SizedBox(height: 32),
        ],
        if (limit == 0 || done) ...[
          Text(
            "$count ${localText('calls', 'Anrufe', 'çağrı')}",
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text(
            tr(
              'Choose the best response. Earn extra points for speed and consecutive correct answers.',
            ),
          ),
          for (final d in {'Easy': 45, 'Normal': 30, 'Hard': 18}.entries)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: FilledButton(
                onPressed: () => start(d.value),
                child: Text('${tr(d.key)} · ${d.value}s ${tr('per call')}'),
              ),
            ),
        ] else if (row != null) ...[
          Text(
            '${tr('Call')} ${index + 1}/$count    ·    $score ${tr('points')} · $streak ${tr('in a row')}',
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(value: left / limit),
          Text('${left.ceil()}s ${tr('remaining')}'),
          const SizedBox(height: 24),
          Text(row['caller'], style: Theme.of(context).textTheme.titleLarge),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              '“${row['issue']}”',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          Text(row['q']),
          for (int i = 0; i < row['opts'].length; i++)
            Card(
              color: choice == null
                  ? null
                  : i == row['correct']
                  ? Colors.green.shade900
                  : i == choice
                  ? Colors.red.shade900
                  : null,
              child: ListTile(
                title: Text(row['opts'][i]),
                onTap: choice == null ? () => answer(i) : null,
              ),
            ),
          if (choice != null) ...[
            Text(
              choice == -1
                  ? tr('Time up')
                  : choice == row['correct']
                  ? tr('Correct!')
                  : tr('Not quite'),
            ),
            Text(row['fb']),
            FilledButton(
              onPressed: () {
                index++;
                if (index < count) {
                  next();
                } else {
                  widget.onFinish?.call(score);
                  setState(() {});
                }
              },
              child: Text(index + 1 == count ? tr('Results') : tr('Next call')),
            ),
          ],
        ],
      ],
    );
  }
}
