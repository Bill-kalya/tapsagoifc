import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/firestore_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  void _openForm(BuildContext context) {
    final db = Provider.of<FirestoreService>(context, listen: false);
    final url = TextEditingController();
    final caption = TextEditingController();
    showFormDialog(
      context: context,
      title: 'Add photo',
      submitLabel: 'Add photo',
      fields: (setState) => [
        TextFormField(
          controller: url,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Image link (https://…)', prefixIcon: Icon(Icons.link)),
          validator: (v) {
            final uri = Uri.tryParse(v?.trim() ?? '');
            return (uri == null || !uri.isScheme('https')) ? 'Paste a link that starts with https://' : null;
          },
        ),
        TextFormField(
          controller: caption,
          decoration: const InputDecoration(labelText: 'Caption', prefixIcon: Icon(Icons.short_text)),
          validator: (v) => requiredField(v, 'a caption'),
        ),
      ],
      onSubmit: () async {
        await db.addPhoto(url.text.trim(), caption.text.trim());
        if (context.mounted) showMessage(context, 'Photo added.');
      },
    );
  }

  void _view(BuildContext context, Map<String, dynamic> photo) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.chrome),
              child: CachedNetworkImage(imageUrl: photo['url'], fit: BoxFit.contain),
            ),
            const SizedBox(height: 12),
            Text(photo['caption'] ?? '', style: display(22, color: Colors.white)),
          ],
        ),
      ),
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
          title: 'Gallery',
          subtitle: 'Matchdays, training and club moments.',
          action: canEdit
              ? FilledButton.icon(
                  onPressed: () => _openForm(context),
                  icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                  label: const Text('Add photo'),
                )
              : null,
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.gallery(),
            builder: (context, snap) {
              if (snap.hasError) return ErrorState(error: snap.error!, what: 'the gallery');
              if (!snap.hasData) return const Loading();
              final docs = snap.data!.docs;
              if (docs.isEmpty) {
                return EmptyState(
                  icon: Icons.photo_library_outlined,
                  title: 'No photos yet',
                  message: canEdit
                      ? 'Add the first photo from a matchday or training.'
                      : 'Photos appear here once the club adds them.',
                  action: canEdit
                      ? FilledButton(onPressed: () => _openForm(context), child: const Text('Add photo'))
                      : null,
                );
              }
              return LayoutBuilder(builder: (context, c) {
                final cols = (c.maxWidth / 260).floor().clamp(2, 5);
                return GridView.builder(
                  padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 4 / 3,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i];
                    final photo = d.data();
                    return _Photo(
                      photo: photo,
                      onOpen: () => _view(context, photo),
                      onDelete: canEdit
                          ? () async {
                              if (await confirmDelete(context,
                                  title: 'Delete photo?',
                                  message: '"${photo['caption']}" will be removed from the gallery.')) {
                                await db.deletePhoto(d.id);
                              }
                            }
                          : null,
                    );
                  },
                );
              });
            },
          ),
        ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  final Map<String, dynamic> photo;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;

  const _Photo({required this.photo, required this.onOpen, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(Radii.panel), boxShadow: glassShadow()),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.panel),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: photo['url'] ?? '',
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(color: Palette.line),
              errorWidget: (_, __, ___) => Container(
                color: Palette.line,
                child: const Icon(Icons.broken_image_outlined, color: Palette.muted),
              ),
            ),
            // Caption on a soft scrim so it reads over any photo.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 28, 12, 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Palette.night.withValues(alpha: 0.8)],
                  ),
                ),
                child: Text(photo['caption'] ?? '',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: display(18, color: Colors.white)),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(onTap: onOpen),
            ),
            if (onDelete != null)
              Positioned(
                top: 6,
                right: 6,
                child: IconButton.filledTonal(
                  tooltip: 'Delete photo',
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.9)),
                  icon: const Icon(Icons.delete_outline, size: 18, color: Palette.red),
                  onPressed: onDelete,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
