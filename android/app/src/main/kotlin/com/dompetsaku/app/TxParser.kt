package com.dompetsaku.app

import android.content.Context
import org.json.JSONArray
import java.util.Locale

/**
 * Mengubah teks notifikasi menjadi transaksi.
 * Aturan yang dilatih pengguna (manual/AI) dicek lebih dulu sebelum aturan bawaan.
 */
object TxParser {

    data class Parsed(
        val type: String,
        val amount: Long,
        val category: String,
        val walletOverride: String = "",
        val noteOverride: String = "",
        val ruleMatched: String = ""
    )

    sealed class Result {
        data class Matched(val parsed: Parsed) : Result()
        data class IgnoredByRule(val keyword: String) : Result()
        object NotMatched : Result()
    }

    private val keteranganSaldo = Regex(
        """(?:sisa\s+saldo|saldo(?:\s+(?:kamu|anda|akhir|tersedia|aktif|efektif))?(?:\s+(?:sekarang|saat ini|terkini))?|sisa\s+limit|limit(?:\s+tersedia)?)\s*(?::|adalah|menjadi|sebesar)?\s*$"""
    )

    private val rpRegex = Regex("""(?i)\b(?:rp|idr)\s?\.?\s?([0-9][0-9.,]*)""")

    private val abaikan = listOf(
        "promo", "diskon", "voucher", "dapatkan", "hingga", "s.d.", "s/d", "gratis",
        "jangan lewatkan", "berlaku", "klaim", "undian", "flash sale", "kupon",
        "gagal", "dibatalkan", "ditolak", "otp", "kode verifikasi", "jangan berikan",
        "jatuh tempo", "pengingat", "menunggu pembayaran", "segera bayar", "belum dibayar",
        "batas waktu", "kedaluwarsa", "tagihan kamu sebesar", "limit", "pinjaman tersedia",
        "cicilan 0", "yuk", "ayo"
    )

    private val abaikanRegex: Regex by lazy {
        Regex(abaikan.joinToString("|", prefix = "(?<![a-z0-9])(?:", postfix = ")(?![a-z0-9])") { Regex.escape(it) })
    }

    private val kataMasuk = listOf(
        "menerima", "diterima", "terima uang", "terima dana", "dana masuk", "uang masuk",
        "transfer masuk", "masuk ke rekening", "masuk ke saldo", "saldo bertambah",
        "kredit", "refund", "pengembalian dana", "dana dikembalikan", "cashback sebesar",
        "kiriman uang dari", "mengirimimu", "mengirim kamu", "incoming", "received",
        "top up berhasil", "topup berhasil", "bunga cair"
    )

    private val kataKeluar = listOf(
        "pembayaran", "berhasil bayar", "berhasil dibayar", "membayar", "kamu bayar",
        "transfer ke", "transfer keluar", "kirim uang ke", "berhasil kirim", "terkirim",
        "debit", "pembelian", "tarik tunai", "penarikan", "uang keluar", "qris",
        "top up ke", "isi ulang", "payment", "paid", "transaksi berhasil"
    )

    fun parseWithRules(c: Context, raw: String, pkg: String = "", wallet: String = ""): Result {
        val text = raw.replace('\n', ' ').trim()
        if (text.isEmpty()) return Result.NotMatched
        val low = text.lowercase(Locale.ROOT)

        // 1. Cek aturan buatan pengguna lebih dulu.
        val rules = try { JSONArray(Store.getRulesJson(c)) } catch (e: Exception) { JSONArray() }
        for (i in 0 until rules.length()) {
            val o = rules.optJSONObject(i) ?: continue
            if (!o.optBoolean("aktif", true)) continue
            val appFilter = o.optString("aplikasi", "").trim().lowercase(Locale.ROOT)
            if (appFilter.isNotEmpty()) {
                val pLow = pkg.lowercase(Locale.ROOT)
                val wLow = wallet.lowercase(Locale.ROOT)
                if (appFilter != pLow && appFilter != wLow && !wLow.contains(appFilter)) continue
            }
            val kataRaw = o.optString("kataKunci", "")
            val kata = kataRaw.split(',').map { it.trim().lowercase(Locale.ROOT) }.filter { it.isNotEmpty() }
            if (kata.isEmpty()) continue
            if (!kata.all { low.contains(it) }) continue

            val aksi = o.optString("aksi", "abaikan").lowercase(Locale.ROOT)
            if (aksi == "abaikan") return Result.IgnoredByRule(kataRaw)
            val type = if (aksi == "masuk") "income" else "expense"
            val amount = cariNominal(text, low) ?: cariNominalBebas(text) ?: return Result.NotMatched
            if (amount <= 0) return Result.NotMatched
            val katRule = o.optString("kategori", "").trim()
            val kat = if (katRule.isNotEmpty()) katRule else tebakKategori(low, type)
            return Result.Matched(
                Parsed(
                    type = type,
                    amount = amount,
                    category = kat,
                    walletOverride = o.optString("dompet", "").trim(),
                    noteOverride = o.optString("catatan", "").trim(),
                    ruleMatched = kataRaw
                )
            )
        }

        // 2. Jika tidak ada aturan cocok, pakai pembaca bawaan.
        val p = parse(raw) ?: return Result.NotMatched
        return Result.Matched(p)
    }

    fun parse(raw: String): Parsed? {
        val text = raw.replace('\n', ' ').trim()
        if (text.isEmpty()) return null
        val low = text.lowercase(Locale.ROOT)

        if (abaikanRegex.containsMatchIn(low)) return null

        val amount = cariNominal(text, low) ?: return null
        if (amount <= 0) return null

        val iMasuk = posisiPertama(low, kataMasuk)
        val iKeluar = posisiPertama(low, kataKeluar)
        val type = when {
            iMasuk < 0 && iKeluar < 0 -> return null
            iMasuk >= 0 && iKeluar < 0 -> "income"
            iKeluar >= 0 && iMasuk < 0 -> "expense"
            iMasuk < iKeluar -> "income"
            else -> "expense"
        }
        return Parsed(type, amount, tebakKategori(low, type))
    }

    private fun posisiPertama(low: String, kata: List<String>): Int {
        var best = -1
        for (k in kata) {
            val i = low.indexOf(k)
            if (i >= 0 && (best < 0 || i < best)) best = i
        }
        return best
    }

    private fun cariNominal(text: String, low: String): Long? {
        for (m in rpRegex.findAll(text)) {
            val start = m.range.first
            val sebelum = low.substring(maxOf(0, start - 30), start)
            if (keteranganSaldo.containsMatchIn(sebelum)) continue
            val n = normalisasi(m.groupValues[1])
            if (n != null && n > 0) return n
        }
        return null
    }

    private fun cariNominalBebas(text: String): Long? {
        for (m in rpRegex.findAll(text)) {
            val n = normalisasi(m.groupValues[1])
            if (n != null && n > 0) return n
        }
        return null
    }

    fun normalisasi(s0: String): Long? {
        var s = s0.trimEnd('.', ',')
        if (s.isEmpty()) return null
        val last = maxOf(s.lastIndexOf('.'), s.lastIndexOf(','))
        if (last >= 0 && s.length - last - 1 == 2) {
            s = s.substring(0, last)
        }
        val digits = s.filter { it.isDigit() }
        if (digits.isEmpty() || digits.length > 13) return null
        return digits.toLongOrNull()
    }

    private fun tebakKategori(low: String, type: String): String {
        if (type == "income") {
            return when {
                low.contains("cashback") -> "Cashback"
                low.contains("gaji") || low.contains("payroll") -> "Gaji"
                low.contains("refund") || low.contains("dikembalikan") -> "Lainnya"
                else -> "Transfer Masuk"
            }
        }
        return when {
            listOf("gofood", "grabfood", "shopeefood", "makan", "resto", "kopi", "coffee", "cafe",
                "warung", "bakso", "mie", "ayam", "food", "minum", "kantin").any { low.contains(it) } -> "Makan & Minum"
            listOf("goride", "gocar", "grabbike", "grabcar", "maxim", "ojek", "bensin", "pertamina",
                "parkir", "tol", "krl", "kai", "transjakarta", "bus").any { low.contains(it) } -> "Transportasi"
            listOf("pulsa", "kuota", "paket data", "internet", "telkomsel", "indosat", "xl ", "tri ",
                "smartfren", "by.u").any { low.contains(it) } -> "Pulsa & Kuota"
            listOf("pln", "listrik", "token", "pdam", "bpjs", "indihome", "wifi").any { low.contains(it) } -> "Tagihan"
            listOf("game", "steam", "diamond", "netflix", "spotify", "youtube", "bioskop",
                "cinema", "voucher game").any { low.contains(it) } -> "Hiburan"
            listOf("apotek", "klinik", "dokter", "obat", "halodoc").any { low.contains(it) } -> "Kesehatan"
            listOf("shopee", "tokopedia", "lazada", "blibli", "tiktok shop", "indomaret",
                "alfamart", "belanja", "mart").any { low.contains(it) } -> "Belanja"
            else -> "Lainnya"
        }
    }
}
