import 'package:material_ui/material_ui.dart';

/// A network image with a loading indicator and a fallback icon on error.
class NetworkThumbnail extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;

  const NetworkThumbnail({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget placeholder(Widget child) => Container(
      width: width,
      height: height,
      color: colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: child,
    );

    if (url.isEmpty) {
      return placeholder(
        Icon(Icons.restaurant, color: colorScheme.onSurfaceVariant),
      );
    }

    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return placeholder(
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => placeholder(
        Icon(Icons.broken_image_outlined, color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}
