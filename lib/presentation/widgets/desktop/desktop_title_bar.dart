import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:window_manager/window_manager.dart';

bool get _isMacOs => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;
bool get _isLinux => !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

class DesktopAppFrame extends StatefulWidget {
  const DesktopAppFrame({super.key, required this.child});

  final Widget child;

  @override
  State<DesktopAppFrame> createState() => _DesktopAppFrameState();
}

class _DesktopAppFrameState extends State<DesktopAppFrame> {
  bool _maximized = false;
  ListenerId? _listenerId;

  Window? get _window => WindowManager.instance.getCurrent();

  @override
  void initState() {
    super.initState();
    if (_isLinux) return;
    _refresh();
    _listenerId = WindowManager.instance.addListener((event) {
      switch (event) {
        case WindowMaximizedEvent():
        case WindowRestoredEvent():
        case WindowEnteredFullScreenEvent():
        case WindowExitedFullScreenEvent():
          _refresh();
        default:
          break;
      }
    });
  }

  @override
  void dispose() {
    final id = _listenerId;
    if (id != null) {
      WindowManager.instance.removeListener(id);
    }
    super.dispose();
  }

  void _refresh() {
    final window = _window;
    final maximized =
        (window?.isMaximized ?? false) || (window?.isFullScreen ?? false);
    if (mounted && maximized != _maximized) {
      setState(() => _maximized = maximized);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLinux) {
      return ColoredBox(color: AppColors.bgRail, child: widget.child);
    }

    final edges = _maximized
        ? const <ResizeEdge>[]
        : const <ResizeEdge>[
            ResizeEdge.topLeft,
            ResizeEdge.top,
            ResizeEdge.topRight,
            ResizeEdge.left,
            ResizeEdge.right,
            ResizeEdge.bottomLeft,
            ResizeEdge.bottom,
            ResizeEdge.bottomRight,
          ];

    return DragToResizeArea(
      resizeEdgeSize: 8,
      enableResizeEdges: edges,
      child: ColoredBox(
        color: AppColors.bgRail,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DesktopTitleBar(maximized: _maximized),
            Expanded(child: widget.child),
          ],
        ),
      ),
    );
  }
}

class _DesktopTitleBar extends StatelessWidget {
  const _DesktopTitleBar({required this.maximized});

  final bool maximized;

  Window? get _window => WindowManager.instance.getCurrent();

  void _toggleMaximize() {
    final window = _window;
    if (window == null) return;
    if (window.isMaximized) {
      window.unmaximize();
    } else {
      window.maximize();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final titleStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w600,
    );

    return Material(
      color: AppColors.bgRail,
      child: SizedBox(
        height: _isMacOs ? 26 : 22,
        width: double.infinity,
        child: _isMacOs
            ? DragToMoveArea(
                child: _MacTitleBar(title: l10n.appTitle, style: titleStyle),
              )
            : Row(
                children: [
                  Expanded(
                    child: DragToMoveArea(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            l10n.appTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: titleStyle,
                          ),
                        ),
                      ),
                    ),
                  ),
                  _WindowButton(
                    icon: Icons.remove,
                    onPressed: () => _window?.minimize(),
                  ),
                  _WindowButton(
                    icon: maximized
                        ? Icons.filter_none_rounded
                        : Icons.crop_square_rounded,
                    onPressed: _toggleMaximize,
                  ),
                  _WindowButton(
                    icon: Icons.close_rounded,
                    danger: true,
                    onPressed: () => _window?.close(),
                  ),
                ],
              ),
      ),
    );
  }
}

class _MacTitleBar extends StatelessWidget {
  const _MacTitleBar({required this.title, required this.style});

  final String title;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 78),
      child: Center(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: style,
        ),
      ),
    );
  }
}

class _WindowButton extends StatefulWidget {
  const _WindowButton({
    required this.icon,
    required this.onPressed,
    this.danger = false,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final bool danger;

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = !_hovered
        ? Colors.transparent
        : widget.danger
            ? AppColors.error.withValues(alpha: 0.9)
            : AppColors.surfaceAlt.withValues(alpha: 0.7);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: ColoredBox(
          color: bg,
          child: SizedBox(
            width: 34,
            height: 22,
            child: Icon(
              widget.icon,
              size: 12,
              color: _hovered && widget.danger
                  ? AppColors.text
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
