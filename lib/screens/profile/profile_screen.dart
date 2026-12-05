import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/theme.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../widgets/common/avatar_uploader.dart';
import '../../widgets/events/premium_plans_sheet.dart';
import '../events/create_event_screen.dart';
import '../events/event_detail_screen.dart';
import '../support/help_support_screen.dart';
import 'blocked_users_screen.dart';
import 'edit_profile_screen.dart';
import 'my_events_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    if (user == null) return const SizedBox.shrink();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 20, color: AppColors.primary),
                const Spacer(),
                const Text(
                  'Gather',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _confirmLogout(context, ref),
                  child: const Icon(Icons.settings_outlined, size: 22, color: AppColors.onSurface),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF3EEFF), AppColors.background],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const AvatarUploader(radius: 46),
                  const SizedBox(height: 14),
                  Text(
                    '${user.fullName ?? 'You'}${user.age != null ? ', ${user.age}' : ''}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  if (user.bio != null && user.bio!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      user.bio!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: AppColors.subtleText,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: 180,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.onSurface,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('Edit Profile'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _StatsRow(),
            const SizedBox(height: 24),
            Row(
              children: [
                const Text('😊', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                const Text(
                  'My Interests',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (user.interests.isEmpty)
              const Text(
                'Add interests from Edit Profile',
                style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.mutedText),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final interest in user.interests)
                    _InterestChip(label: interest),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '+ Add',
                        style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.onSurface),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Text('📅', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                const Text(
                  'Upcoming Events',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _UpcomingEventsList(),
            const SizedBox(height: 12),
            const _EventsSection(),
            const SizedBox(height: 20),
            _ActionTile(
              icon: Icons.block_outlined,
              label: 'Blocked Users',
              subtitle: 'Review and unblock people',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BlockedUsersScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: Icons.event_note_outlined,
              label: 'My Events',
              subtitle: 'View and manage events you posted',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyEventsScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: Icons.help_outline,
              label: 'Help & Support',
              subtitle: 'FAQs and your requests',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
              ),
            ),
            const SizedBox(height: 10),
            _ActionTile(
              icon: Icons.delete_forever_outlined,
              label: 'Delete Account',
              subtitle: 'Permanently remove your account and data',
              danger: true,
              onTap: () => _confirmDeleteAccount(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  /// Permanent deletion needs more friction than a Yes/No: the user types
  /// DELETE, and the copy names what actually goes (their events cascade,
  /// taking other people's RSVPs with them).
  Future<void> _confirmDeleteAccount(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) {
          final canDelete = controller.text.trim().toUpperCase() == 'DELETE';
          return AlertDialog(
            title: const Text('Delete account?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This cannot be undone. It permanently removes your '
                  'profile, your connections and messages, and every event '
                  'you created — including people who already joined them.',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 13),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Type DELETE to confirm.',
                  style: TextStyle(
                      fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(hintText: 'DELETE'),
                  onChanged: (_) => setDialogState(() {}),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Keep my account'),
              ),
              TextButton(
                onPressed:
                    canDelete ? () => Navigator.pop(dialogContext, true) : null,
                child: Text(
                  'Delete forever',
                  style: TextStyle(
                      color: canDelete ? AppColors.error : AppColors.mutedText),
                ),
              ),
            ],
          );
        },
      ),
    );

    controller.dispose();
    if (confirmed != true) return;

    try {
      await ref.read(authProvider.notifier).deleteAccount();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete your account.')),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can log back in anytime.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true) ref.read(authProvider.notifier).logout();
  }
}

class _StatsRow extends ConsumerWidget {
  const _StatsRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Real counters. These used to read `quota.limit - quota.remaining` —
    // events created this month — for BOTH tiles, so "attended" and "hosted"
    // always showed the same, wrong number.
    final statsAsync = ref.watch(eventStatsProvider);

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: AppColors.tertiary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  statsAsync.whenOrNull(data: (st) => '${st.attended}') ?? '--',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'EVENTS ATTENDED',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.subtleText, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: AppColors.tertiary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  statsAsync.whenOrNull(data: (st) => '${st.hosted}') ?? '--',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'HOSTED',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.subtleText, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The events the user is actually going to. The "Upcoming Events" heading
/// previously sat directly above the quota card, so it promised a list and
/// showed an allowance instead.
class _UpcomingEventsList extends ConsumerWidget {
  const _UpcomingEventsList();

  static const _max = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(joinedEventsProvider('upcoming'));

    return async.when(
      loading: () => const _EventsCard(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(8),
            child: SizedBox(
                height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        ),
      ),
      error: (_, __) => const _EventsCard(
        child: Text(
          "Couldn't load your upcoming events.",
          style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.mutedText),
        ),
      ),
      data: (page) {
        if (page.events.isEmpty) {
          return const _EventsCard(
            child: Text(
              "You're not going to anything yet. Join an event from Explore.",
              style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.mutedText),
            ),
          );
        }
        final shown = page.events.take(_max).toList();
        return Column(
          children: [
            for (final e in shown) ...[
              _UpcomingEventRow(event: e),
              if (e != shown.last) const SizedBox(height: 8),
            ],
            if (page.total > shown.length) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MyEventsScreen()),
                  ),
                  child: Text('See all ${page.total}'),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _UpcomingEventRow extends StatelessWidget {
  const _UpcomingEventRow({required this.event});
  final EventModel event;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => EventDetailScreen(eventId: event.id)),
      ),
      child: _EventsCard(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.tertiary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${event.eventDate.toLocal().day}',
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary),
                  ),
                  Text(
                    _month(event.eventDate),
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_time(event.eventDate)} · ${event.participantCount} going',
                    style: const TextStyle(
                        fontFamily: 'Inter', fontSize: 12, color: AppColors.subtleText),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.mutedText),
          ],
        ),
      ),
    );
  }

  static String _month(DateTime d) {
    const m = ['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'];
    return m[d.toLocal().month - 1];
  }

  static String _time(DateTime d) {
    final l = d.toLocal();
    final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
    return '$h:${l.minute.toString().padLeft(2, '0')} ${l.hour < 12 ? 'AM' : 'PM'}';
  }
}

class _EventsSection extends ConsumerWidget {
  const _EventsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotaAsync = ref.watch(eventQuotaProvider);

    return quotaAsync.when(
      loading: () => const _EventsCard(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(8),
            child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        ),
      ),
      error: (_, __) => _EventsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text("Couldn't load your event quota.",
                style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.mutedText)),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: () => _createEvent(context, ref, canCreate: true),
                child: const Text('Create Event'),
              ),
            ),
          ],
        ),
      ),
      data: (q) {
        final subtitle = q.isPremium
            ? 'Premium — unlimited events'
            : '${q.remaining} of ${q.limit} free events left this month';

        return _EventsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.tertiary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      q.isPremium ? Icons.workspace_premium : Icons.event_note,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subtitle,
                          style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                        ),
                        if (!q.isPremium && q.resetsAt != null)
                          Text(
                            'Resets on ${_fmtDate(q.resetsAt!)}',
                            style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: AppColors.subtleText),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: () => _createEvent(context, ref, canCreate: q.canCreate),
                  child: Text(q.canCreate ? 'Create Event' : 'Upgrade to create more'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _createEvent(BuildContext context, WidgetRef ref, {required bool canCreate}) async {
    if (!canCreate) {
      await showPremiumPlansSheet(context, reason: "You've used all your free events this month.");
      return;
    }
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateEventScreen()),
    );
    if (created == true) {
      ref.invalidate(eventQuotaProvider);
      ref.invalidate(eventStatsProvider);
      ref.invalidate(joinedEventsProvider('upcoming'));
      await ref.read(eventsProvider.notifier).refresh();
    }
  }

  static String _fmtDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final local = d.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }
}

class _EventsCard extends StatelessWidget {
  const _EventsCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  /// Tints the tile red for irreversible actions, so deletion doesn't look
  /// like just another settings row.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: danger
                      ? AppColors.error.withValues(alpha: 0.10)
                      : AppColors.tertiary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon,
                    color: danger ? AppColors.error : AppColors.primary, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: danger ? AppColors.error : AppColors.onSurface),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: AppColors.subtleText),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}

class _InterestChip extends StatelessWidget {
  const _InterestChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(20),
        color: AppColors.tertiary,
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
