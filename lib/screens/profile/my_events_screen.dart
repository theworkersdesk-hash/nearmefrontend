import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/theme.dart';
import '../../models/event_model.dart';
import '../../providers/event_provider.dart';
import '../../providers/providers.dart';
import '../../services/api_exception.dart';
import '../events/event_detail_screen.dart';

/// Events the signed-in user has posted, split into upcoming and past, with
/// host actions (edit, cancel) on each.
class MyEventsScreen extends ConsumerStatefulWidget {
  const MyEventsScreen({super.key});

  @override
  ConsumerState<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends ConsumerState<MyEventsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'My Events',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.subtleText,
          indicatorColor: AppColors.primary,
          labelStyle: const TextStyle(
              fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
          tabs: const [Tab(text: 'Upcoming'), Tab(text: 'Past')],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [
          _MyEventsList(status: 'upcoming'),
          _MyEventsList(status: 'past'),
        ],
      ),
    );
  }
}

class _MyEventsList extends ConsumerWidget {
  const _MyEventsList({required this.status});
  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myEventsProvider(status));

    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, __) => _Message(
        icon: Icons.error_outline,
        text: e is ApiException ? e.message : "Couldn't load your events.",
        action: 'Retry',
        onAction: () => ref.invalidate(myEventsProvider(status)),
      ),
      data: (page) {
        if (page.events.isEmpty) {
          return _Message(
            icon: Icons.event_busy_outlined,
            text: status == 'upcoming'
                ? "You haven't posted any upcoming events."
                : 'No past events yet.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(myEventsProvider(status)),
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: page.events.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _MyEventCard(
              event: page.events[i],
              isPast: status == 'past',
              onChanged: () {
                ref.invalidate(myEventsProvider('upcoming'));
                ref.invalidate(myEventsProvider('past'));
                ref.invalidate(eventQuotaProvider);
                ref.invalidate(eventStatsProvider);
                ref.invalidate(joinedEventsProvider('upcoming'));
              },
            ),
          ),
        );
      },
    );
  }
}

class _MyEventCard extends ConsumerWidget {
  const _MyEventCard({
    required this.event,
    required this.isPast,
    required this.onChanged,
  });

  final EventModel event;
  final bool isPast;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cancelled = !event.isActive;

    return Opacity(
      opacity: cancelled ? 0.6 : 1,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    event.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                      decoration: cancelled ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                if (!isPast && !cancelled)
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, color: AppColors.subtleText),
                    onSelected: (v) {
                      if (v == 'edit') _edit(context, ref);
                      if (v == 'cancel') _cancel(context, ref);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'cancel', child: Text('Cancel event')),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pill(label: event.category),
                _Pill(label: event.isPaid ? '₹${event.price}' : 'Free'),
                if (cancelled) const _Pill(label: 'Cancelled', danger: true),
              ],
            ),
            const SizedBox(height: 12),
            _MetaRow(icon: Icons.calendar_today_outlined, text: _fmtDate(event.eventDate)),
            const SizedBox(height: 6),
            _MetaRow(
              icon: Icons.people_outline,
              text: event.maxParticipants != null
                  ? '${event.participantCount} / ${event.maxParticipants} joined'
                  : '${event.participantCount} joined',
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => EventDetailScreen(eventId: event.id),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  'View details',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditEventSheet(event: event),
    );
    if (saved == true) onChanged();
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel this event?'),
        content: Text(
          event.participantCount > 1
              ? '${event.participantCount} people have joined. They will no longer see it.'
              : 'It will stop appearing in the feed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel event',
                style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await ref.read(eventServiceProvider).remove(event.id);
      onChanged();
      messenger.showSnackBar(const SnackBar(content: Text('Event cancelled')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  static String _fmtDate(DateTime d) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    final l = d.toLocal();
    final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
    final m = l.minute.toString().padLeft(2, '0');
    return '${l.day} ${months[l.month - 1]} ${l.year}, $h:$m ${l.hour < 12 ? 'AM' : 'PM'}';
  }
}

/// Edits the fields the backend's updateEventSchema accepts.
class _EditEventSheet extends ConsumerStatefulWidget {
  const _EditEventSheet({required this.event});
  final EventModel event;

  @override
  ConsumerState<_EditEventSheet> createState() => _EditEventSheetState();
}

class _EditEventSheetState extends ConsumerState<_EditEventSheet> {
  late final _title = TextEditingController(text: widget.event.title);
  late final _description =
      TextEditingController(text: widget.event.description);
  late final _tickets = TextEditingController(
      text: widget.event.maxParticipants?.toString() ?? '');
  late DateTime _date = widget.event.eventDate;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _tickets.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit event',
                style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface),
              ),
              const SizedBox(height: 16),
              const _Label('Title'),
              TextField(controller: _title, maxLength: 30),
              const SizedBox(height: 8),
              const _Label('Description'),
              TextField(
                  controller: _description, maxLines: 3, maxLength: 150),
              const SizedBox(height: 8),
              const _Label('Tickets'),
              TextField(
                  controller: _tickets, keyboardType: TextInputType.number),
              const SizedBox(height: 16),
              const _Label('Date & time'),
              InkWell(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 18, color: AppColors.subtleText),
                      const SizedBox(width: 10),
                      Text(
                        _MyEventCard._fmtDate(_date),
                        style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            color: AppColors.onSurface),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Save changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (time == null) return;
    setState(() => _date =
        DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);

    // Send only what changed — the backend rejects an empty update body.
    final body = <String, dynamic>{};
    if (_title.text.trim() != widget.event.title) {
      body['title'] = _title.text.trim();
    }
    if (_description.text.trim() != widget.event.description) {
      body['description'] = _description.text.trim();
    }
    final tickets = int.tryParse(_tickets.text.trim());
    if (tickets != null && tickets != widget.event.maxParticipants) {
      body['maxParticipants'] = tickets;
    }
    if (!_date.isAtSameMomentAs(widget.event.eventDate)) {
      body['eventDate'] = _date.toUtc().toIso8601String();
    }

    if (body.isEmpty) {
      navigator.pop(false);
      return;
    }

    try {
      await ref.read(eventServiceProvider).update(widget.event.id, body);
      navigator.pop(true);
      messenger.showSnackBar(const SnackBar(content: Text('Event updated')));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.onSurface),
        ),
      );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.danger = false});
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: danger ? const Color(0xFFFEE2E2) : AppColors.tertiary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: danger ? const Color(0xFFEF4444) : AppColors.primary,
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.subtleText),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
                fontFamily: 'Inter', fontSize: 13, color: AppColors.subtleText),
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.text,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 44, color: AppColors.mutedText),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'Inter', fontSize: 14, color: AppColors.mutedText),
            ),
            if (action != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onAction, child: Text(action!)),
            ],
          ],
        ),
      ),
    );
  }
}
