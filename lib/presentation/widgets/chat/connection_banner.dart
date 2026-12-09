import 'package:flutter/material.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/domain/entities/connection_status.dart';

class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({
    super.key,
    required this.status,
    this.onRetry,
  });

  final ConnectionStatus status;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (status == ConnectionStatus.connected) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final connecting = status == ConnectionStatus.connecting;
    return Material(
      color: AppColors.bgElevated,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            if (connecting)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(
                Icons.wifi_off_rounded,
                size: 16,
                color: AppColors.error,
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                connecting ? l10n.reconnecting : l10n.connectionLost,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            if (!connecting && onRetry != null)
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(l10n.retry),
              ),
          ],
        ),
      ),
    );
  }
}
