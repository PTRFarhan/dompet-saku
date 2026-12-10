package com.dompetsaku.app

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Penyimpanan kecil di HP: daftar aplikasi, antrean, log, dan penanda notifikasi. */
object Store {
    fun sp(c: Context): SharedPreferences =
        c.getSharedPreferences("dompet_native", Context.MODE_PRIVATE)

    fun getSet(c: Context, key: String): MutableSet<String> =
        HashSet(sp(c).getStringSet(key, emptySet()) ?: emptySet())

    fun putSet(c: Context, key: String, v: Set<String>) {
        sp(c).edit().putStringSet(key, HashSet(v)).apply()
    }

    fun getRulesJson(c: Context): String =
        sp(c).getString("notif_rules", "[]") ?: "[]"

    fun setRulesJson(c: Context, json: String) {
        sp(c).edit().putString("notif_rules", json).apply()
    }

    @Synchronized
    fun log(c: Context, line: String) {
        val arr = try { JSONArray(sp(c).getString("log", "[]")) } catch (e: Exception) { JSONArray() }
        val stamp = SimpleDateFormat("dd/MM HH.mm", Locale("id")).format(Date())
        val out = JSONArray()
        out.put("$stamp  $line")
        for (i in 0 until minOf(arr.length(), 29)) out.put(arr.getString(i))
        sp(c).edit().putString("log", out.toString()).apply()
    }

    fun logs(c: Context): List<String> {
        val arr = try { JSONArray(sp(c).getString("log", "[]")) } catch (e: Exception) { JSONArray() }
        return (0 until arr.length()).map { arr.getString(it) }
    }

    /** true jika kunci ini belum pernah dipakai, lalu menandainya. */
    @Synchronized
    fun sekali(c: Context, key: String): Boolean {
        val s = sp(c)
        if (s.getBoolean(key, false)) return false
        s.edit().putBoolean(key, true).apply()
        return true
    }

    /** Mencegah notifikasi yang sama tercatat dua kali dalam 10 menit. */
    @Synchronized
    fun duplikat(c: Context, key: String): Boolean {
        val s = sp(c)
        val now = System.currentTimeMillis()
        val arr = try { JSONArray(s.getString("dedup", "[]")) } catch (e: Exception) { JSONArray() }
        val out = JSONArray()
        var found = false
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            if (now - o.getLong("t") > 10 * 60 * 1000) continue
            if (o.getString("k") == key) found = true
            out.put(o)
        }
        if (!found) out.put(org.json.JSONObject().put("k", key).put("t", now))
        s.edit().putString("dedup", out.toString()).apply()
        return found
    }
}
