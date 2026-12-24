part of 'window_manager.dart';

class WindowHeaderContainer extends StatelessWidget {
  final Widget child;

  const WindowHeaderContainer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (_, ref, child) {
        final isMobileView = ref.watch(isMobileViewProvider);
        final version = ref.watch(versionProvider);
        final showsHeader = showsWindowHeader(
          isDesktop: system.isDesktop,
          isMacOS: system.isMacOS,
          version: version,
          isMobileView: isMobileView,
        );
        if (!showsHeader) {
          return child!;
        }
        final hasTopNav =
            !isMobileView &&
            !system.isMacOS &&
            ref.watch(
              currentNavigationItemsStateProvider.select(
                (state) => state.value.isNotEmpty,
              ),
            );
        final height = hasTopNav ? irisTopNavHeight : kHeaderHeight;
        return IrisTopNavScope(
          provided: hasTopNav,
          child: WindowHeaderLayout(
            height: height,
            header: WindowHeader(height: height, showNavigation: hasTopNav),
            child: child!,
          ),
        );
      },
      child: child,
    );
  }
}

class WindowHeaderLayout extends StatelessWidget {
  const WindowHeaderLayout({
    super.key,
    required this.height,
    required this.header,
    required this.child,
  });

  final double height;
  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Overlay.wrap(
      child: Stack(
        children: [
          Column(
            children: [
              SizedBox(height: height),
              Expanded(flex: 1, child: child),
            ],
          ),
          Positioned(top: 0, left: 0, right: 0, child: header),
        ],
      ),
    );
  }
}

@immutable
class WindowCaptionState {
  const WindowCaptionState({
    this.isPinned = false,
    this.isMaximized = false,
    this.isFullScreen = false,
  });

  final bool isPinned;
  final bool isMaximized;
  final bool isFullScreen;

  WindowCaptionState copyWith({
    bool? isPinned,
    bool? isMaximized,
    bool? isFullScreen,
  }) {
    return WindowCaptionState(
      isPinned: isPinned ?? this.isPinned,
      isMaximized: isMaximized ?? this.isMaximized,
      isFullScreen: isFullScreen ?? this.isFullScreen,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is WindowCaptionState &&
        other.isPinned == isPinned &&
        other.isMaximized == isMaximized &&
        other.isFullScreen == isFullScreen;
  }

  @override
  int get hashCode => Object.hash(isPinned, isMaximized, isFullScreen);
}

/// Maximize and fullscreen are written only from window events: the window
/// manager can change both on its own, and on Linux a maximize request is
/// applied later, so reading the state back right after the call is stale.
class WindowCaptionController extends ValueNotifier<WindowCaptionState>
    with WindowListener {
  WindowCaptionController() : super(const WindowCaptionState()) {
    desktopWindow.addListener(this);
    unawaited(_syncFromWindow());
  }

  bool _disposed = false;

  Future<void> _syncFromWindow() async {
    final states = await Future.wait<bool>([
      desktopWindow.isAlwaysOnTop(),
      desktopWindow.isMaximized(),
      desktopWindow.isFullScreen(),
    ]);
    _set(
      WindowCaptionState(
        isPinned: states[0],
        isMaximized: states[1],
        isFullScreen: states[2],
      ),
    );
  }

  void _set(WindowCaptionState state) {
    if (_disposed) return;
    value = state;
  }

  @override
  void onWindowMaximize() {
    super.onWindowMaximize();
    _set(value.copyWith(isMaximized: true));
  }

  @override
  void onWindowUnmaximize() {
    super.onWindowUnmaximize();
    _set(value.copyWith(isMaximized: false));
  }

  @override
  void onWindowEnterFullScreen() {
    super.onWindowEnterFullScreen();
    _set(value.copyWith(isFullScreen: true));
  }

  @override
  void onWindowLeaveFullScreen() {
    super.onWindowLeaveFullScreen();
    _set(value.copyWith(isFullScreen: false));
  }

  Future<void> toggleMaximized() async {
    if (await desktopWindow.isFullScreen()) {
      await desktopWindow.setFullScreen(false);
    } else if (await desktopWindow.isMaximized()) {
      await desktopWindow.unmaximize();
    } else {
      await desktopWindow.maximize();
    }
  }

  Future<void> togglePin() async {
    final isPinned = await desktopWindow.isAlwaysOnTop();
    await desktopWindow.setAlwaysOnTop(!isPinned);
    _set(value.copyWith(isPinned: await desktopWindow.isAlwaysOnTop()));
  }

  @override
  void dispose() {
    _disposed = true;
    desktopWindow.removeListener(this);
    super.dispose();
  }
}

class WindowHeader extends ConsumerStatefulWidget {
  const WindowHeader({super.key, this.height, this.showNavigation = false});

  final double? height;
  final bool showNavigation;

  @override
  ConsumerState<WindowHeader> createState() => _WindowHeaderState();
}

class _WindowHeaderState extends ConsumerState<WindowHeader> {
  final caption = WindowCaptionController();

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }

  void _handleToPage(PageLabel pageLabel) {
    final focusNode = FocusManager.instance.primaryFocus;
    final preserveFocus =
        focusNode?.context?.findAncestorWidgetOfExactType<IrisTopNavStrip>() !=
        null;
    ref.read(currentPageLabelProvider.notifier).toPage(pageLabel);
    if (!preserveFocus || focusNode == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (focusNode.context != null && focusNode.canRequestFocus) {
        focusNode.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final backdropOpacity = ref.watch(isMobileViewProvider)
        ? null
        : ref.watch(windowBlurProvider);
    final height = widget.height ?? kHeaderHeight;
    Widget? leading;
    Widget? center;
    if (widget.showNavigation) {
      final nav = ref.watch(navigationStateProvider);
      final running = ref.watch(isStartProvider);
      final sensitiveActive = ref.watch(
        patchClashConfigProvider.select(
          (config) =>
              config.allowLan ||
              config.mitm.enable ||
              config.externalController != ExternalControllerStatus.close,
        ),
      );
      final brandTitle = appTitle(
        developerBuild: ref.watch(isDeveloperBuildProvider),
      );
      final viewWidth = ref.watch(viewWidthProvider);
      final compactBrand = viewWidth < 760;
      final showBrand = viewWidth >= 600;
      if (showBrand) {
        leading = IrisTopNavBrand(
          title: brandTitle,
          running: running,
          compact: compactBrand,
          onTap: nav.navigationItems.isEmpty
              ? null
              : () => _handleToPage(nav.navigationItems.first.label),
        );
      }
      center = IrisTopNavStrip(
        destinations: [
          for (final item in nav.navigationItems)
            IrisTopNavDestination(
              label: item.label.label,
              glyph: item.glyph,
              badgeAlert: item.label == PageLabel.tools && sensitiveActive,
            ),
        ],
        selectedIndex: nav.currentIndex,
        compact: viewWidth < 820,
        onSelected: (index) {
          _handleToPage(nav.navigationItems[index].label);
        },
      );
    }
    return WindowHeaderBar(
      height: height,
      backdropOpacity: backdropOpacity,
      onDragStart: desktopWindow.startDragging,
      onActionsWidthChanged: desktopWindow.setCaptionButtonsWidth,
      // `native` answers title-bar double clicks on macOS by the system setting.
      onDoubleTap: system.isMacOS ? null : caption.toggleMaximized,
      leading: leading,
      center: center,
      title: system.isMacOS
          ? Text(appTitle(developerBuild: ref.watch(isDeveloperBuildProvider)))
          : null,
      actions: system.isMacOS
          ? null
          : WindowHeaderActions(
              state: caption,
              onPin: caption.togglePin,
              onMinimize: desktopWindow.minimize,
              onMaximize: caption.toggleMaximized,
              onClose: () {
                ref.read(systemActionProvider.notifier).handleClose();
              },
            ),
    );
  }
}

class WindowHeaderBar extends StatelessWidget {
  const WindowHeaderBar({
    super.key,
    required this.height,
    required this.onDragStart,
    this.onActionsWidthChanged,
    this.onDoubleTap,
    this.backdropOpacity,
    this.leading,
    this.center,
    this.title,
    this.actions,
  });

  final double height;
  final VoidCallback onDragStart;
  final ValueChanged<double>? onActionsWidthChanged;
  final VoidCallback? onDoubleTap;
  final double? backdropOpacity;
  final Widget? leading;
  final Widget? center;
  final Widget? title;
  final Widget? actions;

  Widget _buildActionsSlot(BuildContext context, ColorScheme colorScheme) {
    return _WidthListener(
      onChanged: onActionsWidthChanged,
      child: ButtonTheme(
        // Caption buttons answer a pointer as the system's do.
        data: ButtonThemeData(
          icon: ButtonStyle(
            tapTargetSize: TapTargetSize.shrinkWrap,
            minimumSize: getCaptionButtonSize(height),
            maximumSize: getCaptionButtonSize(height),
            padding: EdgeInsets.zero,
            shape: AppShape.none,
            foregroundColor: WidgetStatePropertyAll(colorScheme.onSurface),
            overlayColor: WidgetStateProperty.fromMap({
              WidgetState.pressed: colorScheme.onSurfaceVariant.opacity10,
              WidgetState.hovered: colorScheme.onSurfaceVariant.withValues(
                alpha: 0.08,
              ),
              WidgetState.focused: colorScheme.onSurfaceVariant.opacity10,
            }),
            pressLook: PressLook.none,
          ),
        ),
        child: actions!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final backdropOpacity = this.backdropOpacity;
    final chromeColor = backdropOpacity != null
        ? colorScheme.chromeSurface.withValues(alpha: backdropOpacity)
        : colorScheme.chromeSurface;
    final dragSurface = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (_) {
        onDragStart();
      },
      onDoubleTap: onDoubleTap,
      child: ColoredBox(color: chromeColor),
    );
    return Surface(
      color: backdropOpacity != null ? Colors.transparent : colorScheme.surface,
      shape: Border(
        bottom: BorderSide(color: colorScheme.irisHairline, width: 1),
      ),
      child: SizedBox(
        height: height,
        child: leading != null || center != null
            ? ColoredBox(
                color: chromeColor,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?leading,
                    Expanded(
                      child: Stack(
                        alignment: AlignmentDirectional.center,
                        children: [
                          Positioned.fill(child: dragSurface),
                          if (center != null)
                            Align(
                              alignment: AlignmentDirectional.center,
                              child: center!,
                            ),
                        ],
                      ),
                    ),
                    if (actions != null)
                      _buildActionsSlot(context, colorScheme),
                  ],
                ),
              )
            : Stack(
                alignment: AlignmentDirectional.center,
                children: [
                  Positioned.fill(child: dragSurface),
                  if (title != null)
                    Positioned.fill(
                      child: IgnorePointer(child: Center(child: title)),
                    ),
                  if (actions != null)
                    Positioned(
                      top: 0,
                      bottom: 0,
                      right: 0,
                      child: _buildActionsSlot(context, colorScheme),
                    ),
                ],
              ),
      ),
    );
  }
}

class _WidthListener extends SingleChildRenderObjectWidget {
  const _WidthListener({required this.onChanged, required super.child});

  final ValueChanged<double>? onChanged;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderWidthListener(onChanged);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderWidthListener renderObject,
  ) {
    renderObject.onChanged = onChanged;
  }
}

class _RenderWidthListener extends RenderProxyBox {
  _RenderWidthListener(this.onChanged);

  ValueChanged<double>? onChanged;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final width = size.width;
    final onChanged = this.onChanged;
    if (onChanged == null || width == _reported) {
      return;
    }
    _reported = width;
    WidgetsBinding.instance.addPostFrameCallback((_) => onChanged(width));
  }
}

class WindowHeaderActions extends StatelessWidget {
  const WindowHeaderActions({
    super.key,
    required this.state,
    required this.onPin,
    required this.onMinimize,
    required this.onMaximize,
    required this.onClose,
  });

  final ValueListenable<WindowCaptionState> state;
  final VoidCallback onPin;
  final VoidCallback onMinimize;
  final VoidCallback onMaximize;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return ValueListenableBuilder(
      valueListenable: state,
      builder: (_, state, _) {
        final (maximizeGlyph, maximizeTooltip) = switch (state) {
          WindowCaptionState(isFullScreen: true) => (
            CaptionGlyph.restore,
            appLocalizations.exitFullScreen,
          ),
          WindowCaptionState(isMaximized: true) => (
            CaptionGlyph.restore,
            appLocalizations.unmaximize,
          ),
          _ => (CaptionGlyph.maximize, appLocalizations.maximize),
        };
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: IconButton(
                tooltip: state.isPinned
                    ? appLocalizations.unpinWindow
                    : appLocalizations.pinWindow,
                style: const ButtonStyle(
                  shape: AppShape.circle,
                  minimumSize: Size.zero,
                  maximumSize: Size.infinite,
                  iconSize: pinIconSize,
                ),
                onPressed: onPin,
                icon: AnimatedGlyph(
                  glyph: AppGlyphs.pin,
                  filled: state.isPinned,
                ),
              ),
            ),
            IconButton(
              tooltip: appLocalizations.minimize,
              onPressed: onMinimize,
              icon: const CaptionIcon(CaptionGlyph.minimize),
            ),
            IconButton(
              tooltip: maximizeTooltip,
              onPressed: onMaximize,
              icon: CaptionIcon(maximizeGlyph),
            ),
            IconButton(
              tooltip: appLocalizations.close,
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  final active =
                      states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.pressed);
                  return active ? context.colorScheme.error : null;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  final active =
                      states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.pressed);
                  return active ? context.colorScheme.onError : null;
                }),
                overlayColor: WidgetStateProperty.resolveWith((states) {
                  return states.contains(WidgetState.pressed)
                      ? context.colorScheme.onError.opacity12
                      : Colors.transparent;
                }),
              ),
              onPressed: onClose,
              icon: const CaptionIcon(CaptionGlyph.close),
            ),
          ],
        );
      },
    );
  }
}
