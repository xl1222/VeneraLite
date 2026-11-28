import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'app.dart';

// 圆形表盘安全区几何推导。
//
// 圆屏铺满渲染时内容按表盘直径布局,四角随之被圆弧裁切。贴顶/贴底的横带、
// 角落里的悬浮按钮不能跟着被切,必须按圆弧内收到安全区内。
//
// 计算全部在"逻辑尺寸"下进行:小屏适配把 MediaQuery.size 放大后再整体缩放,
// 放大量与缩回量互相抵消,逻辑图上的圆仍然是圆,因此
// `MediaQuery.size.shortestSide / 2` 就是表盘半径,无需再换算物理尺寸。

/// 表盘逻辑半径。圆屏铺满时,逻辑尺寸的短边即表盘直径。
double _radius(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide / 2;

/// 一条贴顶(或贴底)、高度为 [bandHeight] 的水平横带,两端需要内收多少逻辑 dp。
///
/// 横带的水平中心线距圆心 dy,该高度上的可用半宽 = sqrt(R² - dy²),
/// 内收量即 R 与可用半宽之差。返回 0 表示该横带本来就完全落在圆内。
double roundBandSideInset(BuildContext context, double bandHeight) {
  if (!App.isRoundScreen) return 0;
  final r = _radius(context);
  if (r <= 0) return 0;
  final dy = r - bandHeight / 2;
  if (dy <= 0 || dy >= r) return 0;
  final halfWidth = math.sqrt(r * r - dy * dy);
  return (r - halfWidth + 2).clamp(0.0, r);
}

/// 贴在表盘任一角落、边长为 [size] 的控件(悬浮按钮等)需要沿对角线内移多少逻辑 dp。
///
/// 角落控件中心到圆心的距离是对角线方向,超出 R - size/2 的部分按 45° 分摊到两条边。
double roundCornerInset(
  BuildContext context,
  double size, {
  double margin = 16,
}) {
  if (!App.isRoundScreen) return 0;
  final r = _radius(context);
  if (r <= 0) return 0;
  final centerDist = (r - margin - size / 2) * math.sqrt2;
  final maxDist = r - size / 2;
  if (centerDist <= maxDist) return 0;
  return (centerDist - maxDist) / math.sqrt2 + 2;
}
