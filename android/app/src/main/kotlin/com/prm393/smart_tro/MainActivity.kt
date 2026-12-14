package com.prm393.smart_tro

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "smart_tro/location"
        private const val REQ_LOCATION = 4001
    }

    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "getCurrentLocation") {
                    handleGetLocation(result)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun handleGetLocation(result: MethodChannel.Result) {
        if (!hasLocationPermission()) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                pendingResult = result
                requestPermissions(
                    arrayOf(
                        Manifest.permission.ACCESS_FINE_LOCATION,
                        Manifest.permission.ACCESS_COARSE_LOCATION
                    ),
                    REQ_LOCATION
                )
            } else {
                result.error("PERMISSION_DENIED", "Không có quyền vị trí.", null)
            }
            return
        }
        fetchLocation(result)
    }

    private fun hasLocationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val fine = checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        val coarse = checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_LOCATION) {
            val res = pendingResult
            pendingResult = null
            if (res != null) {
                if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) {
                    fetchLocation(res)
                } else {
                    res.error(
                        "PERMISSION_DENIED",
                        "Bạn đã từ chối quyền vị trí. Vui lòng cấp quyền hoặc chọn trên bản đồ.",
                        null
                    )
                }
            }
        }
    }

    @Suppress("MissingPermission")
    private fun fetchLocation(result: MethodChannel.Result) {
        val lm = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (lm == null) {
            result.error("UNAVAILABLE", "Thiết bị không hỗ trợ dịch vụ định vị.", null)
            return
        }
        val gpsEnabled = lm.isProviderEnabled(LocationManager.GPS_PROVIDER)
        val netEnabled = lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        if (!gpsEnabled && !netEnabled) {
            result.error(
                "GPS_DISABLED",
                "GPS trên thiết bị đang tắt. Vui lòng bật định vị hoặc chọn trên bản đồ.",
                null
            )
            return
        }

        val lastKnown = bestLastKnownLocation(lm)
        if (lastKnown != null) {
            result.success(
                mapOf(
                    "latitude" to lastKnown.latitude,
                    "longitude" to lastKnown.longitude
                )
            )
            return
        }

        val provider = if (gpsEnabled) LocationManager.GPS_PROVIDER else LocationManager.NETWORK_PROVIDER
        var replied = false
        val handler = Handler(Looper.getMainLooper())
        lateinit var listener: LocationListener

        val timeoutRunnable = Runnable {
            if (!replied) {
                replied = true
                lm.removeUpdates(listener)
                result.error(
                    "TIMEOUT",
                    "Hết thời gian chờ tín hiệu GPS. Vui lòng thử lại hoặc chọn trên bản đồ.",
                    null
                )
            }
        }

        listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                if (!replied) {
                    replied = true
                    handler.removeCallbacks(timeoutRunnable)
                    lm.removeUpdates(listener)
                    result.success(
                        mapOf(
                            "latitude" to location.latitude,
                            "longitude" to location.longitude
                        )
                    )
                }
            }

            @Deprecated("Deprecated in API 29")
            override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
        }

        handler.postDelayed(timeoutRunnable, 12_000)
        lm.requestLocationUpdates(provider, 0L, 0f, listener, Looper.getMainLooper())
    }

    @Suppress("MissingPermission")
    private fun bestLastKnownLocation(lm: LocationManager): Location? {
        val candidates = listOf(
            LocationManager.GPS_PROVIDER,
            LocationManager.NETWORK_PROVIDER
        ).mapNotNull {
            try {
                lm.getLastKnownLocation(it)
            } catch (_: SecurityException) {
                null
            }
        }
        return candidates.maxByOrNull { it.time }
    }
}
