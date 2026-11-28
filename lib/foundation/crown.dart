import 'dart:async';
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'appdata.dart';
import 'log.dart';

/// 手表旋转表冠(rotary encoder)输入支持。
///
/// 原生侧拦截 `SOURCE_ROTARY_ENCODER` 的 `ACTION_SCROLL`(以及部分厂商把表冠
/// 映射成的方向键),把转动量归一化成"档"送到 Dart。消费分两级:
///
/// 1. **独占消费者**:阅读器画廊模式注册回调,直接翻页(复用音量键那套
///    `toNextPage/toPrevPage` 逻辑,跨章节也能连翻),返回 false 表示不处理;
/// 2. **通用滚动**:没有消费者(或消费者放弃)时,在屏幕中心注入
///    `PointerScrollEvent` —— 等同于鼠标滚轮,任何 `Scrollable`(漫画列表、
///    搜索页、设置页、章节页)都能直接滚动,无需逐页接线。
class Crown {
  Crown._();

  static const _channel = EventChannel("venera/crown");

  /// 虚拟设备 id(signal 事件不跟踪指针状态,固定值即可)。
  static const int _deviceId = 1002;

  /// 灵敏度档位(slow / normal / fast)对应的每档滚动像素。
  static const List<double> _sensitivityPixels = [34, 56, 88];

  /// 合帧窗口:窗口内到达的所有档位合并成一条滚轮事件。
  ///
  /// 表冠在快速转动时能到 30 档/秒,逐条注入会让 Scrollable 每档都走一次
  /// hit test + 一次位移,既浪费帧预算,滚动起来也是一顿一顿的。
  static const int _mergeWindowMs = 16;

  /// 加速阈值(档/秒)与倍率。慢转保持 1x(精确),快转放大(长列表扫得快)。
  static const double _accelStart = 14;
  static const double _accelFull = 34;
  static const double _accelMidFactor = 1.6;
  static const double _accelFullFactor = 2.4;

  static StreamSubscription<dynamic>? _subscription;

  /// 独占消费者:返回 true 表示已消费,false 表示交回通用滚动。
  static bool Function(int direction)? _consumer;

  /// 是否启用表冠滚动。
  static bool enabled = true;

  /// 是否反转方向(不同厂商的 AXIS_SCROLL 正向不一致)。
  static bool reverse = false;

  /// 灵敏度:0 慢 / 1 正常 / 2 快。
  static int sensitivity = 1;

  static bool _started = false;

  /// 本次运行累计收到的档数,用于设置页展示与排障。
  static int notchCount = 0;

  // ---- 速度估计(仅用于通用滚动的加速) ----
  static final Stopwatch _clock = Stopwatch()..start();
  static int _lastEventMs = 0;
  static double _velocity = 0; // 档/秒,指数平滑

  // ---- 合帧缓冲 ----
  static Timer? _flushTimer;
  static double _pendingScroll = 0;

  /// 一档表冠对应的滚动像素(已套用灵敏度)。
  static double get pixelsPerNotch {
    final index = sensitivity.clamp(0, _sensitivityPixels.length - 1);
    return _sensitivityPixels[index];
  }

  static Future<void> init() async {
    readSettings();
    if (_started) {
      return;
    }
    _started = true;
    _subscription ??= _channel.receiveBroadcastStream().listen(
      _onRawEvent,
      onError: (e) {
        Log.error("Crown", "Crown event error: $e");
      },
    );
  }

  /// 设置项变更后调用,无需重启。
  static void readSettings() {
    enabled = appdata.settings['crownScroll'] ?? true;
    reverse = appdata.settings['crownReverse'] ?? false;
    // 设置页的选择项存的是字符串,这里兼容一下 int/String 两种形态。
    final rawSensitivity = appdata.settings['crownSensitivity'];
    sensitivity = rawSensitivity is int
        ? rawSensitivity
        : int.tryParse("$rawSensitivity") ?? 1;
  }

  /// 注册/注销独占消费者。
  static void registerConsumer(bool Function(int direction)? consumer) {
    _consumer = consumer;
  }

  /// 只在当前消费者仍是它自己时才清空,避免新页面已经注册却被旧页面退出时误清。
  static void unregisterConsumer(bool Function(int direction)? consumer) {
    if (_consumer == consumer) {
      _consumer = null;
    }
  }

  static void _onRawEvent(dynamic value) {
    if (!enabled) {
      return;
    }
    final raw = value is num ? value.toDouble() : 0.0;
    if (raw == 0 || raw.isNaN || raw.isInfinite) {
      return;
    }

    // 1. 还原档数。部分设备快转时一次 ACTION_SCROLL 会报 2~3,直接按
    //    "方向 + 1 档"处理会明显掉档;调得慢的设备每档只报 0.25/0.5,
    //    这种分数值仍然算作 1 档,免得慢转时"转半天不动"。
    final magnitude = raw.abs();
    final notches = (magnitude >= 1 ? magnitude.round() : 1).clamp(1, 12);
    final sign = raw > 0 ? 1 : -1;
    final direction = reverse ? -sign : sign;

    notchCount += notches;

    // 2. 独占消费者优先(阅读器画廊模式翻页)。
    final consumer = _consumer;
    if (consumer != null) {
      var handled = 0;
      for (var i = 0; i < notches; i++) {
        if (!consumer(direction)) {
          break;
        }
        handled++;
      }
      if (handled > 0) {
        return;
      }
    }

    // 3. 通用滚动:套上加速倍率后进合帧缓冲。
    final factor = _accelerationFactor(notches);
    _queueScroll(direction * notches * pixelsPerNotch * factor);
  }

  /// 根据转动间隔估计速度,快转时放大步进。间隔超过 350ms 视为新的一轮。
  static double _accelerationFactor(int notches) {
    final now = _clock.elapsedMilliseconds;
    final interval = now - _lastEventMs;
    _lastEventMs = now;

    if (interval <= 0 || interval > 350) {
      _velocity = 0;
    } else {
      // 一条事件可能代表多档,按档数折算瞬时速度
      final instant = notches * 1000.0 / interval;
      _velocity = _velocity * 0.5 + instant * 0.5;
    }

    if (_velocity >= _accelFull) {
      return _accelFullFactor;
    }
    if (_velocity >= _accelStart) {
      return _accelMidFactor;
    }
    return 1.0;
  }

  /// 把滚动量攒进 16ms 窗口,窗口结束时一次性注入,避免逐档抖动。
  static void _queueScroll(double dy) {
    _pendingScroll += dy;
    if (_flushTimer != null) {
      return;
    }
    _flushTimer = Timer(const Duration(milliseconds: _mergeWindowMs), () {
      _flushTimer = null;
      final pending = _pendingScroll;
      _pendingScroll = 0;
      if (pending != 0) {
        _injectScroll(pending);
      }
    });
  }

  /// 往屏幕中心注入一条滚轮信号,交给命中到的 `Scrollable` 处理。
  static void _injectScroll(double dy) {
    final view = PlatformDispatcher.instance.implicitView;
    if (view == null) {
      return;
    }
    final logical = view.physicalSize / view.devicePixelRatio;
    if (logical.isEmpty) {
      return;
    }
    GestureBinding.instance.handlePointerEvent(
      PointerScrollEvent(
        viewId: view.viewId,
        device: _deviceId,
        position: Offset(logical.width / 2, logical.height / 2),
        scrollDelta: Offset(0, dy),
        kind: PointerDeviceKind.mouse,
      ),
    );
  }
}
