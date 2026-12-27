import 'package:flutter/material.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/update/client_update_gate.dart';

class UpdateBanner extends StatelessWidget {
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final gate = getIt<ClientUpdateGate>();
    return ListenableBuilder(
      listenable: gate,
      builder: (context, _) {
        if (!gate.showRecommendedBanner) return const SizedBox.shrink();
        return Material(
          color: AppColors.bgElevated,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 18,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Доступна новая версия',
                    style: TextStyle(color: AppColors.text, fontSize: 13),
                  ),
                ),
                IconButton(
                  tooltip: 'Скрыть',
                  onPressed: gate.dismissRecommended,
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
