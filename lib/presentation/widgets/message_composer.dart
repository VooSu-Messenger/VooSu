import 'package:flutter/material.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/presentation/widgets/pressable_scale.dart';

class MessageComposer extends StatelessWidget {
  const MessageComposer({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.onSend,
    required this.sending,
    this.focusNode,
    this.enabled = true,
    this.header,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSend;
  final bool sending;
  final bool enabled;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final canSend = enabled && !sending && onSend != null;
    return Material(
      color: AppColors.bgChat,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ColoredBox(
              color: AppColors.divider,
              child: SizedBox(height: 1, width: double.infinity),
            ),
            ?header,
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.bgElevated,
                        borderRadius: SurfaceTokens.mdRadius,
                      ),
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        enabled: enabled,
                        minLines: 1,
                        maxLines: 8,
                        textInputAction: TextInputAction.newline,
                        keyboardType: TextInputType.multiline,
                        onChanged: onChanged,
                        decoration: InputDecoration(
                          hintText: hintText,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      final hasText = value.text.trim().isNotEmpty;
                      return PressableScale(
                        enabled: canSend && hasText,
                        onTap: onSend,
                        child: Container(
                          width: 40,
                          height: 40,
                          margin: const EdgeInsets.only(left: 2),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(
                              alpha: canSend && hasText ? 1 : 0.4,
                            ),
                            borderRadius: SurfaceTokens.smRadius,
                          ),
                          child: sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                        ),
                      );
                    },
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
