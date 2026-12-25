part of '../main.dart';

void toast(Object message) {
  messenger.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$message')));
}

Future<bool> attempt(Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    toast(
      e is AuthException
          ? e.message
          : e is PostgrestException
          ? e.message
          : e.toString(),
    );
    return false;
  }
}

Future<T?> push<T>(Widget page) =>
    navigator.currentState!.push<T>(MaterialPageRoute(builder: (_) => page));
void back() => navigator.currentState!.maybePop();
Widget frame(String title, Widget body, {List<Widget>? actions}) => Scaffold(
  appBar: AppBar(title: Text(title), actions: actions),
  body: SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 790),
        child: body,
      ),
    ),
  ),
);
Widget stack(List<Widget> children) => ListView(
  padding: const EdgeInsets.fromLTRB(14, 14, 14, 44),
  children: children,
);
Widget panel(List<Widget> children, {Color? color}) => Card(
  color: color,
  margin: const EdgeInsets.only(bottom: 14),
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  ),
);
const gap = SizedBox(height: 12);
Widget heading(String s) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 8),
  child: Text(
    s,
    style: const TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      height: 1.25,
    ),
  ),
);
Widget hint(String s) => Text(
  s,
  style: const TextStyle(color: Color(0xffb7bfce), fontSize: 13, height: 1.5),
);
Widget field(
  String label,
  ValueChanged<String> change, {
  String value = '',
  int lines = 1,
  bool secret = false,
  int? limit,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: TextFormField(
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    obscureText: secret,
    minLines: lines,
    maxLines: lines == 1 ? 1 : 12,
    maxLength: limit,
    onChanged: change,
  ),
);
Widget choices(
  Iterable<String> options,
  String current,
  ValueChanged<String> change, {
  String Function(String)? label,
}) => SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Row(
    children: [
      for (final o in options.toSet())
        Padding(
          padding: const EdgeInsets.only(right: 7),
          child: ChoiceChip(
            label: Text(tr(label?.call(o) ?? o)),
            selected: o == current,
            onSelected: (_) => change(o),
          ),
        ),
    ],
  ),
);
Widget watch(Widget Function() build) =>
    ListenableBuilder(listenable: community, builder: (_, _) => build());
String showRole(String? role) {
  final r = data('roles').where((v) => v['id'] == role).firstOrNull;
  return tr(r == null ? (role ?? 'Member') : r['name']);
}

Widget roles(String current, ValueChanged<String> change, {bool all = false}) =>
    choices(
      [if (all) 'All', for (final r in data('roles')) r['id']],
      current,
      change,
      label: showRole,
    );
String date(dynamic raw) =>
    DateTime.tryParse('$raw')?.toLocal().toString().substring(0, 16) ??
    raw?.toString() ??
    '';
String now() => DateTime.now().toUtc().toIso8601String();
String day([DateTime? at]) =>
    (at ?? DateTime.now()).toString().substring(0, 10);
Future<String?> prompt(
  String title, {
  String initial = '',
  bool secret = false,
  int lines = 1,
  String action = 'Save',
}) async {
  var text = initial;
  return showDialog<String>(
    context: navigator.currentContext!,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: field(
          title,
          (v) => text = v,
          value: initial,
          secret: secret,
          lines: lines,
        ),
      ),
      actions: [
        TextButton(onPressed: back, child: Text(tr('Cancel'))),
        FilledButton(
          onPressed: () => Navigator.pop(c, text.trim()),
          child: Text(tr(action)),
        ),
      ],
    ),
  );
}

Future<bool> confirm(String title) async =>
    await showDialog<bool>(
      context: navigator.currentContext!,
      builder: (c) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(onPressed: back, child: Text(tr('Cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(tr('Confirm')),
          ),
        ],
      ),
    ) ??
    false;
Future<void> copyText(String s) async {
  await Clipboard.setData(ClipboardData(text: s));
  toast(tr('Copied'));
}

void external(String? address) => attempt(() async {
  final u = Uri.tryParse(address ?? '');
  if (u == null ||
      !['http', 'https'].contains(u.scheme) ||
      !await launchUrl(u, mode: LaunchMode.externalApplication))
    throw tr('Link unavailable');
});
Future<String?> imageFile() async {
  final file = await openFile(
    acceptedTypeGroups: [
      XTypeGroup(
        label: tr('Photos'),
        extensions: ['png', 'jpg', 'jpeg', 'webp'],
        uniformTypeIdentifiers: ['public.image'],
        mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
      ),
    ],
  );
  if (file == null) return null;
  if (await file.length() > 5242880)
    throw tr('Please use an image under 5 MB.');
  final ext = file.name.split('.').last.toLowerCase();
  if (!['png', 'jpeg', 'jpg', 'webp'].contains(ext))
    throw tr('Select a JPEG, PNG or WebP image.');
  return 'data:image/${ext == 'jpg' ? 'jpeg' : ext};base64,${base64Encode(await file.readAsBytes())}';
}

Widget photo(String? url, {double? height = 210, BoxFit fit = BoxFit.cover}) {
  if (url == null || url.isEmpty) return const SizedBox.shrink();
  try {
    final ImageProvider image = url.startsWith('data:image/')
        ? MemoryImage(base64Decode(url.split(',').last))
        : NetworkImage(url);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image(
        image: image,
        fit: fit,
        height: height,
        width: double.infinity,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  } catch (_) {
    return const SizedBox.shrink();
  }
}

Widget avatar(String name) {
  final p = profile(name);
  final url = p['avatar_url'];
  final color = int.tryParse(
    (p['color'] ?? '#674a91').toString().replaceFirst('#', 'ff'),
    radix: 16,
  );
  return CircleAvatar(
    backgroundColor: Color(color ?? 0xff674a91),
    child: url == null || url == ''
        ? Text(
            name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: const TextStyle(color: Colors.white),
          )
        : ClipOval(child: photo(url, height: 40)),
  );
}

String relativeDate(dynamic value) {
  final timestamp = DateTime.tryParse('$value');
  if (timestamp == null) return date(value);
  final elapsed = DateTime.now().difference(timestamp);
  if (elapsed.inMinutes < 1) return tr('now');
  if (elapsed.inHours < 1) return ago(elapsed.inMinutes, 'm');
  if (elapsed.inDays < 1) return ago(elapsed.inHours, 'h');
  if (elapsed.inDays < 7) return ago(elapsed.inDays, 'd');
  return day(timestamp.toLocal());
}
