part of '../main.dart';

const recoveryUrl = String.fromEnvironment(
  'RECOVERY_URL',
  defaultValue: 'https://rideinapocalypse.github.io/DialDown/',
);
Future<void> changePassword() async {
  final pw = await prompt(tr('New password'), secret: true);
  if (pw == null) return;
  await attempt(() async {
    await db.auth.updateUser(UserAttributes(password: pw));
    toast(tr('Password changed'));
  });
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  String? message;
  bool signup = false, busy = false, visible = false;
  String email = '', password = '', name = '', role = 'agent-inbound';
  Future<void> submit({bool reset = false}) async {
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (!email.contains('@')) throw tr('Enter your email address');
      final redirect = kIsWeb
          ? Uri.base.resolve(Uri.base.path).toString()
          : recoveryUrl;
      if (reset) {
        await db.auth.resetPasswordForEmail(email, redirectTo: redirect);
        message = tr('Check your email for the reset link.');
        return;
      }
      if (signup) {
        if (!RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(name))
          throw tr('Use 3–24 letters, digits or underscores.');
        if (await db
                .from('profiles')
                .select('username')
                .eq('username', name)
                .maybeSingle() !=
            null)
          throw tr('Username already taken');
        final res = await db.auth.signUp(
          email: email,
          password: password,
          emailRedirectTo: redirect,
          data: {'username': name, 'role': role, 'color': '#ff5f1f'},
        );
        if (res.session == null) {
          message = tr('Confirm your email, then sign in.');
          if (mounted) setState(() => signup = false);
        }
      } else {
        await db.auth.signInWithPassword(email: email, password: password);
      }
    } catch (e) {
      message = e is AuthException
          ? e.message
          : e is PostgrestException
          ? e.message
          : e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _formDialog(
    context,
    signup ? tr('Join the community') : tr('Welcome back'),
    Icons.headset_mic_rounded,
    [
      field(tr('Email'), (v) => email = v.trim()),
      field(tr('Password'), (v) => password = v, secret: !visible),
      CheckboxListTile(
        value: visible,
        onChanged: (v) => setState(() => visible = v!),
        title: Text(tr('Show password')),
      ),
      if (signup) ...[
        field(tr('Username'), (v) => name = v.trim(), value: name),
        hint(tr('Your role')),
        roles(role, (v) => setState(() => role = v)),
      ],
      gap,
      FilledButton(
        onPressed: busy ? null : () => submit(),
        child: Text(signup ? tr('Create account') : tr('Log in')),
      ),
      TextButton(
        onPressed: busy
            ? null
            : () => setState(() {
                signup = !signup;
                message = null;
              }),
        child: Text(
          signup ? tr('Already registered? Log in') : tr('Create account'),
        ),
      ),
      if (!signup)
        TextButton(
          onPressed: busy ? null : () => submit(reset: true),
          child: Text(tr('Send password reset email')),
        ),
    ],
    busy: busy,
    message: message,
  );
}

void _chooseInterests() => _popup(const Onboarding());

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  static const icons = {
    'AHTsurvivor': Icons.timer_outlined,
    'QAfeedback': Icons.fact_check_outlined,
    'WFMwoes': Icons.calendar_month_outlined,
    'ScriptKiller': Icons.description_outlined,
    'SilentCalls': Icons.mic_off_outlined,
    'HoldMusicPTSD': Icons.headset_mic_outlined,
  };
  late final account = scope;
  late String role = community.user['role'] ?? 'agent-inbound';
  late final topics = List<String>.from(local('topics', []));
  bool busy = false;
  String? error;

  Future<void> save() async {
    if (busy || account != scope) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (me.isNotEmpty && community.user['role'] != role) {
        await db
            .from('profiles')
            .update({'role': role})
            .eq('id', uid!)
            .select('id')
            .single();
        if (account != scope) return;
        community.user['role'] = role;
      }
      await saveLocal('topics', topics);
      if (account != scope) return;
      await saveLocal('intro', true);
      if (mounted && ModalRoute.of(context)?.isCurrent == true)
        Navigator.pop(context);
    } catch (_) {
      if (mounted)
        setState(() {
          busy = false;
          error = localText(
            'Could not save your interests. Please try again.',
            'Interessen konnten nicht gespeichert werden. Bitte versuche es erneut.',
            'İlgi alanları kaydedilemedi. Lütfen tekrar deneyin.',
          );
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = data('onboard_topics');
    return _formDialog(
      context,
      tr('Choose interests'),
      Icons.tune_rounded,
      [
        if (me.isNotEmpty) ...[
          InputDecorator(
            decoration: InputDecoration(
              labelText: tr('Your role'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: role,
                isExpanded: true,
                items: [
                  for (final key in {
                    role,
                    ...data('roles').map((r) => r['id'] as String),
                  })
                    DropdownMenuItem(
                      value: key,
                      child: Text(
                        showRole(key),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: busy
                    ? null
                    : (v) {
                        if (v != null) setState(() => role = v);
                      },
              ),
            ),
          ),
          gap,
        ],
        Row(
          children: [
            Expanded(child: hint(tr('What would you like to explore?'))),
            const SizedBox(width: 8),
            Text(
              '${options.where((r) => topics.contains(r['id'])).length} / ${options.length}',
              style: const TextStyle(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        gap,
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: CheckboxListTile(
              value: topics.contains(option['id']),
              selected: topics.contains(option['id']),
              tileColor: const Color(0xff1c202b),
              selectedTileColor: const Color(0xff38271f),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              secondary: Icon(icons[option['id']] ?? Icons.tag, size: 21),
              title: Text(
                tr(option['label']),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              onChanged: busy
                  ? null
                  : (v) => setState(() {
                      if (v == true) {
                        topics.add(option['id']);
                      } else {
                        topics.remove(option['id']);
                      }
                    }),
            ),
          ),
        gap,
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(tr('Save interests')),
        ),
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(tr('Cancel')),
        ),
      ],
      width: 490,
      busy: busy,
      message: error,
    );
  }
}
