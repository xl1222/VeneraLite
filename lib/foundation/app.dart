import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:venera_lite/foundation/history.dart';

import 'appdata.dart';
import 'crown.dart';
import 'favorites.dart';
import 'local.dart';
import 'screen_info.dart';

export "widget_utils.dart";
export "context.dart";

class _App {
  final version = "1.10.5";

  /// 向漫画源声明的"能力版本"。
  ///
  /// 漫画源生态以上游 Venera 的版本号为基准(源的 `minAppVersion`、JS 侧的
  /// `appVersion` 全局函数都是按上游版本写的)。本分支的版本号已与上游 1.10
  /// 基线对齐,所以这里与 [version] 保持一致;保留独立字段是为了以后版本号
  /// 再次重排时,源兼容面不用跟着动。
  final sourceCompatVersion = "1.10.5";

  bool get isAndroid => Platform.isAndroid;

  bool get isIOS => Platform.isIOS;

  bool get isMobile => Platform.isAndroid || Platform.isIOS;

  /// Whether the device has a very small screen (e.g. smartwatch like
  /// OPPO Watch / Xiaomi Watch). Used to apply a compact layout and
  /// reduce memory footprint on old wearable devices.
  bool get isSmallScreen {
    final view = PlatformDispatcher.instance.views.first;
    final logical = view.physicalSize / view.devicePixelRatio;
    return logical.width < 300 || logical.height < 400;
  }

  /// 屏幕形态信息,由原生 `Configuration.isScreenRound()` 提供。
  /// 首帧渲染前(App.init)已完成探测。
  ScreenInfo screenInfo = ScreenInfo.unknown;

  /// 是否为圆形表盘(三星 Galaxy Watch4 Classic 等)。
  /// 圆屏上矩形布局的四角会被表盘边缘裁掉,需要收进内接安全区。
  bool get isRoundScreen => screenInfo.isRound;

  /// 把用户设置(`screenShape`: auto / round / square)叠加到自动识别结果上。
  ///
  /// 自动识别已经是三级取证,这里只是给识别错误的设备留一个手动出口。
  /// 必须在 [initComponents] 的数据读取之后调用,首帧才能拿到正确形态。
  void applyScreenShapeSetting() {
    final shape = appdata.settings['screenShape'];
    final target = switch (shape) {
      'round' => true,
      'square' => false,
      _ => null,
    };
    if (target == null) {
      screenInfo = screenInfo.copyWithShape(
        isRound: screenInfo.detectedRound,
      );
    } else {
      screenInfo = screenInfo.copyWithShape(isRound: target, overridden: true);
    }
  }

  // Whether the app has been initialized.
  // If current Isolate is main Isolate, this value is always true.
  bool isInitialized = false;

  Locale get locale {
    Locale deviceLocale = PlatformDispatcher.instance.locale;
    if (deviceLocale.languageCode == "zh" &&
        deviceLocale.scriptCode == "Hant") {
      deviceLocale = const Locale("zh", "TW");
    }
    if (appdata.settings['language'] != 'system') {
      return Locale(
        appdata.settings['language'].split('-')[0],
        appdata.settings['language'].split('-')[1],
      );
    }
    return deviceLocale;
  }

  late String dataPath;
  late String cachePath;
  String? externalStoragePath;

  final rootNavigatorKey = GlobalKey<NavigatorState>();

  GlobalKey<NavigatorState>? mainNavigatorKey;

  BuildContext get rootContext => rootNavigatorKey.currentContext!;

  final Appdata data = appdata;

  final HistoryManager history = HistoryManager();

  final LocalFavoritesManager favorites = LocalFavoritesManager();

  final LocalManager local = LocalManager();

  void rootPop() {
    rootNavigatorKey.currentState?.maybePop();
  }

  void pop() {
    if (rootNavigatorKey.currentState?.canPop() ?? false) {
      rootNavigatorKey.currentState?.pop();
    } else if (mainNavigatorKey?.currentState?.canPop() ?? false) {
      mainNavigatorKey?.currentState?.pop();
    }
  }

  Future<void> init() async {
    // 首帧渲染前完成屏幕形态探测(圆屏/手表),供布局分支使用。
    if (isAndroid) {
      screenInfo = await ScreenInfo.detect();
    }
    cachePath = (await getApplicationCacheDirectory()).path;
    dataPath = (await getApplicationSupportDirectory()).path;
    if (isAndroid) {
      externalStoragePath = (await getExternalStorageDirectory())!.path;
    }
    isInitialized = true;
  }

  Future<void> initComponents() async {
    await Future.wait([
      data.init(),
      history.init(),
      favorites.init(),
      local.init(),
    ]);
    // 设置数据已就绪,把"屏幕形态"的强制覆盖叠加上去(首帧渲染前完成)。
    if (isAndroid) {
      applyScreenShapeSetting();
      await Crown.init();
    }
  }

  Function? _forceRebuildHandler;

  void registerForceRebuild(Function handler) {
    _forceRebuildHandler = handler;
  }

  void forceRebuild() {
    _forceRebuildHandler?.call();
  }
}

// ignore: non_constant_identifier_names
final App = _App();
