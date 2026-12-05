import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/theme.dart';
import '../../providers/providers.dart';
import '../../services/api_exception.dart';
import '../../services/connection_service.dart';

/// Everyone the user has blocked, with an unblock action.
///
/// Both the listing and the unblock endpoint existed server-side from the
/// start but were never wired into the app, so a block could not be undone.
final blockedUsersProvider = FutureProvider<List<BlockedUser>>((ref) async {
  return ref.read(connectionServiceProvider).blocked();
});

class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(blockedUsersProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text(
          'Blocked Users',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.onSurface,
          ),
        ),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, __) => _Centered(
          icon: Icons.error_outline,
          text: e is ApiException ? e.message : "Couldn't load blocked users.",
          action: 'Retry',
          onAction: () => ref.invalidate(blockedUsersProvider),
        ),
        data: (users) {
          if (users.isEmpty) {
            return const _Centered(
              icon: Icons.verified_user_outlined,
              text: "You haven't blocked anyone.",
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(blockedUsersProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: users.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _BlockedRow(user: users[i]),
            ),
          );
        },
      ),
    );
  }
}

class _BlockedRow extends ConsumerStatefulWidget {
  const _BlockedRow({required this.user});
  final BlockedUser user;

  @override
  ConsumerState<_BlockedRow> createState() => _BlockedRowState();
}

class _BlockedRowState extends ConsumerState<_BlockedRow> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    final initial = u.fullName.isNotEmpty ? u.fullName[0].toUpperCase() : '?';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.tertiary,
            backgroundImage: (u.profilePhotoUrl != null && u.profilePhotoUrl!.isNotEmpty)
                ? NetworkImage(u.profilePhotoUrl!)
                : null,
            child: (u.profilePhotoUrl == null || u.profilePhotoUrl!.isEmpty)
                ? Text(
                    initial,
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              u.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface),
            ),
          ),
          SizedBox(
            height: 36,
            child: OutlinedButton(
              onPressed: _busy ? null : _unblock,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _busy
                  ? const SizedBox(
                      height: 14,
                      width: 14,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text(
                      'Unblock',
                      style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _unblock() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(connectionServiceProvider).unblock(widget.user.id);
      ref.invalidate(blockedUsersProvider);
      messenger.showSnackBar(
        SnackBar(content: Text('Unblocked ${widget.user.fullName}')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}

class _Centered extends StatelessWidget {
  const _Centered({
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
