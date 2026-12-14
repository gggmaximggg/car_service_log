import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/media_state.dart';

class PhotoPicker extends StatelessWidget {
  const PhotoPicker(this.label, this.onPicked, {super.key});
  final String label;
  final ValueChanged<String> onPicked;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<MediaState?>();
    if (state == null) return const SizedBox.shrink();
    return OutlinedButton.icon(
      icon: const Icon(Icons.add_photo_alternate_outlined),
      label: Text(state.busy ? 'Завантаження…' : label),
      onPressed: state.busy
          ? null
          : () async {
              final url = await state.pick();
              if (!context.mounted) return;
              if (url != null) {
                onPicked(url);
              } else if (state.error != null) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(state.error!)));
              }
            },
    );
  }
}

class JournalPhoto extends StatelessWidget {
  const JournalPhoto(this.url, {super.key, this.remove});
  final String url;
  final VoidCallback? remove;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Center(
        child: InkWell(
          onTap: () => showDialog<void>(
            context: context,
            builder: (ctx) => Dialog.fullscreen(
              child: Scaffold(
                appBar: AppBar(title: const Text('Перегляд фото')),
                body: Center(
                  child: InteractiveViewer(maxScale: 6, child: image()),
                ),
              ),
            ),
          ),
          child: SizedBox(height: 150, child: image()),
        ),
      ),
      if (remove != null)
        Positioned(
          right: 4,
          top: 4,
          child: IconButton.filledTonal(
            onPressed: remove,
            tooltip: 'Відкріпити',
            icon: const Icon(Icons.close),
          ),
        ),
    ],
  );
  Widget image() => PrivatePhoto(url);
}

class PrivatePhoto extends StatefulWidget {
  const PrivatePhoto(this.url, {super.key, this.fit = BoxFit.contain});
  final String url;
  final BoxFit fit;
  @override
  State<PrivatePhoto> createState() => _PrivatePhotoState();
}

class _PrivatePhotoState extends State<PrivatePhoto> {
  Future<Uint8List>? bytes;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    load();
  }

  @override
  void didUpdateWidget(PrivatePhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) load();
  }

  void load() {
    final repo = context.read<MediaState?>()?.repository;
    bytes = repo is CloudMedia ? repo.download(widget.url) : null;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: bytes,
    builder: (context, s) {
      if (s.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator());
      }
      const error = Center(child: Icon(Icons.broken_image_outlined));
      if (!s.hasData) return error;
      return Image.memory(
        s.data!,
        fit: widget.fit,
        errorBuilder: (_, e, t) => error,
      );
    },
  );
}
