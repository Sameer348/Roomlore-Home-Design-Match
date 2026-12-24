import 'package:flutter/material.dart' hide Page;
import '../art.dart';
import '../legal.dart';
import 'widgets.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    return Page(title: 'Settings', child: ListenableBuilder(listenable: s, builder: (context, _) {
      Widget sw(String t, String note, bool v, ValueChanged<bool> set) => SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 6), activeTrackColor: leaf, title: Text(t, style: head(18)), subtitle: Text(note, style: body(14)), value: v, onChanged: set);
      Widget link(String t, VoidCallback f) => ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 6), title: Text(t, style: head(18)), trailing: const Icon(Icons.chevron_right_rounded, color: inkSoft), onTap: f);
      return Material(type: MaterialType.transparency, child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        sw('Music', 'Quiet tunes for home and puzzles', s.music, (v) => s.music = v),
        sw('Sound effects', 'Matches, coins and furniture', s.sfx, (v) => s.sfx = v),
        sw('Vibration', 'Small taps on big matches', s.buzz, (v) => s.buzz = v),
        sw('Calm effects', 'No shaking, fewer sparks', s.calm, (v) => s.calm = v),
        const Divider(height: 28),
        link('Privacy policy', () => go<void>(context, const Legal('Privacy policy', privacyPolicy))),
        link('Terms of service', () => go<void>(context, const Legal('Terms of service', terms))),
        link('Open source licences', () => showLicensePage(context: context, applicationName: appTitle, applicationVersion: '1.0.0')),
        link('Reset progress', () async {
          final yes = await card<bool>(context, dismissible: true, (c) => Paper(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Reset progress?', style: head(24)),
            const SizedBox(height: 8),
            Text('This clears your coins, levels and every room. It cannot be undone.', textAlign: TextAlign.center, style: body(16)),
            const SizedBox(height: 18),
            Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
              Clay('Keep it', onTap: () => Navigator.pop(c, false)),
              Clay('Reset', color: const Color(0xFFB83B28), onTap: () => Navigator.pop(c, true)),
            ]),
          ])));
          if (yes ?? false) s.reset();
        }),
      ]));
    }));
  }
}

class Legal extends StatelessWidget {
  const Legal(this.title, this.parts, {super.key});
  final String title;
  final List<(String, String)> parts;
  @override
  Widget build(BuildContext context) => Page(title: title, child: SelectionArea(child: ListView(padding: const EdgeInsets.fromLTRB(6, 0, 6, 32), children: [
    Text('Last updated $legalDate', style: body(14)),
    for (final (h, t) in parts) ...[const SizedBox(height: 18), Text(h, style: head(19)), const SizedBox(height: 4), Text(t, style: body(16, ink))],
  ])));
}
