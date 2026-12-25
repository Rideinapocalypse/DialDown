part of '../main.dart';

Widget evaluator() => frame(
  tr('QA evaluator'),
  stack([
    heading(tr('Evaluate a call')),
    hint(tr('Read the transcript, assign points and compare your verdict.')),
    gap,
    for (final call in data('eval_calls'))
      Card(
        child: ListTile(
          title: Text(call['title']),
          subtitle: Text("${call['difficulty']} · ${call['category']}"),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => evaluate(call),
        ),
      ),
  ]),
);
void evaluate(Data call) {
  final transcript = rows(call['transcript']),
      criteria = rows(call['criteria']);
  final scores = {for (final c in criteria) c['id']: 0};
  int shown = 1;
  bool done = false;
  push(
    StatefulBuilder(
      builder: (context, set) {
        final total = scores.values.fold<int>(0, (a, b) => a + b);
        final verdict =
            call['verdicts'][[
              90,
              70,
              50,
              0,
            ].firstWhere((v) => total >= v).toString()];
        return frame(
          tr('QA scorecard'),
          stack([
            heading(call['title']),
            for (final line in transcript.take(shown))
              panel(
                [hint(line['speaker']), Text(line['text'])],
                color: line['speaker'] == 'agent'
                    ? const Color(0xff27243b)
                    : null,
              ),
            if (shown < transcript.length)
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => set(() => shown++),
                    child: Text(tr('Next line')),
                  ),
                  TextButton(
                    onPressed: () => set(() => shown = transcript.length),
                    child: Text(tr('Reveal all')),
                  ),
                ],
              )
            else ...[
              for (final r in criteria) ...[
                Text("${tr(r['label'])} · ${scores[r['id']]}/${r['max']}"),
                Slider(
                  value: scores[r['id']]!.toDouble(),
                  max: r['max'].toDouble(),
                  divisions: r['max'],
                  onChanged: done
                      ? null
                      : (v) => set(() => scores[r['id']] = v.round()),
                ),
              ],
              heading('${tr('Total')} • $total/100'),
              if (!done)
                FilledButton(
                  onPressed: () => set(() => done = true),
                  child: Text(tr('Submit evaluation')),
                )
              else ...[
                Text(verdict),
                gap,
                FilledButton(
                  onPressed: () => compose(
                    title: "${tr('QA evaluator')} · ${call['title']}",
                    body: '${tr('Total')}: $total/100\n$verdict',
                    tags: 'QAfeedback',
                  ),
                  child: Text(tr('Share to feed')),
                ),
                TextButton(
                  onPressed: () {
                    final calls = data('eval_calls');
                    Navigator.pop(context);
                    evaluate(calls[(calls.indexOf(call) + 1) % calls.length]);
                  },
                  child: Text(tr('Next call')),
                ),
              ],
            ],
          ]),
        );
      },
    ),
  );
}
