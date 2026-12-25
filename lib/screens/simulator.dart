part of '../main.dart';

class Simulator extends StatefulWidget {
  const Simulator({super.key});
  @override
  State<Simulator> createState() => _SimulatorState();
}

class _SimulatorState extends State<Simulator> {
  late final calls = data('cs_scenarios')..shuffle();
  final speech = FlutterTts();
  Timer? timer;
  final lines = <String>[];
  int index = 0, seconds = 0, holds = 0, mutes = 0, talking = 0;
  bool active = false, hold = false, muted = false, done = false;
  Data get caller => calls[index];
  void speak(String key) {
    final text = caller[key];
    lines.add(text);
    if (!muted && !hold)
      attempt(() async {
        await speech.speak(text);
      });
  }

  void answer() {
    setState(() {
      active = true;
      speak('opening');
    });
    timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {
        seconds++;
        if (hold) return;
        talking++;
        if (talking == 8) speak('escalation');
        if (talking == 28) speak('resolution');
      }),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final speed = seconds < 120
        ? 95
        : seconds < 300
        ? 70
        : 40;
    final holdScore = holds == 0
        ? 95
        : holds == 1
        ? 70
        : max(0, 40 - holds * 5);
    final muteScore = mutes > 2 ? 45 : 90;
    final overall = ((speed + holdScore + muteScore) / 3).round();
    return frame(
      tr('Call simulator'),
      stack([
        panel([
          const Icon(Icons.headset_mic, size: 56, color: lavender),
          gap,
          hint(
            done
                ? tr('CALL FINISHED')
                : !active
                ? tr('INCOMING CALL')
                : hold
                ? tr('ON HOLD')
                : tr('CONNECTED'),
          ),
          heading(caller['caller']),
          Text(caller['type']),
          gap,
          if (!active && !done)
            FilledButton.icon(
              onPressed: answer,
              icon: const Icon(Icons.call),
              label: Text(tr('Answer')),
            )
          else
            heading(
              '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
            ),
          if (active)
            Wrap(
              children: [
                TextButton.icon(
                  icon: Icon(muted ? Icons.volume_off : Icons.volume_up),
                  label: Text(muted ? tr('Unmute') : tr('Mute')),
                  onPressed: () => setState(() {
                    muted = !muted;
                    if (muted) {
                      speech.stop();
                      mutes++;
                    }
                    lines.add(muted ? tr('Audio muted') : tr('Audio resumed'));
                  }),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.pause),
                  label: Text(hold ? tr('Resume') : tr('Hold')),
                  onPressed: () => setState(() {
                    hold = !hold;
                    if (hold) {
                      speech.stop();
                      holds++;
                    }
                    lines.add(hold ? tr('On hold') : tr('Connected'));
                  }),
                ),
                IconButton.filled(
                  tooltip: tr('Hang up'),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                  ),
                  onPressed: () {
                    timer?.cancel();
                    speech.stop();
                    setState(() {
                      active = false;
                      done = true;
                    });
                  },
                  icon: const Icon(Icons.call_end),
                ),
              ],
            ),
          hint(tr('Voice playback only. Practice aloud without recording.')),
        ]),
        if (done)
          panel([
            heading('${tr('Practice QA')} • $overall%'),
            Text(
              '${tr('Speed')} $speed  ·  ${tr('Hold')} $holdScore  ·  ${tr('Mute')} $muteScore',
            ),
            gap,
            Text(
              holds > 1
                  ? tr(
                      'Explain the delay before placing a caller on hold again.',
                    )
                  : tr('Check for understanding before ending the call.'),
            ),
            FilledButton(
              onPressed: () => setState(() {
                index = (index + 1) % calls.length;
                seconds = holds = mutes = talking = 0;
                done = hold = muted = false;
                lines.clear();
              }),
              child: Text(tr('Next call')),
            ),
          ]),
        for (final line in lines) panel([Text(line)]),
      ]),
    );
  }
}
