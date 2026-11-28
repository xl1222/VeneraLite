package com.github.xl1222.venera_lite

import android.Manifest
import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.RoundedCorner
import android.view.WindowManager
import androidx.activity.result.ActivityResultCallback
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContract
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.documentfile.provider.DocumentFile
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.GeneratedPluginRegistrant
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.atomic.AtomicInteger

class MainActivity : FlutterFragmentActivity() {
    var volumeListen = VolumeListen()
    var listening = false

    private val storageRequestCode = 0x10
    private var storagePermissionRequest: ((Boolean) -> Unit)? = null

    private val nextLocalRequestCode = AtomicInteger()

    private val sharedTexts = ArrayList<String>()

    private var textShareHandler: ((String) -> Unit)? = null

    /// 旋转表冠事件出口(Dart 侧 Crown 模块订阅)。
    private var crownSink: EventChannel.EventSink? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (intent?.action == Intent.ACTION_SEND) {
            if (intent.type == "text/plain") {
                val text = intent.getStringExtra(Intent.EXTRA_TEXT)
                if (text != null)
                    handleSharedText(text)
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.action == Intent.ACTION_SEND) {
            if (intent.type == "text/plain") {
                val text = intent.getStringExtra(Intent.EXTRA_TEXT)
                if (text != null)
                    handleSharedText(text)
            }
        }
    }

    private fun handleSharedText(text: String) {
        if (textShareHandler != null) {
            textShareHandler?.invoke(text)
        } else {
            sharedTexts.add(text)
        }
    }

    private fun <I, O> startContractForResult(
        contract: ActivityResultContract<I, O>,
        input: I,
        callback: ActivityResultCallback<O>
    ) {
        val key = "activity_rq_for_result#${nextLocalRequestCode.getAndIncrement()}"
        val registry = activityResultRegistry
        var launcher: ActivityResultLauncher<I>? = null
        val observer = object : LifecycleEventObserver {
            override fun onStateChanged(source: LifecycleOwner, event: Lifecycle.Event) {
                if (Lifecycle.Event.ON_DESTROY == event) {
                    launcher?.unregister()
                    lifecycle.removeObserver(this)
                }
            }
        }
        lifecycle.addObserver(observer)
        val newCallback = ActivityResultCallback<O> {
            launcher?.unregister()
            lifecycle.removeObserver(observer)
            callback.onActivityResult(it)
        }
        launcher = registry.register(key, contract, newCallback)
        launcher.launch(input)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        GeneratedPluginRegistrant.registerWith(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "venera/method_channel"
        ).setMethodCallHandler { call, res ->
            when (call.method) {
                "getProxy" -> res.success(getProxy())
                "getScreenInfo" -> res.success(getScreenInfo())
                "setScreenOn" -> {
                    val set = call.argument<Boolean>("set") ?: false
                    if (set) {
                        window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    res.success(null)
                }

                "getDirectoryPath" -> {
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                    startContractForResult(ActivityResultContracts.StartActivityForResult(), intent) { activityResult ->
                        if (activityResult.resultCode != Activity.RESULT_OK) {
                            res.success(null)
                            return@startContractForResult
                        }
                        val pickedDirectoryUri = activityResult.data?.data
                        if (pickedDirectoryUri == null)
                            res.success(null)
                        else
                            onPickedDirectory(pickedDirectoryUri, res)
                    }
                }

                else -> res.notImplemented()
            }
        }

        val channel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, "venera/volume")
        channel.setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    listening = true
                    volumeListen.onUp = {
                        events.success(1)
                    }
                    volumeListen.onDown = {
                        events.success(2)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    listening = false
                }
            })

        val storageChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "venera/storage")
        storageChannel.setMethodCallHandler { _, res ->
            requestStoragePermission { result ->
                res.success(result)
            }
        }

        val selectFileChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "venera/select_file")
        selectFileChannel.setMethodCallHandler { req, res ->
            val mimeType = req.arguments<String>()
            openFile(res, mimeType!!)
        }

        val shareTextChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, "venera/text_share")
        shareTextChannel.setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    textShareHandler = {text ->
                        events.success(text)
                    }
                    if (sharedTexts.isNotEmpty()) {
                        for (text in sharedTexts) {
                            events.success(text)
                        }
                        sharedTexts.clear()
                    }
                }

                override fun onCancel(arguments: Any?) {
                    textShareHandler = null
                }
            })

        // 旋转表冠:Wear OS / 国产手表把表冠转动送成 SOURCE_ROTARY_ENCODER 的
        // ACTION_SCROLL,这里统一归一化成"每档一次 ±1"发给 Dart 侧 Crown 模块。
        val crownChannel =
            EventChannel(flutterEngine.dartExecutor.binaryMessenger, "venera/crown")
        crownChannel.setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    crownSink = events
                }

                override fun onCancel(arguments: Any?) {
                    crownSink = null
                }
            })
    }

    /// 上一次成功发出的表冠转动(用于吞掉同档重复事件)。
    private var crownLastMs = 0L
    private var crownLastDelta = 0.0

    /// 把表冠转动量发给 Dart。没有订阅者时返回 false,让事件继续走默认流程。
    ///
    /// 做两件事:
    /// - 轴值夹紧到 ±12,防止个别固件给出异常大的值把列表一次拉到底;
    /// - 10ms 内连发且数值完全相同的重复事件直接吞掉(部分三星固件每档会发两条,
    ///   表现为"转一格翻两页")。
    private fun emitCrown(delta: Double): Boolean {
        val sink = crownSink ?: return false
        if (delta == 0.0 || delta.isNaN() || delta.isInfinite()) {
            return false
        }
        val value = delta.coerceIn(-12.0, 12.0)
        val now = SystemClock.uptimeMillis()
        if (value == crownLastDelta && now - crownLastMs < 10) {
            crownLastMs = now
            return true
        }
        crownLastMs = now
        crownLastDelta = value
        sink.success(value)
        return true
    }

    /// 判断事件是否来自旋转表冠。
    ///
    /// 首选看 source 里的 ROTARY_ENCODER 标志;部分厂商(尤其是把表冠映射成
    /// 方向键的固件)不会在 KeyEvent 里带这个标志,再按输入设备能力兜一层。
    private fun isFromRotary(source: Int, deviceId: Int): Boolean {
        if ((source and InputDevice.SOURCE_ROTARY_ENCODER) ==
            InputDevice.SOURCE_ROTARY_ENCODER
        ) {
            return true
        }
        return try {
            InputDevice.getDevice(deviceId)
                ?.supportsSource(InputDevice.SOURCE_ROTARY_ENCODER) == true
        } catch (_: Throwable) {
            false
        }
    }

    override fun dispatchGenericMotionEvent(event: MotionEvent): Boolean {
        if (event.actionMasked == MotionEvent.ACTION_SCROLL &&
            isFromRotary(event.source, event.deviceId)
        ) {
            var delta = 0.0
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                delta = event.getAxisValue(MotionEvent.AXIS_SCROLL).toDouble()
            }
            if (delta == 0.0) {
                delta = event.getAxisValue(MotionEvent.AXIS_VSCROLL).toDouble()
            }
            if (emitCrown(delta)) {
                return true
            }
        }
        return super.dispatchGenericMotionEvent(event)
    }

    /// 屏幕形态信息。圆形表盘(三星 Galaxy Watch4 Classic 等)需要单独布局。
    ///
    /// 自动识别按可信度从高到低三级取证,任何一级命中即为圆屏:
    /// 1. `config`     —— `Configuration.isScreenRound()`(API 23+,系统标志,Wear OS 圆表必置位)
    /// 2. `corner`     —— API 31+ 圆角半径接近屏幕半径(部分厂商不置位系统标志,但会报圆角)
    /// 3. `resolution` —— 物理分辨率近似 1:1 且尺寸落在手表区间
    ///                    (方形手表普遍是 402x476 / 368x448 这类 1.1~1.3 比例,不会用 1:1)
    ///
    /// 三级都不命中才判方屏,避免把方形表误判成圆屏(那样会让界面缩进小圆里)。
    private fun getScreenInfo(): Map<String, Any> {
        val config = resources.configuration
        val metrics = resources.displayMetrics
        val widthPx = metrics.widthPixels
        val heightPx = metrics.heightPixels
        val density = if (metrics.density > 0f) metrics.density else 1f
        val minSide = minOf(widthPx, heightPx)
        val maxSide = maxOf(widthPx, heightPx)
        val minSideDp = minSide / density

        // 1. 系统标志(最权威)
        val configRound =
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && config.isScreenRound

        // 手表尺寸区间:太小的圆形图标区、太大的 1:1 平板都不该按圆表处理
        val watchLikeSize = minSideDp >= 180f && minSideDp <= 560f
        val nearSquare =
            maxSide > 0 && watchLikeSize && (maxSide - minSide) <= maxSide * 0.03f

        // 2. 圆角半径(API 31+)
        val cornerRound = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
                val insets = wm.currentWindowMetrics.windowInsets
                val rc = insets.getRoundedCorner(RoundedCorner.POSITION_TOP_LEFT)
                rc != null && rc.radius > 0 && rc.radius >= minSide * 0.35f
            } catch (_: Throwable) {
                false
            }
        } else {
            false
        }

        val (isRound, shapeSource) = when {
            configRound -> true to "config"
            nearSquare && cornerRound -> true to "corner"
            nearSquare -> true to "resolution"
            else -> false to "default"
        }

        return mapOf(
            "isRound" to isRound,
            "shapeSource" to shapeSource,
            "configRound" to configRound,
            "nearSquare" to nearSquare,
            "cornerRadius" to 0f,
            "isWatch" to packageManager.hasSystemFeature(PackageManager.FEATURE_WATCH),
            "widthPx" to widthPx,
            "heightPx" to heightPx,
            "density" to density.toDouble(),
            "densityDpi" to metrics.densityDpi,
            "widthDp" to config.screenWidthDp,
            "heightDp" to config.screenHeightDp
        )
    }

    private fun getProxy(): String {
        val host = System.getProperty("http.proxyHost")
        val port = System.getProperty("http.proxyPort")
        return if (host != null && port != null) {
            "$host:$port"
        } else {
            "No Proxy"
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        // 部分厂商把表冠转动映射成方向键,这里转成转动量,避免当成焦点移动
        // 把界面焦点带跑。KeyEvent 的 source 不一定带 ROTARY_ENCODER 标志,
        // 所以交给 isFromRotary 再按设备能力兜一层。
        if (event != null && isFromRotary(event.source, event.deviceId)) {
            when (keyCode) {
                KeyEvent.KEYCODE_DPAD_DOWN, KeyEvent.KEYCODE_DPAD_RIGHT -> {
                    if (emitCrown(1.0)) return true
                }

                KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_LEFT -> {
                    if (emitCrown(-1.0)) return true
                }
            }
        }
        if (listening) {
            when (keyCode) {
                KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    volumeListen.down()
                    return true
                }

                KeyEvent.KEYCODE_VOLUME_UP -> {
                    volumeListen.up()
                    return true
                }
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    /// Ensure that the directory is accessible by dart:io
    private fun onPickedDirectory(uri: Uri, result: MethodChannel.Result) {
        if (hasStoragePermission()) {
            var plain = uri.toString()
            if(plain.contains("%3A")) {
                plain = Uri.decode(plain)
            }
            val externalStoragePrefix = "content://com.android.externalstorage.documents/tree/primary:";
            if(plain.startsWith(externalStoragePrefix)) {
                val path = plain.substring(externalStoragePrefix.length)
                result.success(Environment.getExternalStorageDirectory().absolutePath + "/" + path)
            }
            // The uri cannot be parsed to plain path, use copy method
        }
        // dart:io cannot access the directory without permission.
        // so we need to copy the directory to cache directory
        val contentResolver = contentResolver
        var tmp = cacheDir
        var dirName = DocumentFile.fromTreeUri(this, uri)?.name
        tmp = File(tmp, dirName!!)
        if(tmp.exists()) {
            tmp.deleteRecursively()
        }
        tmp.mkdir()
        Thread {
            try {
                copyDirectory(contentResolver, uri, tmp)
                result.success(tmp.absolutePath)
            }
            catch (e: Exception) {
                result.error("copy error", e.message, null)
            }
        }.start()

    }

    private fun copyDirectory(resolver: ContentResolver, srcUri: Uri, destDir: File) {
        val src = DocumentFile.fromTreeUri(this, srcUri) ?: return
        for (file in src.listFiles()) {
            if (file.isDirectory) {
                val newDir = File(destDir, file.name!!)
                newDir.mkdir()
                copyDirectory(resolver, file.uri, newDir)
            } else {
                val newFile = File(destDir, file.name!!)
                resolver.openInputStream(file.uri)?.use { input ->
                    FileOutputStream(newFile).use { output ->
                        input.copyTo(output, bufferSize = DEFAULT_BUFFER_SIZE)
                        output.flush()
                    }
                }
            }
        }
    }

    private fun hasStoragePermission(): Boolean {
        return if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.READ_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED && ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.WRITE_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            Environment.isExternalStorageManager()
        }
    }

    private fun requestStoragePermission(result: (Boolean) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            val readPermission = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.READ_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED

            val writePermission = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.WRITE_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED

            if (!readPermission || !writePermission) {
                storagePermissionRequest = result
                ActivityCompat.requestPermissions(
                    this,
                    arrayOf(
                        Manifest.permission.READ_EXTERNAL_STORAGE,
                        Manifest.permission.WRITE_EXTERNAL_STORAGE
                    ),
                    storageRequestCode
                )
            } else {
                result(true)
            }
        } else {
            if (!Environment.isExternalStorageManager()) {
                try {
                    val intent = Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION)
                    intent.addCategory("android.intent.category.DEFAULT")
                    intent.data = Uri.parse("package:$packageName")
                    startContractForResult(ActivityResultContracts.StartActivityForResult(), intent){ _ ->
                        result(Environment.isExternalStorageManager())
                    }
                } catch (e: Exception) {
                    result(false)
                }
            } else {
                result(true)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == storageRequestCode) {
            storagePermissionRequest?.invoke(grantResults.all {
                it == PackageManager.PERMISSION_GRANTED
            })
            storagePermissionRequest = null
        }
    }

    private fun openFile(result: MethodChannel.Result, mimeType: String) {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
        intent.addCategory(Intent.CATEGORY_OPENABLE)
        intent.type = mimeType
        startContractForResult(ActivityResultContracts.StartActivityForResult(), intent){ activityResult ->
            if (activityResult.resultCode != Activity.RESULT_OK) {
                result.success(null)
                return@startContractForResult
            }
            val uri = activityResult.data?.data
            if (uri == null) {
                result.success(null)
                return@startContractForResult
            }
            val contentResolver = contentResolver
            val file = DocumentFile.fromSingleUri(this, uri)
            if (file == null) {
                result.success(null)
                return@startContractForResult
            }
            val fileName = file.name
            if (fileName == null) {
                result.success(null)
                return@startContractForResult
            }
            if(hasStoragePermission()) {
                try {
                    val filePath = resolvePathFromUri(uri)
                    result.success(filePath)
                    return@startContractForResult
                }
                catch (e: Exception) {
                    // ignore
                }
            }
            // use copy method
            val tmp = File(cacheDir, fileName)
            if(tmp.exists()) {
                tmp.delete()
            }
            Log.i("Venera", "copy file (${fileName}) to ${tmp.absolutePath}")
            Thread {
                try {
                    contentResolver.openInputStream(uri)?.use { input ->
                        FileOutputStream(tmp).use { output ->
                            input.copyTo(output, bufferSize = DEFAULT_BUFFER_SIZE)
                            output.flush()
                        }
                    }
                    result.success(tmp.absolutePath)
                }
                catch (e: Exception) {
                    result.error("copy error", e.message, null)
                }
            }.start()
        }
    }

    private fun resolvePathFromUri(uri: Uri): String {
        val projection = arrayOf(android.provider.OpenableColumns.DISPLAY_NAME)
        contentResolver.query(uri, projection, null, null, null)?.use { cursor ->
            val columnIndex = cursor.getColumnIndex(projection[0])
            if (cursor.moveToFirst() && columnIndex >= 0) {
                val name = cursor.getString(columnIndex)
                if (name != null) {
                    return File(cacheDir, name).absolutePath
                }
            }
        }
        return File(cacheDir, "file").absolutePath
    }
}

class VolumeListen {
    var onUp = fun() {}
    var onDown = fun() {}
    fun up() {
        onUp()
    }

    fun down() {
        onDown()
    }
}

