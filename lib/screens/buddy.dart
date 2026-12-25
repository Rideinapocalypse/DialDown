part of '../main.dart';

Widget buddyPage() {
  final needs = data('buddy_needs');
  final selected = <String>{needs.first['id']};
  return StatefulBuilder(
    builder: (context, set) => watch(() {
      final buddy = local('buddy', '');
      final targets = needs.where((n) => selected.contains(n['id']));
      int score(Data r) =>
          targets.where((n) => n['roles'].contains(r['role'])).length;
      final matches =
          community.people
              .where((p) => p['username'] != me && score(p) > 0)
              .toList()
            ..sort((a, b) => score(b).compareTo(score(a)));
      return frame(
        tr('Shift buddy'),
        stack([
          if (buddy != '')
            panel([
              heading(tr('My buddy')),
              ListTile(
                leading: avatar(buddy),
                title: Text('@$buddy'),
                onTap: () => viewProfile(buddy),
              ),
              TextButton(
                onPressed: () => saveLocal('buddy', ''),
                child: Text(tr('Remove buddy')),
              ),
            ]),
          heading(tr('What would you like help with?')),
          Wrap(
            spacing: 5,
            children: [
              for (final need in needs)
                FilterChip(
                  label: Text(tr(need['label'])),
                  selected: selected.contains(need['id']),
                  onSelected: (v) => set(() {
                    if (v) {
                      selected.add(need['id']);
                    } else {
                      selected.remove(need['id']);
                    }
                  }),
                ),
            ],
          ),
          hint(
            tr(
              'Matches use member roles. Your selection stays on this device.',
            ),
          ),
          gap,
          for (final p in matches)
            panel([
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: avatar(p['username']),
                title: Text("@${p['username']}"),
                subtitle: hint(showRole(p['role'])),
                onTap: () => viewProfile(p['username']),
              ),
              Text(p['bio'] ?? ''),
              if (p['sample'] == true)
                hint(tr('Sample profile'))
              else
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () {
                        if (signed()) saveLocal('buddy', p['username']);
                      },
                      child: Text(tr('Choose buddy')),
                    ),
                    TextButton(
                      onPressed: () {
                        if (signed()) _openDetail(Chat(p['username']));
                      },
                      child: Text(tr('Message')),
                    ),
                  ],
                ),
            ]),
        ]),
      );
    }),
  );
}
