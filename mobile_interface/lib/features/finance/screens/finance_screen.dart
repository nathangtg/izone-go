import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/app_top_bar.dart';
import '../models/finance_models.dart';
import '../providers/finance_provider.dart';

/// There's no in-app payment flow — "Make a Payment" just opens Sunway's
/// ePayment portal in an external browser. Hardcoded URL, not backed by
/// any API.
class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  static const _ePaymentUrl = 'https://epayment.sunway.edu.my/';

  Future<void> _openPaymentPortal(BuildContext context) async {
    final uri = Uri.parse(_ePaymentUrl);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the payment portal.')),
      );
    }
  }

  String _formatAmount(double amount) {
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
    final whole = parts[0];
    final buffer = StringBuffer();
    for (int i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buffer.write(',');
      buffer.write(whole[i]);
    }
    return '${buffer.toString()}.${parts[1]}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final financeAsync = ref.watch(financeProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const AppTopBar(),
      body: SafeArea(
        child: financeAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorState(
            error: error,
            onRetry: () => ref.read(financeProvider.notifier).refresh(),
          ),
          data: (data) => RefreshIndicator(
            onRefresh: () => ref.read(financeProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.all(24).copyWith(bottom: 100),
              children: [
                const PageTitle('Finance'),
                const SizedBox(height: 4),
                _BalanceCard(
                  theme: theme,
                  data: data,
                  formatAmount: _formatAmount,
                ),
                const SizedBox(height: 16),
                _PaymentButton(
                  theme: theme,
                  onPressed: () => _openPaymentPortal(context),
                ),
                const SizedBox(height: 28),
                Text(
                  'Fee Breakdown',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 16),
                if (data.fees.isEmpty)
                  const _EmptyState()
                else
                  _FeeStatement(
                    theme: theme,
                    fees: data.fees,
                    formatAmount: _formatAmount,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final ThemeData theme;
  final FinanceResponse data;
  final String Function(double) formatAmount;

  const _BalanceCard({
    required this.theme,
    required this.data,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final net = data.totalOutstanding - data.totalExcess;
    final isOwing = net > 0;
    final accentColor = isOwing
        ? theme.colorScheme.error
        : const Color(0xFF10B981);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: 0.15),
            accentColor.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isOwing ? 'AMOUNT DUE' : 'ACCOUNT BALANCE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'RM ${formatAmount(net.abs())}',
            style: TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.0,
              color: accentColor,
            ),
          ),
          if (!isOwing && net < 0) ...[
            const SizedBox(height: 4),
            Text(
              'in credit',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: accentColor.withValues(alpha: 0.8),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _TotalStat(
                  theme: theme,
                  label: 'Outstanding',
                  value: data.totalOutstanding,
                  color: theme.colorScheme.error,
                  formatAmount: formatAmount,
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
              ),
              Expanded(
                child: _TotalStat(
                  theme: theme,
                  label: 'Excess',
                  value: data.totalExcess,
                  color: const Color(0xFF10B981),
                  formatAmount: formatAmount,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentButton extends StatelessWidget {
  final ThemeData theme;
  final VoidCallback onPressed;

  const _PaymentButton({required this.theme, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.open_in_new_rounded, size: 18),
        label: const Text(
          'Make a Payment',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _TotalStat extends StatelessWidget {
  final ThemeData theme;
  final String label;
  final double value;
  final Color color;
  final String Function(double) formatAmount;

  const _TotalStat({
    required this.theme,
    required this.label,
    required this.value,
    required this.color,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'RM ${formatAmount(value)}',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

class _FeeStatement extends StatelessWidget {
  final ThemeData theme;
  final List<FeeEntry> fees;
  final String Function(double) formatAmount;

  const _FeeStatement({
    required this.theme,
    required this.fees,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final dividerColor = theme.colorScheme.onSurface.withValues(alpha: 0.08);

    return Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: dividerColor),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'CATEGORY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                Text(
                  'AMOUNT (RM)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: dividerColor),
          for (int i = 0; i < fees.length; i++) ...[
            _FeeRow(theme: theme, fee: fees[i], formatAmount: formatAmount),
            if (i < fees.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: dividerColor,
                indent: 20,
                endIndent: 20,
              ),
          ],
        ],
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  final ThemeData theme;
  final FeeEntry fee;
  final String Function(double) formatAmount;

  const _FeeRow({
    required this.theme,
    required this.fee,
    required this.formatAmount,
  });

  @override
  Widget build(BuildContext context) {
    final isZero = fee.amount == 0;
    final statusColor = fee.isExcess
        ? const Color(0xFF10B981)
        : theme.colorScheme.onSurface.withValues(alpha: 0.35);
    final amountColor = isZero
        ? theme.colorScheme.onSurface.withValues(alpha: 0.35)
        : fee.isExcess
        ? const Color(0xFF10B981)
        : theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          if (!isZero) ...[
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
              ),
            ),
          ] else
            const SizedBox(width: 17),
          Expanded(
            child: Text(
              fee.category,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: isZero
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.45)
                    : theme.colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            fee.isExcess
                ? '(${formatAmount(fee.amount)})'
                : formatAmount(fee.amount),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: amountColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = error is FinanceException
        ? (error as FinanceException).message
        : 'Something went wrong.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: theme.colorScheme.error.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_rounded,
              size: 64,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
            ),
            const SizedBox(height: 16),
            Text(
              'No Fee Records',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
