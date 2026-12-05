import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/game_provider.dart';
import '../../providers/providers.dart';
import '../../services/api_exception.dart';
import '../../widgets/common/avatar.dart';
import 'game_play_screen.dart';

class GameLobbyScreen extends ConsumerStatefulWidget {
  const GameLobbyScreen({super.key, required this.roomId, required this.roomCode});
  final String roomId;
  final String roomCode;

  @override
  ConsumerState<GameLobbyScreen> createState() => _GameLobbyScreenState();
}

class _GameLobbyScreenState extends ConsumerState<GameLobbyScreen> {
  String? _selectedCategory;
  bool _starting = false;

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameProvider(widget.roomId));
    final userId = ref.watch(authProvider.select((s) => s.user?.id));
    final room = gameState.room;
    final isHost = room != null && userId != null && room.isHost(userId);
    final players = room?.players ?? [];

    // Navigate to play screen when game starts
    ref.listen(gameProvider(widget.roomId).select((s) => s.phase), (prev, next) {
      if (prev == 'lobby' && next == 'role_reveal') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => GamePlayScreen(roomId: widget.roomId)),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Game Lobby', style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
          onPressed: () async {
            try {
              await ref.read(gameServiceProvider).leaveRoom(widget.roomId);
            } catch (_) {}
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ),
      body: gameState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  // Room code card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.85)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        const Text('ROOM CODE', style: TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 2, color: Colors.white70)),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: widget.roomCode));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copied!')));
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                widget.roomCode,
                                style: const TextStyle(fontFamily: 'Inter', fontSize: 36, fontWeight: FontWeight.w800, letterSpacing: 8, color: Colors.white),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.copy, color: Colors.white70, size: 20),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: 'Join my Word Traitor game! Code: ${widget.roomCode}'));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invite text copied!')));
                          },
                          icon: const Icon(Icons.share, size: 16, color: Colors.white),
                          label: const Text('Share', style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white54), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Player count
                  Row(
                    children: [
                      Text(
                        'Players (${players.length}/8)',
                        style: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: players.length >= 4 ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          players.length >= 4 ? 'Ready' : 'Need ${4 - players.length} more',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: players.length >= 4 ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Player list
                  ...players.map((p) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Avatar(url: p.photoUrl, name: p.name, radius: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                p.name,
                                style: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                              ),
                            ),
                            if (room != null && room.isHost(p.userId))
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: AppColors.tertiary, borderRadius: BorderRadius.circular(6)),
                                child: const Text('Host', style: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary)),
                              ),
                          ],
                        ),
                      )),

                  const SizedBox(height: 20),

                  // Host controls
                  if (isHost) ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Category (optional)', style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.onSurface)),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      isExpanded: true,
                      hint: const Text('Random', style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.mutedText)),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Random')),
                        DropdownMenuItem(value: 'Movies', child: Text('Movies')),
                        DropdownMenuItem(value: 'Food', child: Text('Food')),
                        DropdownMenuItem(value: 'Animals', child: Text('Animals')),
                        DropdownMenuItem(value: 'Places', child: Text('Places')),
                        DropdownMenuItem(value: 'Everyday Objects', child: Text('Everyday Objects')),
                        DropdownMenuItem(value: 'Sports', child: Text('Sports')),
                        DropdownMenuItem(value: 'Bollywood', child: Text('Bollywood')),
                        DropdownMenuItem(value: 'Hindi Words', child: Text('Hindi Words')),
                      ],
                      onChanged: (v) => setState(() => _selectedCategory = v),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: players.length < 4 || _starting
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                setState(() => _starting = true);
                                try {
                                  await ref.read(gameServiceProvider).startGame(widget.roomId, category: _selectedCategory);
                                } on ApiException catch (e) {
                                  if (!mounted) return;
                                  setState(() => _starting = false);
                                  messenger.showSnackBar(SnackBar(content: Text(e.message)));
                                }
                              },
                        child: _starting
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Start Game'),
                      ),
                    ),
                  ] else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.tertiary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
                          SizedBox(width: 10),
                          Text('Waiting for host to start...', style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.primary)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
