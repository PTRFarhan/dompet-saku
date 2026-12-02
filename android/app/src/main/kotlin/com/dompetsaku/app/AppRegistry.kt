package com.dompetsaku.app

import android.content.Context

/** Daftar aplikasi e-wallet dan bank yang dikenali, serta pilihan pengguna. */
object AppRegistry {

    val known: LinkedHashMap<String, String> = linkedMapOf(
        "id.dana" to "DANA",
        "com.shopee.id" to "ShopeePay",
        "com.shopeepay.id" to "ShopeePay",
        "id.co.bankbkemobile.digitalbank" to "SeaBank",
        "com.seabank.id" to "SeaBank",
        "com.gojek.gopay" to "GoPay",
        "com.gojek.app" to "GoPay",
        "ovo.id" to "OVO",
        "com.bca" to "BCA",
        "com.bca.mybca.omni.android" to "BCA",
        "com.bcadigital.blu" to "blu",
        "id.co.bri.brimo" to "BRI",
        "id.bmri.livin" to "Mandiri",
        "src.com.bni" to "BNI",
        "id.bni.wondr" to "BNI",
        "com.jago.digitalBanking" to "Jago",
        "com.btpn.dc" to "Jenius",
        "com.bnc.finance" to "Neo",
        "com.telkom.mwallet" to "LinkAja",
        "id.flip" to "Flip",
        "com.bsm.activity2" to "BSI",
        "com.dbank.mobile" to "Bank Lain",
        "com.google.android.apps.messaging" to "SMS"
    )

    /** Aplikasi yang dikenali tetapi tidak dipantau kecuali pengguna mengaktifkannya. */
    private val defaultOff = setOf("com.google.android.apps.messaging", "com.gojek.app")

    fun isWatched(c: Context, pkg: String): Boolean {
        if (Store.getSet(c, "off").contains(pkg)) return false
        if (Store.getSet(c, "on").contains(pkg)) return true
        return known.containsKey(pkg) && !defaultOff.contains(pkg)
    }

    fun setWatched(c: Context, pkg: String, v: Boolean) {
        val on = Store.getSet(c, "on")
        val off = Store.getSet(c, "off")
        if (v) { on.add(pkg); off.remove(pkg) } else { off.add(pkg); on.remove(pkg) }
        Store.putSet(c, "on", on)
        Store.putSet(c, "off", off)
    }

    fun addDetected(c: Context, pkg: String) {
        val d = Store.getSet(c, "detected")
        if (d.add(pkg)) Store.putSet(c, "detected", d)
    }

    fun walletName(c: Context, pkg: String): String = known[pkg] ?: label(c, pkg)

    fun label(c: Context, pkg: String): String = try {
        val pm = c.packageManager
        @Suppress("DEPRECATION")
        pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
    } catch (e: Exception) {
        pkg
    }

    private fun installed(c: Context, pkg: String): Boolean = try {
        @Suppress("DEPRECATION")
        c.packageManager.getApplicationInfo(pkg, 0)
        true
    } catch (e: Exception) {
        false
    }

    fun list(c: Context): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        val seen = HashSet<String>()
        for ((pkg, name) in known) {
            if (!installed(c, pkg)) continue
            seen.add(pkg)
            out.add(mapOf(
                "package" to pkg,
                "label" to "$name (${label(c, pkg)})",
                "watched" to isWatched(c, pkg),
                "known" to true
            ))
        }
        val extra = Store.getSet(c, "detected") + Store.getSet(c, "on")
        for (pkg in extra.sorted()) {
            if (!seen.add(pkg)) continue
            out.add(mapOf(
                "package" to pkg,
                "label" to label(c, pkg),
                "watched" to isWatched(c, pkg),
                "known" to false
            ))
        }
        return out
    }
}
