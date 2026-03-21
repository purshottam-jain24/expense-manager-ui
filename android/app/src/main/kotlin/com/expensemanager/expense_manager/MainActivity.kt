package com.expensemanager.expense_manager

import android.Manifest
import android.content.pm.PackageManager
import android.database.Cursor
import android.net.Uri
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// NOTE: For Google Play Store submission, READ_SMS is a restricted permission.
// You must submit a Permissions Declaration Form explaining why the app needs
// SMS access. See: https://support.google.com/googleplay/android-developer/answer/9047303
// The app uses READ_SMS solely to auto-parse bank transaction messages for
// expense tracking. It does not use SMS as a default messaging app.

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.expensemanager/sms"
    private val SMS_PERMISSION_CODE = 101
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        if (hasSmsPermission()) {
                            result.success(true)
                        } else {
                            // Store the result to respond asynchronously after
                            // the user grants or denies the permission dialog.
                            permissionResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(
                                    Manifest.permission.READ_SMS,
                                    Manifest.permission.RECEIVE_SMS
                                ),
                                SMS_PERMISSION_CODE
                            )
                        }
                    }
                    "hasPermission" -> {
                        result.success(hasSmsPermission())
                    }
                    "getInboxSms" -> {
                        if (!hasSmsPermission()) {
                            result.error("PERMISSION_DENIED", "SMS permission not granted", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val messages = readSmsMessages()
                            result.success(messages)
                        } catch (e: Exception) {
                            result.error("SMS_READ_ERROR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SMS_PERMISSION_CODE) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            permissionResult?.success(granted)
            permissionResult = null
        }
    }

    private fun hasSmsPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun readSmsMessages(): List<Map<String, Any?>> {
        val messages = mutableListOf<Map<String, Any?>>()
        val uri = Uri.parse("content://sms/inbox")
        val projection = arrayOf("address", "body", "date")

        val cursor: Cursor? = contentResolver.query(
            uri,
            projection,
            null,
            null,
            "date DESC LIMIT 500"
        )

        cursor?.use {
            val addressIdx = it.getColumnIndexOrThrow("address")
            val bodyIdx = it.getColumnIndexOrThrow("body")
            val dateIdx = it.getColumnIndexOrThrow("date")

            while (it.moveToNext()) {
                val message = mapOf(
                    "address" to it.getString(addressIdx),
                    "body" to it.getString(bodyIdx),
                    "date" to it.getLong(dateIdx)
                )
                messages.add(message)
            }
        }

        return messages
    }
}
