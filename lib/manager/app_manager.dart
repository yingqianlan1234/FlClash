import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/system_dns.dart';
import 'package:fl_clash/common/window.dart' as desktop;
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/mitm.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/icon.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:native/window.dart' show WindowListener, desktopWindow;

class AppStateManager extends ConsumerStatefulWidget {
  final Widget child;

  const AppStateManager({super.key, required this.child});

  @override
  ConsumerState<AppStateManager> createState() => _AppStateManagerState();
}

class _AppStateManagerState extends ConsumerState<AppStateManager>
    with WidgetsBindingObserver, WindowListener {
  bool _minimized = false;

  void _syncVisibility() {
    final visible = switch (WidgetsBinding.instance.lifecycleState) {
      null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => false,
    };
    ref.read(appVisibleProvider.notifier).shown =
        visible &&
        !_minimized &&
        (!system.isWindows || desktop.window!.shown.value);
  }

  @override
  void onWindowMinimize() {
    _minimized = true;
    _syncVisibility();
  }

  @override
  void onWindowRestore() {
    _minimized = false;
    _syncVisibility();
  }

  @override
  void onWindowMaximize() => onWindowRestore();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (system.isWindows) {
      desktopWindow.addListener(this);
      desktop.window!.shown.addListener(_syncVisibility);
    }
    // A desktop build started to the tray mounts while hidden, and a paused
    // render never runs a post-frame callback.
    scheduleMicrotask(() {
      if (mounted) {
        _syncVisibility();
      }
    });
    ref.listenManual(configProvider, (prev, next) {
      if (prev != next) {
        ref.read(storeActionProvider.notifier).savePreferencesDebounce();
      }
    });
    ref.listenManual(groupsProvider, (prev, next) {
      if (prev != next) {
        unawaited(precacheTargetIcons(next.map((group) => group.icon)));
      }
    }, fireImmediately: true);
    ref.listenManual(iconSetsProvider, (_, next) {
      if (next.value case final iconSets?) {
        unawaited(
          precacheTargetIcons(iconSets.map((iconSet) => iconSet.cover)),
        );
      }
    }, fireImmediately: true);
    ref.listenManual(needUpdateGroupsProvider, (prev, next) {
      if (prev != next) {
        ref.read(proxiesActionProvider.notifier).updateGroupsDebounce();
      }
    });
    ref.listenManual(suspendProvider, (prev, next) {
      if (prev != next) {
        ref.read(setupActionProvider.notifier).syncSuspend();
      }
    });
    ref.listenManual(ignoredInboundsProvider, (_, next) {
      if (next != null) {
        _showIgnoredInbounds(next);
      }
    });
    if (system.isMacOS && !developerBuild) {
      unawaited(restoreLegacySystemDns());
    }
  }

  @override
  void dispose() {
    if (system.isWindows) {
      desktop.window!.shown.removeListener(_syncVisibility);
      desktopWindow.removeListener(this);
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showIgnoredInbounds(IgnoredInboundsNotice notice) {
    dialogs.showBanner(
      currentAppLocalizations.ignoredInbounds(notice.count),
      level: BannerLevel.warning,
      onTap: () => _editProfile(notice.profileId),
    );
  }

  void _editProfile(int profileId) {
    final context = rootNavigatorKey.currentContext;
    final profile = ref.read(profilesProvider).getProfile(profileId);
    if (context == null || profile == null) {
      return;
    }
    unawaited(navigationPort?.editProfile(context, profile));
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState state) async {
    _syncVisibility();
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(locationPermissionsProvider.notifier).refresh());
      // A certificate removed meanwhile stops decryption before the next start.
      if (ref.read(patchClashConfigProvider).mitm.enable) {
        unawaited(ref.read(mitmTrustStateProvider.notifier).refresh());
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        ref.read(routeTrackerProvider.notifier).markResumed();
      });
    }
  }

  @override
  void didChangePlatformBrightness() {
    ref.read(themeActionProvider.notifier).updateBrightness();
  }

  @override
  Widget build(BuildContext context) {
    if (!system.isAndroid && !system.isWindows) return widget.child;
    return TickerMode(
      enabled: ref.watch(appVisibleProvider),
      child: widget.child,
    );
  }
}

class AppEnvManager extends ConsumerWidget {
  final Widget child;

  const AppEnvManager({super.key, required this.child});

  String? _bannerMessage({required bool developerBuild}) {
    if (developerBuild) {
      return 'DEVELOPER';
    }
    if (!globalState.isPre) {
      return null;
    }
    return kDebugMode ? 'DEBUG' : globalState.appEnv.toUpperCase();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = _bannerMessage(
      developerBuild: ref.watch(isDeveloperBuildProvider),
    );
    if (message == null) {
      return child;
    }
    return Banner(
      message: message,
      location: BannerLocation.topEnd,
      child: child,
    );
  }
}

class _TopPaddingRemoved extends StatelessWidget {
  const _TopPaddingRemoved({required this.removeTop, required this.child});

  final bool removeTop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      context: context,
      removeTop: removeTop,
      child: child,
    );
  }
}

class AppSidebarContainer extends ConsumerWidget {
  final Widget child;

  const AppSidebarContainer({super.key, required this.child});

  void _clearSideBarWidth(BuildContext context, WidgetRef ref) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted && ref.read(sideWidthProvider) != 0) {
        ref.read(sideWidthProvider.notifier).value = 0;
      }
    });
  }

  void _handleToPage(WidgetRef ref, PageLabel pageLabel) {
    final focusNode = FocusManager.instance.primaryFocus;
    final focusContext = focusNode?.context;
    final preserveNavigationFocus =
        focusContext?.findAncestorWidgetOfExactType<IrisTopNavStrip>() != null;
    ref.read(currentPageLabelProvider.notifier).toPage(pageLabel);
    if (!preserveNavigationFocus || focusNode == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (focusNode.context != null && focusNode.canRequestFocus) {
        focusNode.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigationState = ref.watch(navigationStateProvider);
    final navigationItems = navigationState.navigationItems;
    final viewMode = navigationState.viewMode;
    final currentIndex = navigationState.currentIndex;
    final backdropOpacity = ref.watch(windowBlurProvider);
    final page = SurfaceLevel.page.colorOf(context.colorScheme);
    final chrome = context.colorScheme.chromeSurface;
    final showsInlineTopNav =
        viewMode != ViewMode.mobile && !IrisTopNavScope.isProvided(context);
    final running = ref.watch(isStartProvider);
    final sensitiveActive = ref.watch(
      patchClashConfigProvider.select(
        (config) =>
            config.allowLan ||
            config.mitm.enable ||
            config.externalController != ExternalControllerStatus.close,
      ),
    );
    final version = ref.watch(versionProvider);
    final leadingInset = windowControlsOverSidebar(
      isMacOS: system.isMacOS,
      version: version,
    ).width;
    _clearSideBarWidth(context, ref);
    return Container(
      color: backdropOpacity != null ? Colors.transparent : page,
      child: Column(
        children: [
          if (showsInlineTopNav)
            IrisTopNavBar(
              brandTitle: appTitle(
                developerBuild: ref.watch(isDeveloperBuildProvider),
              ),
              running: running,
              leadingInset: leadingInset,
              backgroundColor: backdropOpacity != null
                  ? chrome.withValues(alpha: backdropOpacity)
                  : chrome,
              destinations: [
                for (final item in navigationItems)
                  IrisTopNavDestination(
                    label: item.label.label,
                    glyph: item.glyph,
                    badgeAlert:
                        item.label == PageLabel.tools && sensitiveActive,
                  ),
              ],
              selectedIndex: currentIndex,
              onSelected: (index) {
                _handleToPage(ref, navigationItems[index].label);
              },
            ),
          Expanded(
            child: ClipRect(
              child: _TopPaddingRemoved(
                removeTop: showsInlineTopNav,
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
