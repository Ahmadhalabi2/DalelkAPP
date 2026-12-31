package com.dalelk.dalelk

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.EventChannel
import kotlin.math.atan2
import kotlin.math.sqrt

/**
 * اتجاه الهاتف من الشمال الحقيقي (لا المغناطيسي).
 * الوسيط: [خط العرض، خط الطول]. الحدث: [الاتجاه، دقة المغناطيس 0-3، شدة المجال µT].
 */
class Compass(context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private val sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null
    private var declination = 0f
    private val gravity = FloatArray(3)
    private val magnet = FloatArray(3)
    private var accuracy = -1
    private var hasRotation = false
    private var east = 0f
    private var north = 0f

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val at = arguments as? List<*>
        val lat = (at?.getOrNull(0) as? Number)?.toFloat() ?: 0f
        val lng = (at?.getOrNull(1) as? Number)?.toFloat() ?: 0f
        declination = GeomagneticField(lat, lng, 0f, System.currentTimeMillis()).declination
        val magnetometer = sensors.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (magnetometer == null) {
            events.error("no_compass", "No magnetometer", null)
            return
        }
        sink = events
        east = 0f
        north = 0f
        sensors.registerListener(this, magnetometer, SensorManager.SENSOR_DELAY_UI)
        val rotation = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        hasRotation = rotation != null
        sensors.registerListener(
            this,
            rotation ?: sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER),
            SensorManager.SENSOR_DELAY_UI,
        )
    }

    override fun onCancel(arguments: Any?) {
        sensors.unregisterListener(this)
        sink = null
    }

    override fun onAccuracyChanged(sensor: Sensor, value: Int) {
        // دقة المغناطيس وحده: مقياس التسارع يقول "ممتاز" دائماً
        if (sensor.type == Sensor.TYPE_MAGNETIC_FIELD) accuracy = value
    }

    override fun onSensorChanged(e: SensorEvent) {
        val r = FloatArray(9)
        when (e.sensor.type) {
            Sensor.TYPE_MAGNETIC_FIELD -> {
                accuracy = e.accuracy
                e.values.copyInto(magnet, 0, 0, 3)
                return
            }
            Sensor.TYPE_ACCELEROMETER -> {
                e.values.copyInto(gravity, 0, 0, 3)
                if (!SensorManager.getRotationMatrix(r, null, gravity, magnet)) return
            }
            // بعض الأجهزة ترفض أكثر من أربع قيم
            else -> SensorManager.getRotationMatrixFromVector(r, e.values.copyOf(4))
        }
        // أعلى الهاتف + ظهره: يصحّ والهاتف مستوٍ أو مرفوع، بلا قفزة بينهما
        val x = r[1] - r[2]
        val y = r[4] - r[5]
        val k = if (hasRotation) 0.35f else 0.12f
        east += k * (x - east)
        north += k * (y - north)
        val heading = Math.toDegrees(atan2(east, north).toDouble()) + declination
        val field = sqrt(magnet[0] * magnet[0] + magnet[1] * magnet[1] + magnet[2] * magnet[2])
        sink?.success(doubleArrayOf((heading + 360) % 360, accuracy.toDouble(), field.toDouble()))
    }
}
