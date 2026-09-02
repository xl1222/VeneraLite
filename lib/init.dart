import 'dart:async';

import 'package:display_mode/display_mode.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_saf/flutter_saf.dart';
import 'package:rhttp/rhttp.dart';
import 'package:venera_lite/foundation/app.dart';
import 'package:venera_lite/foundation/cache_manager.dart';
import 'package:venera_lite/foundation/comic_source/comic_source.dart';
import 'package:venera_lite/foundation/js_engine.dart';
import 'package:venera_lite/foundation/log.dart';
import 'package:venera_lite/network/cookie_jar.dart';
import 'package:venera_lite/pages/comic_source_page.dart';
import 'package:venera_lite/pages/follow_updates_page.dart';
import 'package:venera_lite/pages/settings/settings_page.dart';
import 'package:venera_lite/utils/app_links.dart';
import 'package:venera_lite/utils/handle_text_share.dart';
import 'package:venera_lite/utils/opencc.dart';
import 'package:venera_lite/utils/tags_translation.dart';
import 'package:venera_lite/utils/translations.dart';
import 'foundation/appdata.dart';

extension _FutureInit<T> on Future<T> {
  /// Prevent unhandled exception
  ///
  /// A unhandled exception occurred in init() will cause the app to crash.
  Future<void> wait() async {
    try {
      await this;
    } catch (e, s) {
      Log.error("init", "$e\n$s");
    }
  }
}

Future<void> init() async {
  await App.init().wait();
  // 老设备(1GB 内存手表)缩小图片内存缓存,避免 OOM。
  if (App.isSmallScreen) {
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.maximumSize = 150;
    imageCache.maximumSizeBytes = 48 << 20; // 48 MB
  }
  try {
    // CookieJar/Rhttp 与数据/JS 初始化互不依赖,合并并行以缩短启动关键路径。
    var futures = [
      SingleInstanceCookieJar.createInstance(),
      Rhttp.init(),
      App.initComponents(),
      SAFTaskWorker().init().wait(),
      AppTranslation.init().wait(),
      TagsTranslation.readData().wait(),
      JsEngine().init().wait(),
      ComicSourceManager().init().wait(),
      OpenCC.init(),
    ];
    await Future.wait(futures);
  } catch (e, s) {
    Log.error("init", "$e\n$s");
  }
  var cacheLimit = appdata.settings['cacheSize'];
  // 小屏老设备(1GB 内存手表)限制磁盘缓存上限,避免占满小容量存储。
  if (App.isSmallScreen && (cacheLimit as num) > 256) {
    cacheLimit = 256;
  }
  CacheManager().setLimitSize(cacheLimit);
  _checkOldConfigs();
  if (App.isAndroid) {
    handleLinks();
    handleTextShare();
    // 小屏老设备(Adreno 304 弱 GPU)不启用高刷新率:省电、降低 GPU 负载。
    if (!App.isSmallScreen) {
      try {
        await FlutterDisplayMode.setHighRefreshRate();
      } catch(e) {
        Log.error("Display Mode", "Failed to set high refresh rate: $e");
      }
    }
  }
  FlutterError.onError = (details) {
    Log.error("Unhandled Exception", "${details.exception}\n${details.stack}");
  };
}

void _checkOldConfigs() {
  if (appdata.settings['searchSources'] == null) {
    appdata.settings['searchSources'] = ComicSource.all()
        .where((e) => e.searchPageData != null)
        .map((e) => e.key)
        .toList();
  }

  if (appdata.implicitData['webdavAutoSync'] == null) {
    var webdavConfig = appdata.settings['webdav'];
    if (webdavConfig is List &&
        webdavConfig.length == 3 &&
        webdavConfig.whereType<String>().length == 3) {
      appdata.implicitData['webdavAutoSync'] = true;
    } else {
      appdata.implicitData['webdavAutoSync'] = false;
    }
    appdata.writeImplicitData();
  }

  if (appdata.settings['comicSourceListUrl'].toString().contains("git.nyne.dev")) {
    // migrate to jsdelivr cdn
    appdata.settings['comicSourceListUrl'] = "https://cdn.jsdelivr.net/gh/venera-app/venera-configs@main/index.json";
    appdata.saveData();
  }
}

Future<void> _checkAppUpdates() async {
  var lastCheck = appdata.implicitData['lastCheckUpdate'] ?? 0;
  var now = DateTime.now().millisecondsSinceEpoch;
  if (now - lastCheck < 24 * 60 * 60 * 1000) {
    return;
  }
  appdata.implicitData['lastCheckUpdate'] = now;
  appdata.writeImplicitData();
  ComicSourcePage.checkComicSourceUpdate();
  if (appdata.settings['checkUpdateOnStart']) {
    await checkUpdateUi(false, true);
  }
}

void checkUpdates() {
  _checkAppUpdates();
  FollowUpdatesService.initChecker();
}
