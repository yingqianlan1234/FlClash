import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/launch.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/config.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/iris_theme.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:native/window.dart';

part 'window_header.dart';

const _windowGeometryDelay = Duration(milliseconds: 120);

class WindowManager extends ConsumerStatefulWidget {
  final Widget child;

  /// A request to quit from outside the window, such as SIGTERM from `kill`
  /// or the session ending; exits like the tray's quit.
  final Stream<ProcessSignal>? terminateSignals;

  const WindowManager({super.key, this.terminateSignals, required this.child});

  @override
  ConsumerState<WindowManager> createState() => _WindowContainerState();
}

class _WindowContainerState extends ConsumerState<WindowManager>
    with WindowListener {
  Timer? _windowGeometryTimer;
  StreamSubscription<ProcessSignal>? _terminateSubscription;
  int _windowGeometryRevision = 0;
  int _windowBlurRevision = 0;

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(appSettingProvider.select((state) => state.autoLaunch), (
      prev,
      next,
    ) {
      if (prev != next) {
        debouncer.call(FunctionTag.autoLaunch, () {
          autoLaunch?.updateStatus(next);
        });
      }
    });
    ref.listenManual(windowBlurRequestProvider, (prev, next) {
      if (prev != next) {
        unawaited(_applyWindowBlur(next));
      }
    }, fireImmediately: true);
    desktopWindow.addListener(this);
    _terminateSubscription = widget.terminateSignals?.listen(
      (_) => unawaited(onWindowShouldTerminate()),
    );
  }

  Future<void> _applyWindowBlur(WindowBlurRequest request) async {
    final port = windowPort;
    if (port == null) {
      return;
    }
    final revision = ++_windowBlurRevision;
    double? opacity;
    try {
      opacity = await port.setBlur(
        enabled: request.enabled,
        brightness: request.brightness,
        tint: request.tint,
      );
    } catch (error) {
      commonPrint.log(
        'Window blur failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
    }
    if (!mounted || revision != _windowBlurRevision) {
      return;
    }
    ref.read(windowBlurProvider.notifier).value = opacity;
  }

  @override
  void onWindowClose() async {
    await ref.read(systemActionProvider.notifier).handleClose();
    super.onWindowClose();
  }

  @override
  void onWindowScreensUnseen() {
    ref.read(screensSeenProvider.notifier).value = false;
  }

  @override
  void onWindowScreensSeen() {
    ref.read(screensSeenProvider.notifier).value = true;
  }

  /// Another launch, or a Dock reopen, asked for the window.
  @override
  void onWindowActivate() {
    super.onWindowActivate();
    unawaited(windowPort?.show());
  }

  @override
  Future<void> onWindowShouldTerminate() async {
    await ref.read(systemActionProvider.notifier).handleExit();
    super.onWindowShouldTerminate();
  }

  void _scheduleWindowGeometryCapture() {
    final revision = ++_windowGeometryRevision;
    _windowGeometryTimer?.cancel();
    _windowGeometryTimer = Timer(_windowGeometryDelay, () {
      _windowGeometryTimer = null;
      unawaited(_captureWindowGeometry(revision));
    });
  }

  Future<void> _captureWindowGeometry(int revision) async {
    final port = windowPort;
    if (port == null || !mounted) {
      return;
    }
    final current = ref.read(windowSettingProvider);
    WindowProps? geometry;
    try {
      geometry = await port.captureNormalGeometry(current);
    } catch (error) {
      commonPrint.log(
        'Window geometry capture failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      return;
    }
    if (!mounted || revision != _windowGeometryRevision || geometry == null) {
      return;
    }
    ref.read(windowSettingProvider.notifier).value = geometry;
  }

  void _invalidateWindowGeometryCapture() {
    _windowGeometryRevision++;
    _windowGeometryTimer?.cancel();
    _windowGeometryTimer = null;
  }

  @override
  void onWindowGeometryChanged() {
    super.onWindowGeometryChanged();
    _scheduleWindowGeometryCapture();
  }

  @override
  void onWindowMaximize() {
    _invalidateWindowGeometryCapture();
    super.onWindowMaximize();
    if (system.isWindows) {
      unawaited(desktopWindow.setRoundedCorners(false));
    }
  }

  @override
  void onWindowUnmaximize() {
    super.onWindowUnmaximize();
    if (system.isWindows) {
      unawaited(desktopWindow.setRoundedCorners(true));
    }
    _scheduleWindowGeometryCapture();
  }

  @override
  void onWindowEnterFullScreen() {
    _invalidateWindowGeometryCapture();
    super.onWindowEnterFullScreen();
  }

  @override
  void onWindowLeaveFullScreen() {
    super.onWindowLeaveFullScreen();
    _scheduleWindowGeometryCapture();
  }

  @override
  void onWindowMinimize() async {
    _invalidateWindowGeometryCapture();
    ref.read(storeActionProvider.notifier).savePreferencesDebounce();
    super.onWindowMinimize();
  }

  @override
  void onWindowRestore() {
    super.onWindowRestore();
    _scheduleWindowGeometryCapture();
  }

  @override
  void dispose() {
    _invalidateWindowGeometryCapture();
    unawaited(_terminateSubscription?.cancel());
    desktopWindow.removeListener(this);
    super.dispose();
  }
}

/// Takes no focus while the window is hidden; see .agents/architecture.md.
class HiddenWindowFocusGuard extends StatefulWidget {
  final ValueListenable<bool> shown;
  final Widget child;

  const HiddenWindowFocusGuard({
    super.key,
    required this.shown,
    required this.child,
  });

  @override
  State<HiddenWindowFocusGuard> createState() => _HiddenWindowFocusGuardState();
}

class _HiddenWindowFocusGuardState extends State<HiddenWindowFocusGuard> {
  final _node = FocusNode(
    debugLabel: 'HiddenWindowFocusGuard',
    canRequestFocus: false,
    skipTraversal: true,
  );
  FocusNode? _held;

  @override
  void initState() {
    super.initState();
    widget.shown.addListener(_onShownChanged);
  }

  @override
  void didUpdateWidget(HiddenWindowFocusGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shown != widget.shown) {
      oldWidget.shown.removeListener(_onShownChanged);
      widget.shown.addListener(_onShownChanged);
    }
  }

  @override
  void dispose() {
    widget.shown.removeListener(_onShownChanged);
    _node.dispose();
    super.dispose();
  }

  void _onShownChanged() {
    if (!widget.shown.value) {
      _held = _node.hasFocus ? FocusManager.instance.primaryFocus : null;
    } else {
      // The framework's restore on resume can precede the frame lifting the
      // exclusion and be refused.
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
    }
    setState(() {});
  }

  void _restore() {
    final held = _held;
    _held = null;
    if (!mounted || !widget.shown.value || held == null) {
      return;
    }
    if (held.context != null) {
      held.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.shown.value;
    return Focus(
      focusNode: _node,
      descendantsAreFocusable: shown,
      descendantsAreTraversable: shown,
      child: widget.child,
    );
  }
}
