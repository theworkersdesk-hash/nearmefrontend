import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../config/theme.dart';
import '../../models/event_model.dart';
import '../../providers/event_provider.dart';
import '../../widgets/events/event_card.dart';
import '../../widgets/events/explore_widgets.dart';
import '../games/game_home_screen.dart';
import 'event_detail_screen.dart';
import 'event_list_screen.dart';
import '../../providers/config_provider.dart';
import '../../widgets/common/offline_view.dart';

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen> {
  final _search = TextEditingController();
  String _query = '';

  static const _demoGroups = [
    (
      title: 'Chill & Connect',
      description: 'Meet new people, share conversations, coffee and good vibes.',
      members: 246,
      icon: Icons.people_alt,
      tint: AppColors.primary,
    ),
    (
      title: 'Game On',
      description: 'Play games, compete and win exciting rewards.',
      members: 384,
      icon: Icons.sports_esports,
      tint: Color(0xFFF08E2E),
    ),
    (
      title: 'Creative Circle',
      description: 'Share ideas, art, music and let creativity flow.',
      members: 172,
      icon: Icons.brush,
      tint: Color(0xFFE0518A),
    ),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<EventModel> _filtered(List<EventModel> events) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return events;
    return events
        .where((e) =>
            e.title.toLowerCase().contains(q) ||
            e.category.toLowerCase().contains(q) ||
            (e.address ?? '').toLowerCase().contains(q))
        .toList();
  }

  void _openDetail(EventModel e) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => EventDetailScreen(eventId: e.id)),
      );

  void _comingSoon(String label) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label are coming soon!')),
      );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(eventsProvider);
    final notifier = ref.read(eventsProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: AppColors.onSurface,
                          ),
                          children: const [
                            TextSpan(text: 'Explore '),
                            TextSpan(
                                text: 'vibes',
                                style: TextStyle(color: AppColors.primary)),
                            TextSpan(text: ' ✨'),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(Icons.calendar_today_outlined,
                            color: AppColors.primary, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _search,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search experiences, games & more',
                      hintStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.mutedText),
                      prefixIcon: const Icon(Icons.search, color: AppColors.mutedText),
                      fillColor: AppColors.background,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppShapes.pill),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppShapes.pill),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppShapes.pill),
                        borderSide: const BorderSide(color: AppColors.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _body(state, notifier)),
          ],
        ),
      ),
    );
  }

  Widget _body(EventsState state, EventsNotifier notifier) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    // A network failure gets the offline treatment; a server error keeps its
    // own message, because "you're offline" would be a lie.
    if (state.isOffline) {
      return OfflineView(
        compact: true,
        message: ref.watch(appConfig).offlineMessage,
        onRetry: notifier.refresh,
      );
    }
    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error!, textAlign: TextAlign.center),
            TextButton(onPressed: notifier.refresh, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_query.trim().isNotEmpty) {
      return _searchResults(notifier);
    }

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          _offlineSection(state.events),
          _playArenaSection(state.events),
          _groupsSection(),
        ],
      ),
    );
  }

  Widget _searchResults(EventsNotifier notifier) {
    final results = _filtered(ref.watch(eventsProvider).events);
    if (results.isEmpty) {
      return Center(
        child: Text('No matches for "$_query"',
            style: const TextStyle(fontFamily: 'Inter', color: AppColors.mutedText)),
      );
    }
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        itemCount: results.length,
        itemBuilder: (_, i) =>
            EventCard(event: results[i], onTap: () => _openDetail(results[i])),
      ),
    );
  }

  Widget _offlineSection(List<EventModel> events) {
    final offline = events.where((e) => !e.isOnline).toList(growable: false);
    final position = ref.watch(userPositionProvider).valueOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: SectionHeader(
            title: 'Offline Experiences',
            onSeeAll: offline.isEmpty
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const EventListScreen(
                          title: 'Offline Experiences', mode: 'offline'),
                    )),
          ),
        ),
        if (offline.isEmpty)
          const _EmptyHint('No offline experiences nearby yet.')
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: offline.length > 4 ? 4 : offline.length,
              itemBuilder: (_, i) {
                final e = offline[i];
                return _OfflineGridCard(
                  event: e,
                  badgeLabel: _distanceLabel(position, e),
                  onTap: () => _openDetail(e),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _playArenaSection(List<EventModel> events) {
    final online = events.where((e) => e.isOnline).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: SectionHeader(
            title: 'Play Arena',
            suffix: '(Online Games)',
            onSeeAll: online.isEmpty
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const EventListScreen(
                          title: 'Play Arena', mode: 'online'),
                    )),
          ),
        ),
        SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: 1 + online.length,
              separatorBuilder: (_, __) => const SizedBox(width: 16),
              itemBuilder: (_, i) {
                if (i == 0) {
                  return _WordTraitorTile(onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GameHomeScreen()),
                  ));
                }
                return _CircularGameTile(event: online[i - 1], onTap: () => _openDetail(online[i - 1]));
              },
            ),
          ),
      ],
    );
  }

  Widget _groupsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: SectionHeader(
            title: 'Groups Near You',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.tertiary,
                borderRadius: BorderRadius.circular(AppShapes.pill),
              ),
              child: const Text('Coming soon',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      color: AppColors.primaryDark,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              for (final g in _demoGroups)
                GroupCard(
                  title: g.title,
                  description: g.description,
                  members: g.members,
                  icon: g.icon,
                  tint: g.tint,
                  onJoin: () => _comingSoon('Groups'),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _distanceLabel(Position? me, EventModel e) {
    if (me != null && e.latitude != null && e.longitude != null) {
      final meters = Geolocator.distanceBetween(
          me.latitude, me.longitude, e.latitude!, e.longitude!);
      if (meters < 1000) return '${meters.round()} m';
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return prettyCategory(e.category);
  }
}

class _OfflineGridCard extends StatelessWidget {
  const _OfflineGridCard({
    required this.event,
    required this.onTap,
    this.badgeLabel,
  });

  final EventModel event;
  final VoidCallback onTap;
  final String? badgeLabel;

  @override
  Widget build(BuildContext context) {
    final visual = categoryVisual(event.category);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: visual.gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (event.coverImageUrl != null)
              Image.network(event.coverImageUrl!, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black54, Colors.black87],
                  stops: [0.3, 0.65, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (badgeLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.place, size: 12, color: Colors.white),
                          const SizedBox(width: 2),
                          Text(badgeLabel!,
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  const Spacer(),
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircularGameTile extends StatelessWidget {
  const _CircularGameTile({required this.event, required this.onTap});

  final EventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visual = categoryVisual(event.category);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 80,
        child: Column(
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: visual.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: visual.gradient.last.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(visual.icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 6),
            Text(
              event.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurface),
            ),
            const SizedBox(height: 2),
            Text(
              '${event.participantCount} playing',
              maxLines: 1,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class _WordTraitorTile extends StatelessWidget {
  const _WordTraitorTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 80,
        child: Column(
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.psychology_alt, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 6),
            const Text(
              'Word Traitor',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurface),
            ),
            const SizedBox(height: 2),
            const Text(
              'Party Game',
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
        child: Text(text,
            style: const TextStyle(fontFamily: 'Inter', color: AppColors.mutedText, fontSize: 13)),
      );
}
