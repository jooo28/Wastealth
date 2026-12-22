import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// The existing public listing-photo provider. Identity proofs must never use it.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto({super.key, required this.url, this.size = 56, this.fit = BoxFit.cover,
    this.placeholder = Icons.inventory_2_outlined});
  final Object? url;
  final double size;
  final BoxFit fit;
  final IconData placeholder;

  static bool isPublicUrl(Object? value) {
    if (value is! String || value.length > 1000) return false;
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host == 'res.cloudinary.com' &&
        uri.userInfo.isEmpty && !uri.hasPort && uri.path.isNotEmpty;
  }

  static int decodeWidth(double logicalWidth, double devicePixelRatio) {
    final pixels = logicalWidth * devicePixelRatio;
    if (!pixels.isFinite || pixels <= 0) return 256;
    return pixels.ceil().clamp(64, 1200).toInt();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget fallback(IconData icon) => ColoredBox(color: scheme.surfaceContainerHighest,
      child: Center(child: Icon(icon, color: scheme.onSurfaceVariant, size: size <= 64 ? 24 : 36)));
    return SizedBox(width: size, height: size, child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: isPublicUrl(url) ? Image.network(url as String, fit: fit,
        cacheWidth: kIsWeb ? null : decodeWidth(size, MediaQuery.devicePixelRatioOf(context)),
        errorBuilder: (_, _, _) => fallback(Icons.broken_image_outlined),
        loadingBuilder: (_, child, progress) => progress == null ? child : fallback(placeholder),
      ) : fallback(placeholder),
    ));
  }
}

/// Preview stays local until Publish. Cancel/remove never uploads anything.
class SelectedItemPhoto extends StatefulWidget {
  const SelectedItemPhoto({super.key, required this.photo, required this.onRemove});
  final XFile photo;
  final VoidCallback? onRemove;
  @override
  State<SelectedItemPhoto> createState() => _SelectedItemPhotoState();
}
class _SelectedItemPhotoState extends State<SelectedItemPhoto> {
  late Future<Uint8List> _bytes = _load();
  Future<Uint8List> _load() async {
    if (await widget.photo.length() > 8 * 1024 * 1024) {
      throw StateError('Photo exceeds 8 MB');
    }
    return widget.photo.readAsBytes();
  }
  @override
  void didUpdateWidget(covariant SelectedItemPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo != widget.photo) {
      _bytes = _load();
    }
  }
  @override
  Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    final scheme = Theme.of(context).colorScheme;
    Widget unavailable() => Center(child: Text(bn ? 'ছবি দেখা যাচ্ছে না। অন্য ছবি নির্বাচন করুন।' : 'Preview unavailable. Select another image.', textAlign: TextAlign.center));
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
      SizedBox(height: 140, width: double.infinity, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: ColoredBox(color: scheme.surfaceContainerHighest, child: FutureBuilder<Uint8List>(key: ValueKey(widget.photo), future: _bytes, builder: (context, snapshot) {
        if (snapshot.hasError) return unavailable();
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        return Image.memory(snapshot.data!, fit: BoxFit.contain, cacheWidth: kIsWeb ? null : ItemPhoto.decodeWidth(MediaQuery.sizeOf(context).width, MediaQuery.devicePixelRatioOf(context)), errorBuilder: (_, _, _) => unavailable());
      })))),
      TextButton.icon(onPressed: widget.onRemove, icon: const Icon(Icons.close), label: Text(bn ? 'ছবি সরান' : 'Remove photo')),
    ])));
  }
}

/// Explicitly opened public listing image. Never used for verification proof.
class PublicPhotoViewer extends StatefulWidget {
  const PublicPhotoViewer({super.key, required this.url});
  final String url;
  @override State<PublicPhotoViewer> createState() => _PublicPhotoViewerState();
}
class _PublicPhotoViewerState extends State<PublicPhotoViewer> {
  final _transform = TransformationController();
  @override void dispose() { _transform.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    Widget unavailable() => Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(bn ? 'ছবি দেখা যাচ্ছে না।' : 'Photo unavailable.', textAlign: TextAlign.center)));
    return Scaffold(
      appBar: AppBar(title: Text(bn ? 'পণ্যের ছবি' : 'Item photo', maxLines: 2), toolbarHeight: MediaQuery.textScalerOf(context).scale(16) > 20 ? 80 : 56, actions: [IconButton(tooltip: bn ? 'জুম রিসেট' : 'Reset zoom', onPressed: () => _transform.value = Matrix4.identity(), icon: const Icon(Icons.zoom_out_map))]),
      body: SafeArea(child: ItemPhoto.isPublicUrl(widget.url) ? InteractiveViewer(
        transformationController: _transform, minScale: 1, maxScale: 4,
        child: Center(child: Image.network(widget.url, fit: BoxFit.contain,
          cacheWidth: kIsWeb ? null : 1200,
          loadingBuilder: (_, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator()),
          errorBuilder: (_, _, _) => unavailable(),
        )),
      ) : unavailable()),
    );
  }
}
