import 'dart:async';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:venera_lite/components/components.dart';
import 'package:venera_lite/foundation/log.dart';
import 'package:venera_lite/pages/auth_page.dart';
import 'package:venera_lite/pages/main_page.dart';
import 'package:venera_lite/utils/io.dart';
import 'foundation/app.dart';
import 'foundation/appdata.dart';
import 'init.dart';

void main(List<String> args) {
  overrideIO(() {
    runZonedGuarded(() async {
      WidgetsFlutterBinding.ensureInitialized();
      await init();
      runApp(const MyApp());
    }, (error, stack) {
      Log.error("Unhandled Exception", error, stack);
    });
  });
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    App.registerForceRebuild(forceRebuild);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    WidgetsBinding.instance.addObserver(this);
    checkUpdates();
    super.initState();
  }

  bool isAuthPageActive = false;

  OverlayEntry? hideContentOverlay;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!App.isMobile || !appdata.settings['authorizationRequired']) {
      return;
    }
    if (state == AppLifecycleState.inactive && hideContentOverlay == null) {
      hideContentOverlay = OverlayEntry(
        builder: (context) {
          return Positioned.fill(
            child: Container(
              width: double.infinity,
              height: double.infinity,
              color: App.rootContext.colorScheme.surface,
            ),
          );
        },
      );
      Overlay.of(App.rootContext).insert(hideContentOverlay!);
    } else if (hideContentOverlay != null &&
        state == AppLifecycleState.resumed) {
      hideContentOverlay!.remove();
      hideContentOverlay = null;
    }
    if (state == AppLifecycleState.hidden &&
        !isAuthPageActive &&
        !IO.isSelectingFiles) {
      isAuthPageActive = true;
      App.rootContext.to(
        () => AuthPage(
          onSuccessfulAuth: () {
            App.rootContext.pop();
            isAuthPageActive = false;
          },
        ),
      );
    }
    super.didChangeAppLifecycleState(state);
  }

  void forceRebuild() {
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
    setState(() {});
  }

  Color translateColorSetting() {
    return switch (appdata.settings['color']) {
      'red' => Colors.red,
      'pink' => Colors.pink,
      'purple' => Colors.purple,
      'green' => Colors.green,
      'orange' => Colors.orange,
      'blue' => Colors.blue,
      'yellow' => Colors.yellow,
      'cyan' => Colors.cyan,
      _ => Colors.blue,
    };
  }

  ThemeData getTheme(
    Color primary,
    Color? secondary,
    Color? tertiary,
    Brightness brightness,
  ) {
    return ThemeData(
      colorScheme: SeedColorScheme.fromSeeds(
        primaryKey: primary,
        secondaryKey: secondary,
        tertiaryKey: tertiary,
        brightness: brightness,
        tones: FlexTones.vividBackground(brightness),
      ),
      // 小屏老设备(Adreno 304 弱 GPU):关闭 Material 阴影(省 GPU)、
      // 用更轻量的页面转场动画(减少卡顿)。
      shadowColor: App.isSmallScreen ? Colors.transparent : null,
      pageTransitionsTheme: App.isSmallScreen
          ? const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
                TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
              },
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget home;
    if (appdata.settings['authorizationRequired']) {
      home = AuthPage(
        onSuccessfulAuth: () {
          App.rootContext.toReplacement(() => const MainPage());
        },
      );
    } else {
      home = const MainPage();
    }
    return DynamicColorBuilder(builder: (light, dark) {
      Color? primary, secondary, tertiary;
      if (appdata.settings['color'] != 'system' ||
          light == null ||
          dark == null) {
        primary = translateColorSetting();
      } else {
        primary = light.primary;
        secondary = light.secondary;
        tertiary = light.tertiary;
      }
      return MaterialApp(
        title: "VeneraLite",
        home: home,
        debugShowCheckedModeBanner: false,
        theme: getTheme(primary, secondary, tertiary, Brightness.light),
        navigatorKey: App.rootNavigatorKey,
        darkTheme: getTheme(primary, secondary, tertiary, Brightness.dark),
        themeMode: switch (appdata.settings['theme_mode']) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system
        },
        color: Colors.transparent,
        localizationsDelegates: [
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        locale: () {
          var lang = appdata.settings['language'];
          if (lang == 'system') {
            return null;
          }
          return switch (lang) {
            'zh-CN' => const Locale('zh', 'CN'),
            'zh-TW' => const Locale('zh', 'TW'),
            'en-US' => const Locale('en'),
            _ => null
          };
        }(),
        supportedLocales: const [
          Locale('zh', 'CN'),
          Locale('zh', 'TW'),
          Locale('en'),
        ],
        builder: (context, widget) {
          ErrorWidget.builder = (details) {
            Log.error("Unhandled Exception",
                "${details.exception}\n${details.stack}");
            return Material(
              child: Center(
                child: Text(details.exception.toString()),
              ),
            );
          };
          if (widget != null) {
            /// 如果无法检测到状态栏高度设定指定高度
            /// https://github.com/flutter/flutter/issues/161086
            var isPaddingCheckError =
                MediaQuery.of(context).viewPadding.top <= 0 ||
                MediaQuery.of(context).viewPadding.top > 200;

            // 圆屏手表没有状态栏,viewPadding 为 0 属正常,补 15dp 反而让内容偏离圆心。
            if (isPaddingCheckError && Platform.isAndroid && !App.isRoundScreen) {
              widget = MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    viewPadding: const EdgeInsets.only(
                      top: 15,
                      bottom: 15,
                    ),
                    padding: const EdgeInsets.only(
                      top: 15,
                      bottom: 15,
                    ),
                  ),
                  child: widget);
            }

            widget = OverlayWidget(widget);
            Widget result = Material(
              child: widget,
            );
            // 小屏设备(如 201x238dp 智能手表):整体缩放适配,避免手机版布局溢出。
            if (App.isSmallScreen) {
              result = _SmallScreenScaler(child: result);
            }
            return result;
          }
          throw ('widget is null');
        },
      );
    });
  }
}

/// 小屏设备(智能手表 201x238dp 等)整体缩放适配:
/// 布局按放大后的逻辑尺寸计算,再整体缩小显示,避免手机版布局在窄屏上溢出。
///
/// 圆形表盘(三星 Galaxy Watch4 Classic 450x450 圆屏等)额外铺满整个表盘:
/// 内容按表盘直径渲染,四角随圆弧自然裁切,不再缩成"圆中的小方框"。
/// 顶栏这类必须可点的控件由 Appbar 自己按圆弧几何内收,不受裁切影响。
/// 方屏/圆角矩形设备(OPPO Watch 等)行为不变。
class _SmallScreenScaler extends StatelessWidget {
  const _SmallScreenScaler({required this.child});

  final Widget child;

  /// 圆屏内容占表盘直径的比例。1.0 = 完全铺满,四角被圆弧裁切。
  /// 0.94 = 相对铺满再收 6%,四周留出一点表盘黑边,内容不顶到弧线。
  static const _roundWidthRatio = 0.94;
  static const _roundHeightRatio = 0.94;

  /// 圆屏布局基线宽度(dp)。
  /// 方屏按 360dp 手机版布局,圆屏屏小而窄,用 320dp 让整体缩放比更大、字号更可读。
  static const _roundBaseWidth = 320.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isRound = App.isRoundScreen;
    final diameter = mq.size.shortestSide;
    // 圆屏铺满整个表盘,方屏用整屏。
    final availableWidth =
        isRound ? diameter * _roundWidthRatio : mq.size.width;
    final availableHeight =
        isRound ? diameter * _roundHeightRatio : mq.size.height;
    final baseWidth = isRound ? _roundBaseWidth : 360.0;
    // 按基线宽度计算缩放比,留 2% 余量防止边缘裁剪。
    final scale = (availableWidth / baseWidth).clamp(0.4, 0.85) * 0.98;
    final scaledSize =
        Size(availableWidth / scale, availableHeight / scale);
    // 圆屏居中(上下留白对称),方屏顶部对齐保留底部空间。
    final alignment = isRound ? Alignment.center : Alignment.topCenter;
    return OverflowBox(
      alignment: alignment,
      minWidth: 0,
      maxWidth: scaledSize.width,
      maxHeight: scaledSize.height,
      child: Transform.scale(
        scale: scale,
        alignment: alignment,
        child: MediaQuery(
          data: mq.copyWith(
            size: scaledSize,
            textScaler: const TextScaler.linear(1.0),
          ),
          child: child,
        ),
      ),
    );
  }
}
