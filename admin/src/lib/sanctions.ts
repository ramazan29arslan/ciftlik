/**
 * Yaptirim kademeleri.
 *
 * "Engelle" tek dugme olmamali: bir ilani begenmedigimiz icin hesabi
 * kapatmakla dolandiricilik yapani kapatmak ayni sey degil. Kademeler
 * artarak gidiyor ve her biri gerekce istiyor.
 */
export type SanctionStatus =
  | 'none'
  | 'warned'      // uyari gonderildi, kisitlama yok
  | 'restricted'  // ilan veremez, uygulamayi kullanmaya devam eder
  | 'suspended'   // girisi kapali, bitis tarihli
  | 'banned';     // girisi kapali, suresiz

export const SANCTION_LABEL: Record<SanctionStatus, string> = {
  none: 'Temiz',
  warned: 'Uyarıldı',
  restricted: 'Kısıtlı',
  suspended: 'Askıda',
  banned: 'Yasaklı',
};

export const SANCTION_RENK: Record<SanctionStatus, 'yesil' | 'sari' | 'kirmizi' | 'gri'> = {
  none: 'yesil',
  warned: 'sari',
  restricted: 'sari',
  suspended: 'kirmizi',
  banned: 'kirmizi',
};

/** Girisi kapatilmasi gerekenler. Auth tarafinda da disabled olacak. */
export function girisiKapali(durum: SanctionStatus): boolean {
  return durum === 'suspended' || durum === 'banned';
}

export const SANCTIONS_COLLECTION = 'userSanctions';
export const DELETED_COLLECTION = 'deletedUsers';

/** Silinen hesap bu kadar gun sonra gercekten yok edilir. */
/**
 * Silme isaretinden kalici silmeye kadar gecen sure.
 *
 * Uygulamadaki HesapYasamDongusu.saklamaGunu ile ayni olmali:
 * kullanici "15 gun" gorup panelde 30 gun beklemek tutarsiz olur.
 */
export const SILME_BEKLEME_GUNU = 15;

export interface Sanction {
  status: SanctionStatus;
  reason: string | null;
  /** Askiya almada bitis; bu tarihten sonra kendiliginden kalkar. */
  until: string | null;
  updatedAt: string | null;
  updatedByEmail: string | null;
}

export interface SilmeKaydi {
  uid: string;
  email: string | null;
  displayName: string | null;
  reason: string | null;
  requestedAt: string | null;
  requestedByEmail: string | null;
  /** Bu tarihten sonra geri alinamaz. */
  purgeAfter: string | null;
}
