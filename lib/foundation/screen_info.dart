import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/services.dart';

import 'log.dart';

/// 屏幕形态信息。
///
/// 主要用于圆形表盘设备(三星 Galaxy Watch4 Classic、Wear OS 系列等)的布局适配:
/// 矩形内容在圆屏上四角会被表盘边缘裁掉,需要把界面收进直径的安全区。
///
/// 自动识别在原生侧分三级取证(config / corner / resolution),Dart 侧在原生
/// 不可用时用同样的分辨率启发式兜底;最终结果可由用户设置强制覆盖。
class ScreenInfo {
  const ScreenInfo({
    required this.isRound,
    required this.isWatch,
    required this.widthPx,
    required this.heightPx,
    required this.density,
    bool? detectedRound,
    this.shapeSource = 'unknown',
    this.overridden = false,
  }) : _detectedRound = detectedRound;

  /// 最终生效的形态(已叠加用户覆盖)。
  final bool isRound;

  final bool? _detectedRound;

  /// 自动识别得到的原始结果(不含用户覆盖)。
  bool get detectedRound => _detectedRound ?? isRound;

  /// 自动判定的取证来源:config / corner / resolution / dart / unknown。
  final String shapeSource;

  /// 是否被用户设置强制覆盖(自动识别结果被忽略)。
  final bool overridden;

  /// 是否为手表设备(`android.hardware.type.watch`)。
  final bool isWatch;

  final int widthPx;
  final int heightPx;
  final double density;

  static const _channel = MethodChannel("venera/method_channel");

  static const unknown = ScreenInfo(
    isRound: false,
    isWatch: false,
    widthPx: 0,
    heightPx: 0,
    density: 1,
    detectedRound: false,
    shapeSource: 'unknown',
  );

  ScreenInfo copyWithShape({required bool isRound, bool overridden = false}) {
    return ScreenInfo(
      isRound: isRound,
      isWatch: isWatch,
      widthPx: widthPx,
      heightPx: heightPx,
      density: density,
      detectedRound: detectedRound,
      shapeSource: shapeSource,
      overridden: overridden,
    );
  }

  /// 查询屏幕形态。原生取不到时退回分辨率启发式判断。
  static Future<ScreenInfo> detect() async {
    final fallback = _fromView();
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        "getScreenInfo",
      );
      if (map == null) {
        return fallback;
      }
      final detected = map['isRound'] as bool? ?? fallback.detectedRound;
      return ScreenInfo(
        isRound: detected,
        isWatch: map['isWatch'] as bool? ?? fallback.isWatch,
        widthPx: (map['widthPx'] as num?)?.toInt() ?? fallback.widthPx,
        heightPx: (map['heightPx'] as num?)?.toInt() ?? fallback.heightPx,
        density: (map['density'] as num?)?.toDouble() ?? fallback.density,
        detectedRound: detected,
        shapeSource: map['shapeSource'] as String? ?? 'native',
      );
    } catch (e) {
      Log.error("ScreenInfo", "Failed to query native screen info: $e");
      return fallback;
    }
  }

  /// 兜底:物理分辨率近似 1:1 且尺寸落在手表区间。
  ///
  /// 不用"接近正方形就是圆屏"直接下结论 —— 方形手表的比例普遍是
  /// 402x476、368x448 这类 1.1~1.3,不会用 1:1;而圆表(三星 450/480、
  /// 华为 466、TicWatch 454)清一色 1:1。同时限定逻辑边长区间,
  /// 防止 1:1 的平板被误判。
  static ScreenInfo _fromView() {
    final views = PlatformDispatcher.instance.views;
    if (views.isEmpty) {
      return unknown;
    }
    final view = views.first;
    final physical = view.physicalSize;
    final dpr = view.devicePixelRatio;
    if (physical.isEmpty || dpr <= 0) {
      return unknown;
    }
    final w = physical.width;
    final h = physical.height;
    final minSide = math.min(w, h);
    final maxSide = math.max(w, h);
    final minSideDp = minSide / dpr;
    final watchLike = minSideDp >= 180 && minSideDp <= 560;
    final nearSquare = maxSide > 0 && watchLike && (maxSide - minSide) <= maxSide * 0.03;
    return ScreenInfo(
      isRound: nearSquare,
      isWatch: nearSquare,
      widthPx: physical.width.round(),
      heightPx: physical.height.round(),
      density: dpr,
      detectedRound: nearSquare,
      shapeSource: nearSquare ? 'dart-resolution' : 'dart',
    );
  }

  /// 供设置页展示的识别详情。
  String get debugDescription {
    final sourceText = switch (shapeSource) {
      'config' => '系统标志',
      'corner' => '圆角半径',
      'resolution' => '分辨率 1:1',
      'dart-resolution' => '分辨率 1:1(Dart 兜底)',
      _ => '默认(方屏)',
    };
    final overrideText = overridden ? '（已手动指定）' : '';
    return "${widthPx}x$heightPx @${density.toStringAsFixed(2)}x · "
        "$sourceText${isRound ? ' → 圆屏' : ' → 方屏'}$overrideText";
  }

  @override
  String toString() =>
      "ScreenInfo(round: $isRound, detected: $detectedRound, "
      "source: $shapeSource, overridden: $overridden, watch: $isWatch, "
      "${widthPx}x$heightPx, density: $density)";
}
