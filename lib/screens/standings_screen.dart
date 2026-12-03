import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class StandingsScreen extends StatelessWidget {
  const StandingsScreen({super.key});

  static const _numbers = [('w', 'Won'), ('d', 'Drawn'), ('l', 'Lost'), ('gf', 'Goals for'), ('ga', 'Goals against')];

  void _openEditor(BuildContext context, {String? id, Map<String, dynamic>? data}) {
    final db = Provider.of<FirestoreService>(context, listen: false);
    final team = TextEditingController(text: data?['team']?.toString() ?? '');
    final nums = {
      for (final (key, _) in _numbers) key: TextEditingController(text: '${data?[key] ?? 0}'),
    };

    showFormDialog(
      context: context,
      title: id == null ? 'Add team' : 'Update ${data?['team']}',
      submitLabel: id == null ? 'Add team' : 'Save',
      fields: (setState) => [
        TextFormField(
          controller: team,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Team name', prefixIcon: Icon(Icons.shield_outlined)),
          validator: (v) => requiredField(v, 'a team name'),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 12,
          children: [
            for (final (key, label) in _numbers)
              SizedBox(
                width: 120,
                child: TextFormField(
                  controller: nums[key],
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(labelText: label),
                  validator: (v) => requiredField(v, 'a number'),
                ),
              ),
          ],
        ),
        const Text('Matches played, goal difference and points are worked out for you.',
            style: TextStyle(color: Palette.muted, fontSize: 13)),
        if (id != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Palette.red),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Remove team from table'),
              onPressed: () async {
                if (await confirmDelete(context,
                    title: 'Remove ${data?['team']}?', message: 'The team and its record leave the table.')) {
                  await db.deleteTeam(id);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ),
      ],
      onSubmit: () async {
        int n(String k) => int.parse(nums[k]!.text);
        final w = n('w'), d = n('d'), l = n('l'), gf = n('gf'), ga = n('ga');
        await db.saveTeam(id, {
          'team': team.text.trim(),
          'mp': w + d + l,
          'w': w,
          'd': d,
          'l': l,
          'gf': gf,
          'ga': ga,
          'gd': gf - ga,
          'points': w * 3 + d,
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final db = Provider.of<FirestoreService>(context, listen: false);
    final online = Provider.of<ConnectivityService>(context).isOnline;
    final canEdit = auth.isAdmin && online;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.club(),
      builder: (context, clubSnap) {
        final clubName = (clubSnap.data?.data()?['name'] ?? '').toString().toLowerCase();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: 'League table',
              subtitle: canEdit ? 'Tap a team to update its record.' : 'Three points for a win, one for a draw.',
              action: canEdit
                  ? FilledButton.icon(
                      onPressed: () => _openEditor(context),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add team'),
                    )
                  : null,
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: db.standings(),
                builder: (context, snap) {
                  if (snap.hasError) return ErrorState(error: snap.error!, what: 'the table');
                  if (!snap.hasData) return const Loading();
                  final docs = snap.data!.docs.toList()..sort((a, b) => compareStandings(a.data(), b.data()));
                  if (docs.isEmpty) {
                    return EmptyState(
                      icon: Icons.leaderboard_outlined,
                      title: 'The table is empty',
                      message: canEdit
                          ? 'Add the teams in your league to start the table.'
                          : 'The table appears once the club adds the league\'s teams.',
                      action: canEdit
                          ? FilledButton(onPressed: () => _openEditor(context), child: const Text('Add team'))
                          : null,
                    );
                  }
                  return SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
                    child: Panel(
                      padding: EdgeInsets.zero,
                      child: LayoutBuilder(builder: (context, c) {
                        return _Table(
                          rows: docs,
                          clubName: clubName,
                          compact: c.maxWidth < 560,
                          onTap: canEdit ? (d) => _openEditor(context, id: d.id, data: d.data()) : null,
                        );
                      }),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Table extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> rows;
  final String clubName;
  final void Function(QueryDocumentSnapshot<Map<String, dynamic>>)? onTap;

  final bool compact;

  const _Table({required this.rows, required this.clubName, required this.compact, this.onTap});

  // Phones drop goals for/against so points always stay on screen.
  List<String> get _cols => compact ? ['MP', 'W', 'D', 'L', 'GD'] : ['MP', 'W', 'D', 'L', 'GF', 'GA', 'GD'];
  List<String> get _keys => compact ? ['mp', 'w', 'd', 'l', 'gd'] : ['mp', 'w', 'd', 'l', 'gf', 'ga', 'gd'];
  double get _colW => compact ? 32 : 44;

  @override
  Widget build(BuildContext context) {
    const head = TextStyle(color: Palette.muted, fontSize: 13, fontWeight: FontWeight.w600);
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(compact ? 16 : 20, 14, compact ? 14 : 20, 10),
          child: Row(
            children: [
              SizedBox(width: compact ? 30 : 36, child: const Text('Pos', style: head)),
              const Expanded(child: Text('Team', style: head)),
              for (final c in _cols) SizedBox(width: _colW, child: Text(c, style: head, textAlign: TextAlign.center)),
              SizedBox(width: compact ? 40 : 56, child: const Text('Pts', style: head, textAlign: TextAlign.right)),
            ],
          ),
        ),
        const Divider(height: 1),
        for (var i = 0; i < rows.length; i++) _row(rows[i], i),
      ],
    );
  }

  Widget _row(QueryDocumentSnapshot<Map<String, dynamic>> doc, int i) {
    final d = doc.data();
    final team = (d['team'] ?? '').toString();
    final ours = team.toLowerCase() == clubName && clubName.isNotEmpty;
    final leader = i == 0;
    final gd = (d['gd'] as num?)?.toInt() ?? 0;

    return Material(
      color: ours ? const Color(0x221B5FD1) : Colors.transparent,
      child: InkWell(
        onTap: onTap == null ? null : () => onTap!(doc),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: leader ? Palette.gold : Colors.transparent, width: 4),
              bottom: i == rows.length - 1 ? BorderSide.none : const BorderSide(color: Palette.line),
            ),
          ),
          padding: EdgeInsets.fromLTRB(compact ? 12 : 16, 14, compact ? 14 : 20, 14),
          child: Row(
            children: [
              SizedBox(width: compact ? 30 : 36, child: Text('${i + 1}', style: display(20, color: Palette.muted))),
              Expanded(
                child: Text(team,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: ours ? FontWeight.w700 : FontWeight.w500)),
              ),
              for (final k in _keys)
                SizedBox(
                  width: _colW,
                  child: Text(
                    k == 'gd' && gd > 0 ? '+$gd' : '${d[k] ?? 0}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: k == 'gd'
                          ? (gd > 0
                              ? Palette.pitch
                              : gd < 0
                                  ? Palette.red
                                  : Palette.muted)
                          : Palette.night,
                    ),
                  ),
                ),
              SizedBox(
                  width: compact ? 40 : 56,
                  child: Text('${d['points'] ?? 0}', textAlign: TextAlign.right, style: display(22))),
            ],
          ),
        ),
      ),
    );
  }
}
