import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a recipe's YouTube video in the YouTube app or the browser.
class YoutubeButton extends StatelessWidget {
  final String url;

  const YoutubeButton({super.key, required this.url});

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(url);

    var opened = false;
    if (uri != null) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        opened = false;
      }
    }

    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(content: Text('YouTube линкот не може да се отвори.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () => _open(context),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFD32F2F),
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
      ),
      icon: const Icon(Icons.play_circle_fill),
      label: const Text('Погледни го видеото на YouTube'),
    );
  }
}
