import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class FixturesScreen extends StatelessWidget {
  const FixturesScreen({super.key});

  Future<void> _openForm(BuildContext context) async {
    final db = Provider.of<FirestoreService>(context, listen: false);
    final club = await db.club().first;
    if (!context.mounted) return;
    final home = TextEditingController(text: (club.data()?['name'] ?? '') as String);
    final away = TextEditingController();
    final venue = TextEditingController();
    var type = 'League';
    DateTime? day;
    TimeOfDay time = const TimeOfDay(hour: 15, minute: 0);

    showFormDialog(
      context: context,
      title: 'Add fixture',
      submitLabel: 'Add fixture',
      fields: (setState) => [
        TextFormField(
          controller: home,
          decoration: const InputDecoration(labelText: 'Home team', prefixIcon: Icon(Icons.home_outlined)),
          validator: (v) => requiredField(v, 'the home team'),
        ),
        TextFormField(
          controller: away,
          decoration: const InputDecoration(labelText: 'Away team', prefixIcon: Icon(Icons.flight_takeoff)),
          validator: (v) => requiredField(v, 'the away team'),
        ),
        Row(
          children: [
            Expanded(
              child: FormField<DateTime>(
                validator: (_) => day == null ? 'Pick a date' : null,
                builder: (field) => _PickerField(
                  icon: Icons.calendar_today_outlined,
                  label: day == null ? 'Date' : DateFormat('EEE d MMM yyyy').format(day!),
                  error: field.errorText,
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: day ?? now,
                      firstDate: DateTime(now.year - 1),
                      lastDate: DateTime(now.year + 2),
                    );
                    if (picked != null) setState(() => day = picked);
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PickerField(
                icon: Icons.schedule,
                label: time.format(context),
                onTap: () async {
                  final picked = await showTimePicker(context: context, initialTime: time);
                  if (picked != null) setState(() => time = picked);
                },
              ),
            ),
          ],
        ),
        DropdownButtonFormField<String>(
          initialValue: type,
          decoration: const InputDecoration(labelText: 'Competition', prefixIcon: Icon(Icons.emoji_events_outlined)),
          items: const [
            DropdownMenuItem(value: 'League', child: Text('League')),
            DropdownMenuItem(value: 'Cup', child: Text('Cup')),
            DropdownMenuItem(value: 'Friendly', child: Text('Friendly')),
          ],
          onChanged: (v) => setState(() => type = v ?? type),
        ),
        TextFormField(
          controller: venue,
          decoration: const InputDecoration(labelText: 'Venue', prefixIcon: Icon(Icons.place_outlined)),
          validator: (v) => requiredField(v, 'the venue'),
        ),
      ],
      onSubmit: () async {
        final kickoff = DateTime(day!.year, day!.month, day!.day, time.hour, time.minute);
        await db.addFixture({
          'match': '${home.text.trim()} vs ${away.text.trim()}',
          'date': DateFormat('EEE d MMM yyyy, h:mm a').format(kickoff),
          'kickoff': Timestamp.fromDate(kickoff),
          'type': type,
          'venue': venue.text.trim(),
        });
        if (context.mounted) showMessage(context, 'Fixture added.');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final db = Provider.of<FirestoreService>(context, listen: false);
    final online = Provider.of<ConnectivityService>(context).isOnline;
    final canEdit = auth.isAdmin && online;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Fixtures',
          subtitle: 'Upcoming matches, soonest first.',
          action: canEdit
              ? FilledButton.icon(
                  onPressed: () => _openForm(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add fixture'),
                )
              : null,
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.fixtures(),
            builder: (context, snap) {
              if (snap.hasError) return ErrorState(error: snap.error!, what: 'fixtures');
              if (!snap.hasData) return const Loading();
              final now = DateTime.now();
              final docs = snap.data!.docs;
              if (docs.isEmpty) {
                return EmptyState(
                  icon: Icons.event_outlined,
                  title: 'No fixtures yet',
                  message: canEdit
                      ? 'Add the first match so members know when and where to turn up.'
                      : 'Matches appear here once the club adds them.',
                  action: canEdit
                      ? FilledButton(onPressed: () => _openForm(context), child: const Text('Add fixture'))
                      : null,
                );
              }
              DateTime k(QueryDocumentSnapshot<Map<String, dynamic>> d) => (d.data()['kickoff'] as Timestamp).toDate();
              final upcoming = docs.where((d) => k(d).isAfter(now)).toList();
              final played = docs.where((d) => !k(d).isAfter(now)).toList().reversed.toList();

              Widget card(QueryDocumentSnapshot<Map<String, dynamic>> d, {bool past = false}) => _FixtureCard(
                    data: d.data(),
                    kickoff: k(d),
                    past: past,
                    onDelete: canEdit
                        ? () async {
                            if (await confirmDelete(context,
                                title: 'Delete fixture?', message: '${d.data()['match']} will be removed.')) {
                              await db.deleteFixture(d.id);
                            }
                          }
                        : null,
                  );

              return ListView(
                padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
                children: [
                  if (upcoming.isEmpty)
                    const Panel(child: Text('No upcoming matches.', style: TextStyle(color: Palette.muted)))
                  else
                    for (final d in upcoming) card(d),
                  if (played.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Played', style: display(22, color: Palette.muted, weight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    for (final d in played) card(d, past: true),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FixtureCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final DateTime kickoff;
  final bool past;
  final VoidCallback? onDelete;

  const _FixtureCard({required this.data, required this.kickoff, required this.past, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final match = (data['match'] ?? '').toString();
    final sides = match.split(RegExp(r'\s+vs\.?\s+', caseSensitive: false));
    final type = (data['type'] ?? '').toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Opacity(
        opacity: past ? 0.65 : 1,
        child: Panel(
          padding: const EdgeInsets.all(0),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Date block
                Container(
                  width: 84,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF1A3A66), Palette.night],
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(DateFormat('EEE').format(kickoff),
                          style: const TextStyle(color: Colors.white70, fontSize: 13)),
                      Text('${kickoff.day}', style: display(36, color: Colors.white)),
                      Text(DateFormat('MMM').format(kickoff),
                          style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (sides.length == 2)
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            children: [
                              Text(sides[0], style: display(24)),
                              Text('vs', style: display(18, color: Palette.muted, weight: FontWeight.w500)),
                              Text(sides[1], style: display(24)),
                            ],
                          )
                        else
                          Text(match, style: display(24)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (type.isNotEmpty)
                              Tag(type,
                                  color: type == 'Friendly' ? Palette.muted : Palette.blue,
                                  background: type == 'Friendly'
                                      ? Colors.white.withValues(alpha: 0.7)
                                      : const Color(0x241B5FD1)),
                            _Meta(Icons.schedule, DateFormat('h:mm a').format(kickoff)),
                            _Meta(Icons.place_outlined, (data['venue'] ?? '').toString()),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (onDelete != null)
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: IconButton(
                      tooltip: 'Delete fixture',
                      icon: const Icon(Icons.delete_outline, color: Palette.muted),
                      onPressed: onDelete,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Palette.muted),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(color: Palette.muted, fontSize: 14)),
      ],
    );
  }
}

class _PickerField extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? error;
  final VoidCallback onTap;

  const _PickerField({required this.icon, required this.label, required this.onTap, this.error});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.control),
      child: InputDecorator(
        decoration: InputDecoration(prefixIcon: Icon(icon), errorText: error),
        child: Text(label, style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}
