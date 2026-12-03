import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import 'common.dart';

/// A page listing people from one collection (players or officials).
class PeoplePage extends StatefulWidget {
  final String collection; // 'players' or 'officials'
  final String title;
  final String subtitle;
  final String noun; // 'player' or 'official'
  final String field; // 'position' or 'role'
  final String fieldLabel; // 'Position' or 'Role'
  final List<String> fieldOptions; // fixed choices; empty means free text
  final IconData icon;

  const PeoplePage({
    super.key,
    required this.collection,
    required this.title,
    required this.subtitle,
    required this.noun,
    required this.field,
    required this.fieldLabel,
    required this.icon,
    this.fieldOptions = const [],
  });

  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  bool? _registered;

  @override
  void initState() {
    super.initState();
    _checkRegistered();
  }

  Future<void> _checkRegistered() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    final db = Provider.of<FirestoreService>(context, listen: false);
    try {
      final r = await db.isRegistered(widget.collection, auth.currentUser!.email!);
      if (mounted) setState(() => _registered = r);
    } catch (_) {
      // Leave the button hidden if we can't tell.
    }
  }

  void _openForm({required bool forSomeoneElse}) {
    final auth = Provider.of<AuthService>(context, listen: false);
    final db = Provider.of<FirestoreService>(context, listen: false);
    final name = TextEditingController();
    final phone = TextEditingController();
    final email = TextEditingController(text: forSomeoneElse ? '' : auth.currentUser!.email);
    final fieldText = TextEditingController();
    String? choice = widget.fieldOptions.isEmpty ? null : widget.fieldOptions.first;

    showFormDialog(
      context: context,
      title: forSomeoneElse ? 'Add ${widget.noun}' : 'Register as ${widget.noun}',
      submitLabel: forSomeoneElse ? 'Add ${widget.noun}' : 'Register',
      fields: (setState) => [
        TextFormField(
          controller: name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
          validator: (v) => requiredField(v, 'a name'),
        ),
        if (widget.fieldOptions.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: choice,
            decoration: InputDecoration(labelText: widget.fieldLabel, prefixIcon: Icon(widget.icon)),
            items: [for (final o in widget.fieldOptions) DropdownMenuItem(value: o, child: Text(o))],
            onChanged: (v) => setState(() => choice = v),
          )
        else
          TextFormField(
            controller: fieldText,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: widget.fieldLabel, prefixIcon: Icon(widget.icon)),
            validator: (v) => requiredField(v, 'a ${widget.fieldLabel.toLowerCase()}'),
          ),
        TextFormField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Phone (optional)', prefixIcon: Icon(Icons.phone_outlined)),
        ),
        TextFormField(
          controller: email,
          enabled: forSomeoneElse,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
          validator: (v) => requiredField(v, 'an email'),
        ),
      ],
      onSubmit: () async {
        await db.addPerson(widget.collection, {
          'name': name.text.trim(),
          widget.field: widget.fieldOptions.isEmpty ? fieldText.text.trim() : choice,
          'phone': phone.text.trim(),
          'email': email.text.trim(),
        });
        if (!forSomeoneElse && mounted) setState(() => _registered = true);
        if (mounted) {
          showMessage(
              context, forSomeoneElse ? '${name.text.trim()} added.' : 'You\'re registered as a ${widget.noun}.');
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final db = Provider.of<FirestoreService>(context, listen: false);
    final online = Provider.of<ConnectivityService>(context).isOnline;

    Widget? action;
    if (online && auth.isAdmin) {
      action = FilledButton.icon(
        onPressed: () => _openForm(forSomeoneElse: true),
        icon: const Icon(Icons.person_add_alt, size: 18),
        label: Text('Add ${widget.noun}'),
      );
    } else if (online && _registered == false) {
      action = FilledButton.icon(
        onPressed: () => _openForm(forSomeoneElse: false),
        icon: const Icon(Icons.how_to_reg_outlined, size: 18),
        label: const Text('Register'),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.people(widget.collection),
      builder: (context, snap) {
        Widget body;
        if (snap.hasError) {
          body = ErrorState(error: snap.error!, what: widget.title.toLowerCase());
        } else if (!snap.hasData) {
          body = const Loading();
        } else if (snap.data!.docs.isEmpty) {
          body = EmptyState(
            icon: widget.icon,
            title: 'No ${widget.noun}s yet',
            message: 'When ${widget.noun}s register, they appear here.',
          );
        } else {
          body = _grouped(snap.data!.docs, auth.isAdmin && online, db);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: widget.title,
              subtitle: snap.hasData ? '${snap.data!.docs.length} ${widget.subtitle}' : widget.subtitle,
              action: action,
            ),
            Expanded(child: body),
          ],
        );
      },
    );
  }

  Widget _grouped(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, bool canDelete, FirestoreService db) {
    // Group by the label field, in the order of fieldOptions when given.
    final groups = <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
    for (final d in docs) {
      groups.putIfAbsent((d.data()[widget.field] ?? 'Other').toString(), () => []).add(d);
    }
    final order = [
      ...widget.fieldOptions.where(groups.containsKey),
      ...groups.keys.where((k) => !widget.fieldOptions.contains(k)),
    ];
    final grouped = widget.fieldOptions.isNotEmpty;

    return LayoutBuilder(builder: (context, c) {
      final cols = (c.maxWidth / 340).floor().clamp(1, 4);
      return ListView(
        padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
        children: [
          for (final key in grouped ? order : [''])
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (grouped)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text('${key}s', style: display(22, color: Palette.muted, weight: FontWeight.w600)),
                    ),
                  // Rows of cards that size to their content (no fixed height to overflow).
                  _CardRows(
                    columns: cols,
                    children: [
                      for (final d in grouped ? groups[key]! : docs)
                        _PersonCard(
                          data: d.data(),
                          field: widget.field,
                          showTag: !grouped,
                          onDelete: canDelete
                              ? () async {
                                  final n = d.data()['name'] ?? 'this person';
                                  if (await confirmDelete(context,
                                      title: 'Remove $n?',
                                      message: 'They will no longer be listed as a ${widget.noun}.')) {
                                    await db.deletePerson(widget.collection, d.id);
                                  }
                                }
                              : null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    });
  }
}

class _PersonCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String field;
  final bool showTag;
  final VoidCallback? onDelete;

  const _PersonCard({required this.data, required this.field, required this.showTag, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final name = (data['name'] ?? '').toString();
    final phone = (data['phone'] ?? '').toString();
    final email = (data['email'] ?? '').toString();
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          InitialsAvatar(name: name, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(21)),
                const SizedBox(height: 4),
                if (showTag && data[field] != null) ...[Tag(data[field].toString()), const SizedBox(height: 4)],
                if (phone.isNotEmpty)
                  _Link(icon: Icons.phone_outlined, text: phone, url: 'tel:${phone.replaceAll(' ', '')}'),
                if (email.isNotEmpty && !showTag) _Link(icon: Icons.mail_outline, text: email, url: 'mailto:$email'),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.delete_outline, color: Palette.muted),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  final IconData icon;
  final String text;
  final String url;
  const _Link({required this.icon, required this.text, required this.url});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => launchUrl(Uri.parse(url)),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Palette.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Palette.muted, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}

/// Lays cards out in rows of [columns], each row as tall as its tallest card.
class _CardRows extends StatelessWidget {
  final int columns;
  final List<Widget> children;
  const _CardRows({required this.columns, required this.children});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final row = children.sublist(i, (i + columns).clamp(0, children.length));
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) const SizedBox(width: 12),
                Expanded(child: j < row.length ? row[j] : const SizedBox()),
              ],
            ],
          ),
        ),
      ));
    }
    return Column(children: rows);
  }
}
