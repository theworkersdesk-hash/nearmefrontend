import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// "You're offline" state with a retry button.
///
/// One widget, two presentations, so the copy and the retry affordance stay
/// identical whether it fills the screen at startup or replaces the body of a
/// tab that failed to load.
///
/// [message] comes from admin config (`offline_message`) when available, so the
/// wording can change without an app release.
class OfflineView extends StatefulWidget {
  const OfflineView({
    super.key,
    required this.onRetry,
    this.message,
    this.title = "You're offline",
    this.compact = false,
  });

  /// Awaited, so the button can show progress until the retry actually settles.
  final Future<void> Function() onRetry;
  final String? message;
  final String title;

  /// Inline variant: no big illustration, for use inside a tab body.
  final bool compact;

  @override
  State<OfflineView> createState() => _OfflineViewState();
}

class _OfflineViewState extends State<OfflineView> {
  bool _retrying = false;

  Future<void> _retry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await widget.onRetry();
    } finally {
      // The retry may have swapped this widget out entirely; only touch state
      // if it is still mounted.
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.message?.trim().isNotEmpty == true
        ? widget.message!.trim()
        : 'Check your internet connection and try again.';

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: 32,
          vertical: widget.compact ? 24 : 40,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: widget.compact ? 64 : 104,
              height: widget.compact ? 64 : 104,
              decoration: const BoxDecoration(
                color: AppColors.tertiary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.wifi_off_rounded,
                size: widget.compact ? 30 : 48,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: widget.compact ? 16 : 24),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: widget.compact ? 17 : 22,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.45,
                color: AppColors.mutedText,
              ),
            ),
            SizedBox(height: widget.compact ? 18 : 28),
            SizedBox(
              height: 48,
              width: widget.compact ? 160 : 200,
              child: ElevatedButton.icon(
                onPressed: _retrying ? null : _retry,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.6),
                  disabledForegroundColor: Colors.white70,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _retrying
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, size: 20),
                label: Text(
                  _retrying ? 'Retrying…' : 'Retry',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen offline page. Used as the startup gate.
class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key, required this.onRetry, this.message});

  final Future<void> Function() onRetry;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(child: OfflineView(onRetry: onRetry, message: message)),
    );
  }
}
