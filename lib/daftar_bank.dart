/// Daftar dompet, e-wallet, dan bank di Indonesia.
///
/// [paket] adalah nama paket aplikasi Android (untuk pembaca notifikasi).
/// [kunci] dipakai mengenali aplikasi yang paketnya tidak ada di daftar,
/// dengan mencocokkan nama aplikasi. Daftar yang sama ada di AppRegistry.kt.
class Dompet {
  final String nama;
  final String jenis;
  final List<String> paket;
  final List<String> kunci;
  const Dompet(this.nama, this.jenis, {this.paket = const [], this.kunci = const []});
}

const String jTunai = 'Tunai';
const String jEwallet = 'E-wallet';
const String jBank = 'Bank';
const String jDigital = 'Bank digital';
const String jDaerah = 'Bank daerah (BPD)';
const String jPaylater = 'Paylater & belanja';
const String jLain = 'Lainnya';

const List<String> kUrutanJenis = [jTunai, jEwallet, jBank, jDigital, jDaerah, jPaylater, jLain];

/// Dompet yang tampil di awal untuk akun baru. Sisanya tersembunyi sampai diaktifkan.
const Set<String> kDompetUtama = {
  'Tunai', 'DANA', 'ShopeePay', 'GoPay', 'OVO', 'SeaBank',
  'BCA', 'BRI', 'Mandiri', 'BNI', 'Lainnya',
};

const List<Dompet> kSemuaDompet = [
  Dompet('Tunai', jTunai),

  // E-wallet
  Dompet('DANA', jEwallet, paket: ['id.dana']),
  Dompet('ShopeePay', jEwallet, paket: ['com.shopee.id', 'com.shopeepay.id']),
  Dompet('GoPay', jEwallet, paket: ['com.gojek.gopay', 'com.gojek.app']),
  Dompet('OVO', jEwallet, paket: ['ovo.id']),
  Dompet('LinkAja', jEwallet, paket: ['com.telkom.mwallet'], kunci: ['linkaja']),
  Dompet('Flip', jEwallet, paket: ['id.flip']),
  Dompet('i.saku', jEwallet, paket: ['com.isaku.app'], kunci: ['i.saku', 'isaku']),
  Dompet('DOKU', jEwallet, paket: ['com.dokuwallet.android'], kunci: ['doku']),
  Dompet('AstraPay', jEwallet, paket: ['com.ada.astrapay'], kunci: ['astrapay']),
  Dompet('Sakuku', jEwallet, paket: ['com.bca.sakuku'], kunci: ['sakuku']),
  Dompet('GrabPay/OVO', jEwallet, paket: ['com.grabtaxi.passenger']),

  // Bank besar
  Dompet('BCA', jBank, paket: ['com.bca', 'com.bca.mybca.omni.android'], kunci: ['bca mobile', 'mybca']),
  Dompet('BRI', jBank, paket: ['id.co.bri.brimo'], kunci: ['brimo']),
  Dompet('Mandiri', jBank, paket: ['id.bmri.livin'], kunci: ['livin']),
  Dompet('BNI', jBank, paket: ['src.com.bni', 'id.bni.wondr'], kunci: ['bni mobile', 'wondr']),
  Dompet('BSI', jBank, paket: ['co.id.bankbsi.superapp', 'com.bsm.activity2'], kunci: ['bsi mobile', 'byond']),
  Dompet('BTN', jBank, paket: ['id.co.btn.mobilebanking.android'], kunci: ['btn', 'balé', 'bale by btn']),
  Dompet('CIMB Niaga', jBank, paket: ['id.co.cimbniaga.mobile.android'], kunci: ['octo', 'cimb']),
  Dompet('Danamon', jBank, paket: ['com.dbank.mobile'], kunci: ['danamon', 'd-bank']),
  Dompet('Permata', jBank, paket: ['net.myinfosys.PermataMobileX'], kunci: ['permata']),
  Dompet('OCBC', jBank, paket: ['com.ocbcnisp.onemobileapp'], kunci: ['ocbc']),
  Dompet('Maybank', jBank, paket: ['com.maybank2u.life.indonesia'], kunci: ['maybank', 'm2u']),
  Dompet('Panin', jBank, paket: ['com.panin.mobilepanin'], kunci: ['panin']),
  Dompet('Bank Mega', jBank, paket: ['com.bankmega.msmile'], kunci: ['m-smile', 'bank mega']),
  Dompet('Sinarmas', jBank, paket: ['com.simas.mobile.SimobiPlus'], kunci: ['simobi', 'sinarmas']),
  Dompet('Jenius', jBank, paket: ['com.btpn.dc'], kunci: ['jenius']),
  Dompet('UOB TMRW', jBank, paket: ['com.uob.id.digitalbank'], kunci: ['tmrw', 'uob']),
  Dompet('Muamalat', jBank, paket: ['com.muamalatdin'], kunci: ['muamalat']),
  Dompet('BCA Syariah', jBank, kunci: ['bca syariah', 'bsya']),
  Dompet('KB Bank', jBank, kunci: ['kb bank', 'kbstar', 'bukopin']),
  Dompet('MNC Bank', jBank, kunci: ['motionbank', 'mnc bank']),
  Dompet('J Trust Bank', jBank, kunci: ['j trust', 'jtrust']),
  Dompet('HSBC', jBank, kunci: ['hsbc']),
  Dompet('Bank Mandiri Taspen', jBank, kunci: ['taspen']),
  Dompet('Bank Mayapada', jBank, kunci: ['mayapada']),
  Dompet('Bank Sahabat Sampoerna', jBank, kunci: ['sampoerna']),
  Dompet('Bank Victoria', jBank, kunci: ['victoria']),
  Dompet('BPR', jBank, kunci: ['bpr ']),

  // Bank digital
  Dompet('SeaBank', jDigital, paket: ['id.co.bankbkemobile.digitalbank', 'com.seabank.id'], kunci: ['seabank']),
  Dompet('blu', jDigital, paket: ['com.bcadigital.blu'], kunci: ['blu by bca']),
  Dompet('Jago', jDigital, paket: ['com.jago.digitalBanking'], kunci: ['jago']),
  Dompet('neobank', jDigital, paket: ['com.bnc.finance'], kunci: ['neobank', 'neo commerce']),
  Dompet('Allo Bank', jDigital, paket: ['com.alloapp.yump'], kunci: ['allo bank', 'allo']),
  Dompet('Bank Raya', jDigital, paket: ['id.co.bankraya.apps'], kunci: ['bank raya']),
  Dompet('LINE Bank', jDigital, paket: ['id.co.linebank'], kunci: ['line bank']),
  Dompet('Superbank', jDigital, paket: ['id.co.bankfama.android'], kunci: ['superbank']),
  Dompet('Krom', jDigital, paket: ['com.krom.android'], kunci: ['krom']),
  Dompet('Hibank', jDigital, paket: ['id.co.hibank.mobile'], kunci: ['hibank']),
  Dompet('Bank Saqu', jDigital, paket: ['bjj.bank.digital.indo.prod'], kunci: ['saqu']),
  Dompet('Aladin', jDigital, paket: ['id.aladinbank.mobile'], kunci: ['aladin']),
  Dompet('Nobu', jDigital, paket: ['com.nobubank.neo'], kunci: ['nobu']),

  // Bank Pembangunan Daerah
  Dompet('bjb', jDaerah, paket: ['gurilap.bjbmobile'], kunci: ['bjb']),
  Dompet('Bank DKI', jDaerah, paket: ['com.bankdki.jakone.mobile'], kunci: ['jakone', 'bank dki']),
  Dompet('Bank Jatim', jDaerah, paket: ['com.bankjatim.jconnectmobile'], kunci: ['jatim', 'jconnect']),
  Dompet('Bank Jateng', jDaerah, kunci: ['jateng']),
  Dompet('BPD DIY', jDaerah, kunci: ['bpd diy']),
  Dompet('BPD Bali', jDaerah, kunci: ['bpd bali']),
  Dompet('Bank Sumut', jDaerah, kunci: ['sumut']),
  Dompet('Bank Nagari', jDaerah, kunci: ['nagari']),
  Dompet('Bank Aceh', jDaerah, kunci: ['bank aceh']),
  Dompet('Bank Riau Kepri', jDaerah, kunci: ['riau kepri', 'brk syariah']),
  Dompet('Bank Sumsel Babel', jDaerah, kunci: ['sumsel']),
  Dompet('Bank Jambi', jDaerah, kunci: ['bank jambi']),
  Dompet('Bank Bengkulu', jDaerah, kunci: ['bengkulu']),
  Dompet('Bank Lampung', jDaerah, kunci: ['bank lampung']),
  Dompet('Bank Banten', jDaerah, kunci: ['bank banten']),
  Dompet('Bank Kalbar', jDaerah, kunci: ['kalbar']),
  Dompet('Bank Kalteng', jDaerah, kunci: ['kalteng']),
  Dompet('Bank Kalsel', jDaerah, kunci: ['kalsel']),
  Dompet('Bank Kaltimtara', jDaerah, kunci: ['kaltimtara']),
  Dompet('Bank Sulselbar', jDaerah, kunci: ['sulselbar']),
  Dompet('Bank SulutGo', jDaerah, kunci: ['sulutgo']),
  Dompet('Bank Sulteng', jDaerah, kunci: ['sulteng']),
  Dompet('Bank Sultra', jDaerah, kunci: ['sultra']),
  Dompet('Bank NTB Syariah', jDaerah, kunci: ['ntb syariah']),
  Dompet('Bank NTT', jDaerah, kunci: ['bank ntt']),
  Dompet('Bank Maluku Malut', jDaerah, kunci: ['maluku']),
  Dompet('Bank Papua', jDaerah, kunci: ['bank papua']),

  // Paylater dan belanja
  Dompet('Kredivo', jPaylater, paket: ['com.finaccel.android'], kunci: ['kredivo']),
  Dompet('Akulaku', jPaylater, paket: ['io.silvrr.installment'], kunci: ['akulaku']),
  Dompet('Tokopedia', jPaylater, paket: ['com.tokopedia.tkpd']),
  Dompet('Bibit', jPaylater, paket: ['com.bibit.bibitid'], kunci: ['bibit']),

  Dompet('Bank Lain', jLain),
  Dompet('Lainnya', jLain),
];

Dompet? cariDompet(String nama) {
  final n = nama.trim().toLowerCase();
  for (final d in kSemuaDompet) {
    if (d.nama.toLowerCase() == n) return d;
  }
  return null;
}

/// Mencocokkan sebutan bebas (misal "sea bank", "livin", "cash") ke nama dompet resmi.
String normalisasiDompet(String sebutan, {List<String> tambahan = const []}) {
  final s = sebutan.trim().toLowerCase();
  if (s.isEmpty) return 'Lainnya';
  const alias = {
    'cash': 'Tunai', 'tunai': 'Tunai', 'uang tunai': 'Tunai', 'dompet': 'Tunai',
    'sea bank': 'SeaBank', 'seabank': 'SeaBank', 'shopee': 'ShopeePay', 'spay': 'ShopeePay',
    'gojek': 'GoPay', 'gopay': 'GoPay', 'livin': 'Mandiri', 'brimo': 'BRI', 'wondr': 'BNI',
    'mybca': 'BCA', 'blu': 'blu', 'bank jago': 'Jago', 'neo': 'neobank', 'bank neo': 'neobank',
  };
  if (alias.containsKey(s)) return alias[s]!;
  for (final t in tambahan) {
    if (t.toLowerCase() == s) return t;
  }
  for (final d in kSemuaDompet) {
    if (d.nama.toLowerCase() == s) return d.nama;
  }
  for (final d in kSemuaDompet) {
    if (d.kunci.any((k) => s.contains(k.trim())) || s.contains(d.nama.toLowerCase())) return d.nama;
  }
  return sebutan.trim();
}
