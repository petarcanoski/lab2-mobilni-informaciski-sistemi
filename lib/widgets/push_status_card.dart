import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/push_notification_service.dart';

/// Shows whether Firebase Cloud Messaging is set up, the topic subscription and
/// this device's FCM token (with a copy button, for test messages).
class PushStatusCard extends StatelessWidget {
  final PushNotificationService push;

  const PushStatusCard({super.key, required this.push});

  Future<void> _copyToken(BuildContext context, String token) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: token));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('FCM токенот е копиран.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: push,
      builder: (context, _) {
        final token = push.token;

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          elevation: 0,
          color: colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.cloud_outlined, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    // Flexible: wraps instead of overflowing on narrow
                    // screens or with a large system font.
                    Flexible(
                      child: Text(
                        'Firebase Cloud Messaging',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (!push.isAvailable)
                  const Text(
                    'Push известувањата не се достапни на овој уред '
                    '(Firebase е поврзан само на Android).',
                  )
                else ...[
                  Text(
                    'Известувања испратени од Firebase конзолата исто така '
                    'го отвораат рецептот на денот.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  _StatusRow(
                    ok: push.isSubscribedToTopic,
                    text: push.isSubscribedToTopic
                        ? 'Претплатен на темата '
                              '„${PushNotificationService.topic}“'
                        : 'Се претплатува на темата '
                              '„${PushNotificationService.topic}“...',
                  ),
                  const SizedBox(height: 4),
                  _StatusRow(
                    ok: token != null,
                    text: token != null
                        ? 'FCM токенот е добиен'
                        : 'Се чека FCM токен...',
                  ),
                  if (token != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SelectableText(
                        token,
                        maxLines: 3,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _copyToken(context, token),
                        icon: const Icon(Icons.copy, size: 18),
                        label: const Text('Копирај токен'),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusRow extends StatelessWidget {
  final bool ok;
  final String text;

  const _StatusRow({required this.ok, required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          ok ? Icons.check_circle : Icons.hourglass_empty,
          size: 18,
          color: ok ? Colors.green : colorScheme.outline,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}
