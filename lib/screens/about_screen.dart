import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import 'main_screen.dart' show Pages;

/// The club's profile. Everything shown here lives in Firestore at club/info.
class AboutScreen extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const AboutScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<FirestoreService>(context, listen: false);
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.club(),
      builder: (context, snap) {
        if (snap.hasError) return ErrorState(error: snap.error!, what: 'the club profile');
        if (!snap.hasData) return const Loading();
        final club = snap.data!.data();
        if (club == null) {
          return const EmptyState(
            icon: Icons.info_outline,
            title: 'No club profile yet',
            message: 'The club\'s story, values and contacts appear here once they\'re added.',
          );
        }
        List<Map<String, dynamic>> list(String k) =>
            ((club[k] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

        return LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 760;
          final story = _StoryPanel(club: club);
          final values = _ValuesPanel(values: list('values'));
          final contacts = _ContactsPanel(contacts: list('contacts'), socials: list('socials'));
          final join = _JoinPanel(club: club, onNavigate: onNavigate);

          return ListView(
            padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
            children: [
              PageHeader(title: 'About the club', subtitle: club['motto']),
              if (wide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 3, child: story),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: values),
                    ],
                  ),
                )
              else ...[
                story,
                const SizedBox(height: 16),
                values,
              ],
              const SizedBox(height: 16),
              if (wide)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: contacts),
                      const SizedBox(width: 16),
                      Expanded(child: join),
                    ],
                  ),
                )
              else ...[
                contacts,
                const SizedBox(height: 16),
                join,
              ],
            ],
          );
        });
      },
    );
  }
}

class _StoryPanel extends StatelessWidget {
  final Map<String, dynamic> club;
  const _StoryPanel({required this.club});

  @override
  Widget build(BuildContext context) {
    const body = TextStyle(fontSize: 16, height: 1.6, color: Palette.night);
    return Panel(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Our story', style: display(26)),
          const SizedBox(height: 10),
          Text(club['story'] ?? '', style: body),
          const SizedBox(height: 22),
          Text('Our mission', style: display(26)),
          const SizedBox(height: 10),
          Text(club['mission'] ?? '', style: body),
        ],
      ),
    );
  }
}

class _ValuesPanel extends StatelessWidget {
  final List<Map<String, dynamic>> values;
  const _ValuesPanel({required this.values});

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What we stand for', style: display(26)),
          const SizedBox(height: 6),
          for (final v in values)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 7, right: 12),
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Palette.pitch, shape: BoxShape.circle),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(v['title'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(v['description'] ?? '', style: const TextStyle(color: Palette.muted, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ContactsPanel extends StatelessWidget {
  final List<Map<String, dynamic>> contacts;
  final List<Map<String, dynamic>> socials;
  const _ContactsPanel({required this.contacts, required this.socials});

  static IconData _contactIcon(String? type) => switch (type) {
        'email' => Icons.mail_outline,
        'phone' => Icons.phone_outlined,
        'address' => Icons.place_outlined,
        _ => Icons.language,
      };

  static IconData _socialIcon(String label) => switch (label.toLowerCase()) {
        'facebook' => Icons.facebook,
        'instagram' => Icons.camera_alt_outlined,
        'youtube' => Icons.play_circle_outline,
        _ => Icons.alternate_email,
      };

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Contact the club', style: display(26)),
          const SizedBox(height: 8),
          for (final c in contacts)
            InkWell(
              borderRadius: BorderRadius.circular(Radii.control),
              onTap: c['url'] == null ? null : () => launchUrl(Uri.parse(c['url'])),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration:
                          BoxDecoration(color: const Color(0x241B5FD1), borderRadius: BorderRadius.circular(10)),
                      child: Icon(_contactIcon(c['type']), color: Palette.blue, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c['label'] ?? '', style: const TextStyle(color: Palette.muted, fontSize: 13)),
                          Text(c['value'] ?? '', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (socials.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in socials)
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(Uri.parse(s['url'])),
                    icon: Icon(_socialIcon(s['label'] ?? ''), size: 18),
                    label: Text(s['label'] ?? ''),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _JoinPanel extends StatelessWidget {
  final Map<String, dynamic> club;
  final ValueChanged<int> onNavigate;
  const _JoinPanel({required this.club, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return Glass(
      blur: true,
      tint: Palette.night,
      opacity: 0.82,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(club['joinTitle'] ?? '', style: display(28, color: Colors.white)),
          const SizedBox(height: 10),
          Text(club['joinText'] ?? '', style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.5)),
          const SizedBox(height: 22),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: Palette.gold, foregroundColor: Palette.night),
                onPressed: () => onNavigate(Pages.squad),
                child: const Text('Register as a player'),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                ),
                onPressed: () => onNavigate(Pages.officials),
                child: const Text('Register as an official'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
