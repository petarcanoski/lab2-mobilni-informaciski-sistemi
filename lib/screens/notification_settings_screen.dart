import 'package:material_ui/material_ui.dart';

import '../services/notification_service.dart';
import '../services/push_notification_service.dart';
import '../widgets/push_status_card.dart';

/// Settings for the daily "recipe of the day" reminder.
class NotificationSettingsScreen extends StatefulWidget {
  final NotificationService notifications;
  final PushNotificationService push;

  const NotificationSettingsScreen({
    super.key,
    required this.notifications,
    required this.push,
  });

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  NotificationService get _notifications => widget.notifications;

  late bool _enabled = _notifications.reminderEnabled;
  late TimeOfDay _time = _notifications.reminderTime;
  bool _exactAllowed = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refreshExact();
  }

  Future<void> _refreshExact() async {
    final exact = await _notifications.canScheduleExact();
    if (mounted) setState(() => _exactAllowed = exact);
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Runs [action] while showing a progress bar and blocking other taps.
  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleReminder(bool enable) => _run(() async {
    if (enable && !await _notifications.requestPermission()) {
      _showMessage(
        'Известувањата не се дозволени. '
        'Дозволете ги во поставките на телефонот.',
      );
      return;
    }
    await _notifications.setDailyReminder(enabled: enable, time: _time);
    if (!mounted) return;
    setState(() => _enabled = enable);
    _showMessage(
      enable
          ? 'Потсетникот е вклучен: секој ден во ${formatTimeOfDay(_time)}.'
          : 'Дневниот потсетник е исклучен.',
    );
  });

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Време за потсетникот',
      cancelText: 'Откажи',
      confirmText: 'Потврди',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;

    await _run(() async {
      await _notifications.setDailyReminder(enabled: _enabled, time: picked);
      if (!mounted) return;
      setState(() => _time = picked);
      _showMessage(
        _enabled
            ? 'Потсетникот ќе пристигнува секој ден во '
                  '${formatTimeOfDay(picked)}.'
            : 'Времето е зачувано. Вклучете го потсетникот.',
      );
    });
  }

  Future<void> _allowExact() => _run(() async {
    await _notifications.requestExactAlarms();
    await _refreshExact();
  });

  Future<void> _sendTest() => _run(() async {
    if (!await _notifications.requestPermission()) {
      _showMessage('Известувањата не се дозволени.');
      return;
    }
    await _notifications.showNow(
      title: LocalNotificationService.reminderTitle,
      body: LocalNotificationService.reminderBody,
    );
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final supported = _notifications.isSupported;
    final canEdit = supported && !_busy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Известувања'),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Card(
              elevation: 0,
              color: colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.restaurant_menu,
                      color: colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Секој ден во избраното време ќе добиете потсетник '
                        'да го погледнете случајниот рецепт на денот. '
                        'Со допир на известувањето се отвора рецептот.',
                        style: TextStyle(color: colorScheme.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!supported)
            const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Известувањата се достапни само на Android.'),
            ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('Дневен потсетник'),
            subtitle: Text(
              _enabled
                  ? 'Вклучен – секој ден во ${formatTimeOfDay(_time)}'
                  : 'Исклучен',
            ),
            value: _enabled,
            onChanged: canEdit ? _toggleReminder : null,
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Време на потсетникот'),
            subtitle: const Text('Допрете за да го промените'),
            enabled: canEdit,
            onTap: _pickTime,
            trailing: Text(
              formatTimeOfDay(_time),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: canEdit ? colorScheme.primary : colorScheme.outline,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (supported && _enabled && !_exactAllowed)
            ListTile(
              leading: Icon(Icons.alarm, color: colorScheme.tertiary),
              title: const Text('Дозволи точно време'),
              subtitle: const Text(
                'Без оваа дозвола Android може да го одложи потсетникот '
                'неколку минути. Допрете за да ја дозволите '
                '(„Аларми и потсетници“).',
              ),
              enabled: canEdit,
              onTap: _allowExact,
            ),
          const Divider(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: canEdit ? _sendTest : null,
              icon: const Icon(Icons.send_outlined),
              label: const Text('Испрати тест известување'),
            ),
          ),
          const SizedBox(height: 16),
          PushStatusCard(push: widget.push),
        ],
      ),
    );
  }
}
