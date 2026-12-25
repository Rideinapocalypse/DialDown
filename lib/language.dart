import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'translations.dart';

const languages = {'en': 'English', 'de': 'Deutsch', 'tr': 'Türkçe'};
const preference = 'dialdown.interfaceLanguage';
final languageCode = ValueNotifier<String>('en');

void restoreLanguage(SharedPreferences preferences) {
  final saved = preferences.getString(preference);
  final device = WidgetsBinding.instance.platformDispatcher.locales
      .map((l) => l.languageCode)
      .firstWhere(languages.containsKey, orElse: () => 'en');
  languageCode.value = languages.containsKey(saved) ? saved! : device;
}

String localText(String en, String de, String turkish) =>
    switch (languageCode.value) {
      'de' => de,
      'tr' => turkish,
      _ => en,
    };
String tr(String key) {
  final pair = translations[key];
  return pair == null ? key : localText(key, pair.first, pair.last);
}

String ago(int n, String unit) {
  final de = {'m': 'Min.', 'h': 'Std.', 'd': 'Tagen'}[unit];
  final turkish = {'m': 'dk', 'h': 'sa', 'd': 'gün'}[unit];
  return localText(
    '$n$unit ago',
    'vor $n ${unit == 'd' && n == 1 ? 'Tag' : de}',
    '$n $turkish önce',
  );
}

Future<void> pickLanguage(
  BuildContext context,
  SharedPreferences preferences,
) async {
  final selection = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(
              tr('Language'),
              style: Theme.of(c).textTheme.titleLarge,
            ),
          ),
          for (final item in {
            'device': tr('Device language'),
            ...languages,
          }.entries)
            ListTile(
              title: Text(item.value),
              trailing:
                  (preferences.getString(preference) ?? 'device') == item.key
                  ? const Icon(Icons.check_circle)
                  : null,
              onTap: () => Navigator.pop(c, item.key),
            ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
  if (selection == null) return;
  if (selection == 'device') {
    await preferences.remove(preference);
  } else {
    await preferences.setString(preference, selection);
  }
  restoreLanguage(preferences);
}
