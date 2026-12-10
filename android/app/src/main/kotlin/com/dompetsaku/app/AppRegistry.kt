package com.dompetsaku.app

import android.content.Context

/** Daftar aplikasi e-wallet dan bank di Indonesia yang dikenali, serta pilihan pengguna. */
object AppRegistry {

    val known: LinkedHashMap<String, String> = linkedMapOf(
        // E-wallet
        "id.dana" to "DANA",
        "com.shopee.id" to "ShopeePay",
        "com.shopeepay.id" to "ShopeePay",
        "com.gojek.gopay" to "GoPay",
        "com.gojek.app" to "GoPay",
        "ovo.id" to "OVO",
        "com.telkom.mwallet" to "LinkAja",
        "id.flip" to "Flip",
        "com.isaku.app" to "i.saku",
        "com.dokuwallet.android" to "DOKU",
        "com.ada.astrapay" to "AstraPay",
        "com.bca.sakuku" to "Sakuku",
        "com.grabtaxi.passenger" to "GrabPay/OVO",

        // Bank besar & konvensional
        "com.bca" to "BCA",
        "com.bca.mybca.omni.android" to "BCA",
        "id.co.bri.brimo" to "BRI",
        "id.bmri.livin" to "Mandiri",
        "src.com.bni" to "BNI",
        "id.bni.wondr" to "BNI",
        "co.id.bankbsi.superapp" to "BSI",
        "com.bsm.activity2" to "BSI",
        "id.co.btn.mobilebanking.android" to "BTN",
        "id.co.cimbniaga.mobile.android" to "CIMB Niaga",
        "com.dbank.mobile" to "Danamon",
        "net.myinfosys.PermataMobileX" to "Permata",
        "com.ocbcnisp.onemobileapp" to "OCBC",
        "com.maybank2u.life.indonesia" to "Maybank",
        "com.panin.mobilepanin" to "Panin",
        "com.bankmega.msmile" to "Bank Mega",
        "com.simas.mobile.SimobiPlus" to "Sinarmas",
        "com.btpn.dc" to "Jenius",
        "com.uob.id.digitalbank" to "UOB TMRW",
        "com.muamalatdin" to "Muamalat",

        // Bank digital
        "id.co.bankbkemobile.digitalbank" to "SeaBank",
        "com.seabank.id" to "SeaBank",
        "com.bcadigital.blu" to "blu",
        "com.jago.digitalBanking" to "Jago",
        "com.bnc.finance" to "neobank",
        "com.alloapp.yump" to "Allo Bank",
        "id.co.bankraya.apps" to "Bank Raya",
        "id.co.linebank" to "LINE Bank",
        "id.co.bankfama.android" to "Superbank",
        "com.krom.android" to "Krom",
        "id.co.hibank.mobile" to "Hibank",
        "bjj.bank.digital.indo.prod" to "Bank Saqu",
        "id.aladinbank.mobile" to "Aladin",
        "com.nobubank.neo" to "Nobu",

        // Bank daerah (BPD)
        "gurilap.bjbmobile" to "bjb",
        "com.bankdki.jakone.mobile" to "Bank DKI",
        "com.bankjatim.jconnectmobile" to "Bank Jatim",

        // Paylater, belanja & SMS
        "com.finaccel.android" to "Kredivo",
        "io.silvrr.installment" to "Akulaku",
        "com.tokopedia.tkpd" to "Tokopedia",
        "com.bibit.bibitid" to "Bibit",
        "com.google.android.apps.messaging" to "SMS"
    )

    /** Aplikasi yang dikenali tetapi tidak dipantau kecuali pengguna mengaktifkannya. */
    private val defaultOff = setOf(
        "com.google.android.apps.messaging",
        "com.gojek.app",
        "com.tokopedia.tkpd",
        "com.grabtaxi.passenger"
    )

    fun isHidden(c: Context, pkg: String): Boolean =
        Store.getSet(c, "hidden").contains(pkg)

    fun setHidden(c: Context, pkg: String, v: Boolean) {
        val h = Store.getSet(c, "hidden")
        if (v) {
            h.add(pkg)
            setWatched(c, pkg, false)
        } else {
            h.remove(pkg)
        }
        Store.putSet(c, "hidden", h)
    }

    fun isWatched(c: Context, pkg: String): Boolean {
        if (isHidden(c, pkg)) return false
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

    fun isLikelyFinancial(c: Context, pkg: String): Boolean {
        val s = (pkg + " " + label(c, pkg)).lowercase()
        return listOf("bank", "bpd", "syariah", "wallet", "pay", "mbanking", "mobilebanking", "fin")
            .any { s.contains(it) }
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
                "hidden" to isHidden(c, pkg),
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
                "hidden" to isHidden(c, pkg),
                "known" to false
            ))
        }
        return out
    }
}
