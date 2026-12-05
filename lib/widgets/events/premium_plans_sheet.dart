import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/theme.dart';
import '../../providers/event_provider.dart';
import '../../providers/providers.dart';
import '../../services/api_exception.dart';
import '../../services/event_service.dart';

/// Opens the premium paywall as a bottom sheet. Returns `true` if the user
/// successfully upgraded. [reason] is an optional one-line context ("50 km
/// visibility is a premium feature").
Future<bool> showPremiumPlansSheet(BuildContext context, {String? reason}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PremiumPlansSheet(reason: reason),
  );
  return result ?? false;
}

const _premiumPerks = [
  'Unlimited events every month',
  'No ticket limit (free hosts cap at 50)',
  'Reach up to 50 km (free caps at 25 km)',
  'Automatic reminders before your event',
];

class _PremiumPlansSheet extends ConsumerStatefulWidget {
  const _PremiumPlansSheet({this.reason});
  final String? reason;

  @override
  ConsumerState<_PremiumPlansSheet> createState() => _PremiumPlansSheetState();
}

class _PremiumPlansSheetState extends ConsumerState<_PremiumPlansSheet> {
  String _selected = 'monthly';
  bool _busy = false;

  Future<void> _subscribe() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(eventServiceProvider).subscribe(plan: _selected);
      ref.invalidate(eventQuotaProvider);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Premium activated — create away! 🎉')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final plansAsync = ref.watch(eventPlansProvider);
    // Fallback catalog so the sheet still works if the plans call fails.
    final plans = plansAsync.asData?.value ??
        const [
          PremiumPlan(code: 'monthly', label: '1 month', priceInr: 99, days: 30),
          PremiumPlan(code: 'quarterly', label: '3 months', priceInr: 219, days: 90),
        ];

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.mutedText.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Icon(Icons.workspace_premium, color: AppColors.primary, size: 36),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'Upgrade to Premium',
              style: TextStyle(fontFamily: 'Inter', fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.onSurface),
            ),
          ),
          if (widget.reason != null) ...[
            const SizedBox(height: 6),
            Center(
              child: Text(widget.reason!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.subtleText)),
            ),
          ],
          const SizedBox(height: 20),
          for (final perk in _premiumPerks)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: AppColors.tertiary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check, color: AppColors.primary, size: 14),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(perk, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.onSurface))),
                ],
              ),
            ),
          const SizedBox(height: 12),
          for (final p in plans)
            _PlanTile(
              plan: p,
              selected: _selected == p.code,
              onTap: () => setState(() => _selected = p.code),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _busy ? null : _subscribe,
              child: _busy
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Upgrade now'),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              child: const Text('Not now',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.subtleText)),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile(
      {required this.plan, required this.selected, required this.onTap});
  final PremiumPlan plan;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Per-month effective price, to highlight the quarterly saving.
    final perMonth = (plan.priceInr / (plan.days / 30)).round();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.08)
              : AppColors.tertiary,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primary : AppColors.mutedText,
                size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan.label,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                  Text('≈ ₹$perMonth / month',
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: AppColors.subtleText)),
                ],
              ),
            ),
            Text('₹${plan.priceInr}',
                style: const TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.primary)),
          ],
        ),
      ),
    );
  }
}
