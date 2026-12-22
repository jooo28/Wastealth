package com.example.waste2wealth

import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.util.AtomicFile
import java.io.File
import java.io.FileNotFoundException
import java.security.MessageDigest
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    companion object { private val operationLock = Any() }
    private var pending: MethodChannel.Result? = null
    private var cancellation: CancellationSignal? = null

    private fun available(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val manager = getSystemService(BiometricManager::class.java) ?: return false
        return manager.canAuthenticate(BiometricManager.Authenticators.BIOMETRIC_STRONG) ==
            BiometricManager.BIOMETRIC_SUCCESS
    }

    private fun finishPrompt(ok: Boolean, expected: MethodChannel.Result? = pending) {
        val result = pending ?: return
        if (result !== expected) return
        pending = null
        cancellation = null
        result.success(ok)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "wastealth/pending_operation_v1", StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()).setMethodCallHandler { call, result ->
            if (call.method !in listOf("reserve", "confirm", "peek")) {
                result.notImplemented()
            } else {
                try {
                    val key = call.argument<String>("key") ?: throw IllegalArgumentException()
                    val id = if (call.method == "peek") "" else
                        call.argument<String>("id") ?: throw IllegalArgumentException()
                    require(key.startsWith("wastealth.pending.v1.") && key.length <= 16384)
                    require(call.method == "peek" || id.matches(Regex("[A-Za-z0-9_-]{1,100}")))
                    // Hash the scope for its filename. Only a random operation ID
                    // is stored in the app-private, non-backed-up directory.
                    val digest = MessageDigest.getInstance("SHA-256")
                        .digest(key.toByteArray(Charsets.UTF_8))
                        .joinToString("") { "%02x".format(it.toInt() and 0xff) }
                    val directory = File(noBackupFilesDir, "pending_operations_v1")
                    if (!directory.isDirectory && !directory.mkdirs()) throw IllegalStateException()
                    val file = AtomicFile(File(directory, digest))
                    val reply = synchronized(operationLock) {
                        val old = try {
                            file.readFully().toString(Charsets.UTF_8).also {
                                require(it.matches(Regex("[A-Za-z0-9_-]{1,100}")))
                            }
                        } catch (e: FileNotFoundException) {
                            if (file.baseFile.exists() || File(directory, "$digest.bak").exists() ||
                                File(directory, "$digest.new").exists()) throw e
                            null
                        }
                        if (call.method == "peek") {
                            old
                        } else if (call.method == "reserve") {
                            if (old != null) old else {
                                val stream = file.startWrite()
                                try {
                                    stream.write(id.toByteArray(Charsets.UTF_8))
                                    stream.fd.sync()
                                    file.finishWrite(stream)
                                } catch (e: Exception) {
                                    file.failWrite(stream)
                                    throw e
                                }
                                require(file.readFully().toString(Charsets.UTF_8) == id)
                                id
                            }
                        } else {
                            require(old == id)
                            file.delete()
                            !file.baseFile.exists() && !File(directory, "$digest.bak").exists() &&
                                !File(directory, "$digest.new").exists()
                        }
                    }
                    result.success(reply)
                } catch (_: Exception) {
                    result.error("pending_storage", "Operation recovery storage unavailable", null)
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wastealth/device_unlock_v1")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "available" -> result.success(available())
                    "authenticate" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R || !available() || pending != null) {
                            result.success(false)
                        } else {
                            pending = result
                            val signal = CancellationSignal()
                            cancellation = signal
                            val bangla = call.argument<Boolean>("bangla") == true
                            try {
                                val prompt = BiometricPrompt.Builder(this)
                                    .setTitle(if (bangla) "Wastealth ডিভাইস আনলক" else "Wastealth device unlock")
                                    .setSubtitle(if (bangla) "সংরক্ষিত সেশনের জন্য যাচাই করুন" else "Verify to access your saved session")
                                    .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG)
                                    .setNegativeButton(if (bangla) "বাতিল" else "Cancel", mainExecutor) { _, _ -> finishPrompt(false, result) }
                                    .build()
                                prompt.authenticate(signal, mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                                    override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult) {
                                        finishPrompt(true, result)
                                    }
                                    override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                                        finishPrompt(false, result)
                                    }
                                })
                            } catch (_: Exception) { finishPrompt(false, result) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        cancellation?.cancel()
        finishPrompt(false)
        super.onDestroy()
    }
}
