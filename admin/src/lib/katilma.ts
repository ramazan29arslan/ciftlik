import type { FarmRole } from './types';

/** Firestore'daki ham belge. Alanlari istemci yazdigi icin hicbirine guvenilmiyor. */
type Belge = Record<string, unknown> | undefined;

export type IstekDurumu = 'pending' | 'approved' | 'rejected';

export function istekDurumu(v: unknown): IstekDurumu {
  return v === 'approved' || v === 'rejected' ? v : 'pending';
}

/** Bos olmayan metin ya da null. */
export function metin(v: unknown): string | null {
  return typeof v === 'string' && v.trim() !== '' ? v : null;
}

/**
 * Belge kimligi olarak kullanilabilir metin ya da null.
 *
 * `doc()` bos ya da "/" iceren kimlikte hata firlatiyor: tek bir bozuk
 * istek butun listeyi acilmaz hale getirirdi.
 */
export function kimlik(v: unknown): string | null {
  const m = metin(v);
  return m && !m.includes('/') && m !== '.' && m !== '..' ? m : null;
}

function milis(v: unknown): number | null {
  if (v && typeof v === 'object' && 'toDate' in v) {
    return (v as { toDate(): Date }).toDate().getTime();
  }
  return null;
}

/**
 * Bir katilma istegi onaylanabilir mi, onaylanirsa hangi rolle?
 *
 * Istek belgesini kullanicinin telefonu yaziyor: icindeki ciftlik ve rol
 * tek basina kanit degil. Degistirilmis bir istemci baskasinin ciftligine
 * "yonetici" roluyle istek acabilir, panel de bunu siradan bir istek gibi
 * gosterirdi. Bu yuzden rol davet kodundan okunuyor ve kodun gercekten o
 * ciftligin bir yoneticisinden ciktigi kontrol ediliyor.
 *
 * Liste ve onay islemi ayni fonksiyonu kullaniyor: panelde "onaylanabilir"
 * gorunen istek, dugmeye basinca baska bir kurala takilmasin.
 */
export function istekDenetle(girdi: {
  istek: Belge;
  davet: Belge;
  ciftlik: Belge;
  /** farms/{farmId}/members/{davet.createdBy} */
  davetEden: Belge;
  hesapAcik: boolean;
}): { rol: FarmRole; engel: null } | { rol: FarmRole | null; engel: string } {
  const { istek, davet, ciftlik, davetEden, hesapAcik } = girdi;

  const rol: FarmRole | null =
    davet?.role === 'admin' || davet?.role === 'member' || davet?.role === 'viewer'
      ? davet.role
      : null;
  const engelli = (engel: string) => ({ rol, engel });

  if (!hesapAcik) return engelli('Kullanıcının hesabı kapalı ya da silinmiş.');
  if (!ciftlik || ciftlik.deletedAt) return engelli('Çiftlik silinmiş.');
  if (!davet || davet.farmId !== istek?.farmId) {
    return engelli('İstekteki davet kodu bu çiftliğe ait değil.');
  }
  if (davet.status !== 'active') return engelli('Davet kodu iptal edilmiş.');

  // Kodun suresi onay beklerken dolabilir; bu kullanicinin sucu degil.
  // Onemli olan istegin kod gecerliyken acilmis olmasi.
  const bitis = milis(davet.expiresAt);
  const istenen = milis(istek?.requestedAt);
  if (bitis !== null && (istenen === null || istenen > bitis)) {
    return engelli('İstek, davet kodunun süresi dolduktan sonra açılmış.');
  }

  const kullanilan = typeof davet.usedCount === 'number' ? davet.usedCount : 0;
  if (typeof davet.maxUses === 'number' && kullanilan >= davet.maxUses) {
    return engelli('Davet kodunun kullanım hakkı dolmuş.');
  }
  if (!rol) return engelli('Davet kodundaki rol geçersiz.');

  if (davetEden?.role !== 'owner' && davetEden?.role !== 'admin') {
    return engelli('Davet kodunu oluşturan kişi bu çiftliği yönetmiyor.');
  }

  return { rol, engel: null };
}
