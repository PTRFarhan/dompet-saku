package com.dompetsaku.app

import java.util.Locale

/**
 * Mengubah teks notifikasi menjadi transaksi.
 * Hanya notifikasi yang punya nominal Rupiah dan kata kunci transaksi yang dicatat.
 */
object TxParser {

    data class Parsed(val type: String, val amount: Long, val category: String)

    // Nominal yang menerangkan saldo, misal "Saldo kamu sekarang Rp50.000", dilewati.
    // "transfer saldo senilai Rp1" tetap dihitung karena kata sebelum nominal adalah "senilai".
    private val keteranganSaldo = Regex(
        """(?:sisa\s+saldo|saldo(?:\s+(?:kamu|anda|akhir|tersedia|aktif|efektif))?(?:\s+(?:sekarang|saat ini|terkini))?|sisa\s+limit|limit(?:\s+tersedia)?)\s*(?::|adalah|menjadi|sebesar)?\s*$"""
    )

    private val rpRegex = Regex("""(?i)\b(?:rp|idr)\s?\.?\s?([0-9][0-9.,]*)""")

    // Notifikasi yang mengandung ini tidak dicatat.
    private val abaikan = listOf(
        "promo", "diskon", "voucher", "dapatkan", "hingga", "s.d.", "s/d", "gratis",
        "jangan lewatkan", "berlaku", "klaim", "undian", "flash sale", "kupon",
        "gagal", "dibatalkan", "ditolak", "otp", "kode verifikasi", "jangan berikan",
        "jatuh tempo", "pengingat", "menunggu pembayaran", "segera bayar", "belum dibayar",
        "batas waktu", "kedaluwarsa", "tagihan kamu sebesar", "limit", "pinjaman tersedia",
        "cicilan 0", "yuk", "ayo"
    )

    // Dicocokkan per kata utuh, supaya nama seperti "Wahyuki" tidak terbaca "yuk".
    private val abaikanRegex: Regex by lazy {
        Regex(abaikan.joinToString("|", prefix = "(?<![a-z0-9])(?:", postfix = ")(?![a-z0-9])") { Regex.escape(it) })
    }

    private val kataMasuk = listOf(
        "menerima", "diterima", "terima uang", "terima dana", "dana masuk", "uang masuk",
        "transfer masuk", "masuk ke rekening", "masuk ke saldo", "saldo bertambah",
        "kredit", "refund", "pengembalian dana", "dana dikembalikan", "cashback sebesar",
        "kiriman uang dari", "mengirimimu", "mengirim kamu", "incoming", "received"
    )

    private val kataKeluar = listOf(
        "pembayaran", "berhasil bayar", "berhasil dibayar", "membayar", "kamu bayar",
        "transfer ke", "transfer keluar", "kirim uang ke", "berhasil kirim", "terkirim",
        "debit", "pembelian", "tarik tunai", "penarikan", "uang keluar", "qris",
        "top up ke", "isi ulang", "payment", "paid"
    )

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

    /** Ambil nominal pertama yang bukan keterangan saldo. */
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

    /** "25.000" -> 25000, "1.250.000,00" -> 1250000, "25,000.50" -> 25000. */
    fun normalisasi(s0: String): Long? {
        var s = s0.trimEnd('.', ',')
        if (s.isEmpty()) return null
        val last = maxOf(s.lastIndexOf('.'), s.lastIndexOf(','))
        if (last >= 0 && s.length - last - 1 == 2) {
            s = s.substring(0, last) // buang sen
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
