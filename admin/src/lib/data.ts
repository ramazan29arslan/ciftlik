import 'server-only';
import type { UserRecord } from 'firebase-admin/auth';
import { adminAuth, adminDb } from './firebase-admin';
import {
  DELETED_COLLECTION,
  SANCTIONS_COLLECTION,
  SILME_BEKLEME_GUNU,
  type Sanction,
  type SanctionStatus,
  type SilmeKaydi,
} from './sanctions';
import { istekDenetle, istekDurumu, kimlik, metin, type IstekDurumu } from './katilma';
import { suresiDoldu } from './temizlik';
import {
  FARM_COLLECTIONS,
  FARM_ROLE_LABEL,
  type AdminRole,
  type FarmCollection,
  type FarmRole,
  type FarmRow,
  type UserRow,
  platformOku,
} from './types';

/** Firestore Timestamp -> ISO. Sunucu/istemci sinirindan gecebilsin diye. */
function iso(v: unknown): string | null {
  if (!v) return null;
  if (typeof v === 'object' && v !== null && 'toDate' in v) {
    return (v as { toDate(): Date }).toDate().toISOString();
  }
  if (typeof v === 'string') return v;
  return null;
}

/**
 * Auth kullanicilari sayfali geliyor (bir seferde en fazla 1000).
 * Bu uygulamanin olceginde hepsini cekmek sorun degil; kullanici sayisi
 * binleri bulursa burasi sunucu tarafi aramaya cevrilmeli.
 */
const AZAMI_KULLANICI = 3000;

async function tumAuthKullanicilari(): Promise<UserRecord[]> {
  const hepsi: UserRecord[] = [];
  let sayfa: string | undefined;
  do {
    const sonuc = await adminAuth.listUsers(1000, sayfa);
    hepsi.push(...sonuc.users);
    sayfa = sonuc.pageToken;
  } while (sayfa && hepsi.length < AZAMI_KULLANICI);
  return hepsi;
}

/**
 * Kullanicinin gercek ciftlik uyelikleri.
 *
 * userProfiles.farmIds'e guvenmiyoruz: istemci yaziyor ve gercekten
 * bayatlayabiliyor (silinen ciftlik orada kalabiliyor, sonradan katilinan
 * ciftlik eksik olabiliyor). Tek dogru kaynak farms/{id}/members.
 */
async function uyeliklerHaritasi(): Promise<Map<string, string[]>> {
  const uyelikler = await adminDb.collectionGroup('members').get();
  const harita = new Map<string, string[]>();
  for (const d of uyelikler.docs) {
    const farmId = d.ref.parent.parent?.id;
    if (!farmId) continue;
    const mevcut = harita.get(d.id);
    if (mevcut) mevcut.push(farmId);
    else harita.set(d.id, [farmId]);
  }
  return harita;
}

export async function kullanicilariGetir(): Promise<UserRow[]> {
  const [authKullanicilar, profilSnap, uyelikler] = await Promise.all([
    tumAuthKullanicilari(),
    adminDb.collection('userProfiles').get(),
    uyeliklerHaritasi(),
  ]);

  const profiller = new Map(profilSnap.docs.map((d) => [d.id, d.data()]));

  return authKullanicilar
    .map((u): UserRow => {
      const p = profiller.get(u.uid) ?? {};
      return {
        uid: u.uid,
        email: u.email ?? null,
        displayName: u.displayName ?? (p.displayName as string | undefined) ?? null,
        createdAt: u.metadata.creationTime
          ? new Date(u.metadata.creationTime).toISOString()
          : null,
        lastSignInAt: u.metadata.lastSignInTime
          ? new Date(u.metadata.lastSignInTime).toISOString()
          : null,
        disabled: u.disabled,
        farmIds: uyelikler.get(u.uid) ?? [],
        isSuperAdmin: p.isSuperAdmin === true,
        adminRole: (u.customClaims?.adminRole as AdminRole | undefined) ?? null,
        platform: platformOku(p.lastPlatform),
        platformSurum: (p.lastPlatformVersion as string | undefined) ?? null,
      };
    })
    .sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''));
}

export interface UserDetail extends UserRow {
  phoneNumber: string | null;
  providers: string[];
  activeFarmId: string | null;
  /** Kullanicinin uye oldugu her ciftlik, oradaki roluyle. */
  uyelikler: { farmId: string; farmName: string; role: FarmRole; owner: boolean }[];
  ilanSayisi: number;
  yaptirim: Sanction;
  silinmeKaydi: SilmeKaydi | null;
}

export async function kullaniciGetir(uid: string): Promise<UserDetail | null> {
  let auth: UserRecord;
  try {
    auth = await adminAuth.getUser(uid);
  } catch {
    return null;
  }

  const profilDoc = await adminDb.collection('userProfiles').doc(uid).get();
  const p = profilDoc.data() ?? {};
  const farmIds: string[] = Array.isArray(p.farmIds) ? p.farmIds : [];

  // Uyelikler: profildeki her ciftligin adi ve oradaki rol.
  const uyelikler = await Promise.all(
    farmIds.map(async (farmId) => {
      const [farmDoc, memberDoc] = await Promise.all([
        adminDb.collection('farms').doc(farmId).get(),
        adminDb.collection('farms').doc(farmId).collection('members').doc(uid).get(),
      ]);
      const farm = farmDoc.data();
      return {
        farmId,
        farmName: (farm?.name as string | undefined) ?? '(silinmiş çiftlik)',
        role: ((memberDoc.data()?.role as FarmRole | undefined) ?? 'member') as FarmRole,
        owner: farm?.ownerId === uid,
      };
    }),
  );

  const [ilanlar, yaptirimDoc, silmeDoc] = await Promise.all([
    adminDb.collection('listings').where('sellerUserId', '==', uid).count().get(),
    adminDb.collection(SANCTIONS_COLLECTION).doc(uid).get(),
    adminDb.collection(DELETED_COLLECTION).doc(uid).get(),
  ]);

  const y = yaptirimDoc.data();
  const sd = silmeDoc.data();

  return {
    uid,
    email: auth.email ?? null,
    displayName: auth.displayName ?? (p.displayName as string | undefined) ?? null,
    createdAt: auth.metadata.creationTime
      ? new Date(auth.metadata.creationTime).toISOString()
      : null,
    lastSignInAt: auth.metadata.lastSignInTime
      ? new Date(auth.metadata.lastSignInTime).toISOString()
      : null,
    disabled: auth.disabled,
    farmIds,
    isSuperAdmin: p.isSuperAdmin === true,
    platform: platformOku(p.lastPlatform),
    platformSurum: (p.lastPlatformVersion as string | undefined) ?? null,
    phoneNumber: auth.phoneNumber ?? null,
    providers: auth.providerData.map((d) => d.providerId),
    adminRole: (auth.customClaims?.adminRole as AdminRole | undefined) ?? null,
    activeFarmId: (p.activeFarmId as string | undefined) ?? null,
    uyelikler,
    ilanSayisi: ilanlar.data().count,
    yaptirim: {
      status: (y?.status as SanctionStatus | undefined) ?? 'none',
      reason: (y?.reason as string | undefined) ?? null,
      until: iso(y?.until),
      updatedAt: iso(y?.updatedAt),
      updatedByEmail: (y?.updatedByEmail as string | undefined) ?? null,
    },
    silinmeKaydi: sd
      ? {
          uid,
          email: (sd.email as string | undefined) ?? null,
          displayName: (sd.displayName as string | undefined) ?? null,
          reason: (sd.reason as string | undefined) ?? null,
          requestedAt: iso(sd.requestedAt),
          requestedByEmail: (sd.requestedByEmail as string | undefined) ?? null,
          purgeAfter: iso(sd.purgeAfter),
        }
      : null,
  };
}

export async function ciftlikleriGetir(): Promise<FarmRow[]> {
  const [snap, authKullanicilar] = await Promise.all([
    adminDb.collection('farms').orderBy('createdAt', 'desc').get(),
    tumAuthKullanicilari(),
  ]);
  const yasayanUid = new Set(authKullanicilar.map((u) => u.uid));

  // Sahiplerin adlarini tek seferde cekelim, ciftlik basina sorgu atmayalim.
  const sahipIdleri = [...new Set(snap.docs.map((d) => d.data().ownerId as string))].filter(
    Boolean,
  );
  const sahipler = new Map<string, { name: string | null; email: string | null }>();
  await Promise.all(
    sahipIdleri.map(async (id) => {
      const doc = await adminDb.collection('userProfiles').doc(id).get();
      const d = doc.data();
      sahipler.set(id, {
        name: (d?.displayName as string | undefined) ?? null,
        email: (d?.email as string | undefined) ?? null,
      });
    }),
  );

  return Promise.all(
    snap.docs.map(async (doc): Promise<FarmRow> => {
      const d = doc.data();
      const uyeSayisi = await doc.ref.collection('members').count().get();
      const sahip = sahipler.get(d.ownerId as string);
      return {
        id: doc.id,
        name: (d.name as string | undefined) ?? '(isimsiz)',
        ownerId: (d.ownerId as string | undefined) ?? '',
        ownerName: sahip?.name ?? null,
        ownerEmail: sahip?.email ?? null,
        createdAt: iso(d.createdAt),
        memberCount: uyeSayisi.data().count,
        sahipsiz: !yasayanUid.has(d.ownerId as string),
        deletedAt: iso(d.deletedAt),
      };
    }),
  );
}

export interface FarmDetail extends FarmRow {
  uyeler: {
    uid: string;
    displayName: string;
    email: string;
    role: FarmRole;
    joinedAt: string | null;
  }[];
  sayilar: Record<FarmCollection, number>;
  /** Silme kuyrugundaysa dolu. Detay sayfasi silme/geri alma secimini buna gore yapiyor. */
  deletedAt: string | null;
  deleteReason: string | null;
  /** Saklama suresi bittiyse geri alinamaz; dugme de gosterilmiyor. */
  geriAlinabilir: boolean;
}

export async function ciftlikGetir(farmId: string): Promise<FarmDetail | null> {
  const doc = await adminDb.collection('farms').doc(farmId).get();
  if (!doc.exists) return null;
  const d = doc.data()!;

  const [uyeSnap, sahipDoc, sahipYasiyor, ...sayimlar] = await Promise.all([
    doc.ref.collection('members').get(),
    adminDb.collection('userProfiles').doc(d.ownerId as string).get(),
    adminAuth
      .getUser(d.ownerId as string)
      .then(() => true)
      .catch(() => false),
    ...FARM_COLLECTIONS.map((c) => doc.ref.collection(c).count().get()),
  ]);

  const sayilar = Object.fromEntries(
    FARM_COLLECTIONS.map((c, i) => [c, sayimlar[i].data().count]),
  ) as Record<FarmCollection, number>;

  return {
    id: farmId,
    name: (d.name as string | undefined) ?? '(isimsiz)',
    ownerId: (d.ownerId as string | undefined) ?? '',
    ownerName: (sahipDoc.data()?.displayName as string | undefined) ?? null,
    ownerEmail: (sahipDoc.data()?.email as string | undefined) ?? null,
    createdAt: iso(d.createdAt),
    memberCount: uyeSnap.size,
    sahipsiz: !sahipYasiyor,
    deletedAt: iso(d.deletedAt),
    deleteReason: (d.deleteReason as string | undefined) ?? null,
    geriAlinabilir: d.deletedAt != null && !suresiDoldu(d.deletedAt),
    uyeler: uyeSnap.docs.map((m) => {
      const md = m.data();
      return {
        uid: m.id,
        displayName: (md.displayName as string | undefined) ?? '',
        email: (md.email as string | undefined) ?? '',
        role: ((md.role as FarmRole | undefined) ?? 'member') as FarmRole,
        joinedAt: iso(md.joinedAt),
      };
    }),
    sayilar,
  };
}

/** Bir ciftligin tek bir alt koleksiyonundaki kayitlar. */
export async function ciftlikKayitlari(
  farmId: string,
  koleksiyon: FarmCollection,
  limit = 200,
): Promise<Record<string, unknown>[]> {
  const snap = await adminDb
    .collection('farms')
    .doc(farmId)
    .collection(koleksiyon)
    .limit(limit)
    .get();

  return snap.docs.map((d) => {
    const ham = d.data();
    // Timestamp'leri ISO'ya cevir, aksi halde istemciye gecirilemez.
    const temiz: Record<string, unknown> = { id: d.id };
    for (const [k, v] of Object.entries(ham)) {
      temiz[k] =
        v && typeof v === 'object' && 'toDate' in v
          ? (v as { toDate(): Date }).toDate().toISOString()
          : v;
    }
    return temiz;
  });
}

export interface PanelOzet {
  kullanici: number;
  yeniKullanici7: number;
  engelli: number;
  ciftlik: number;
  yeniCiftlik7: number;
  hayvan: number;
  arac: number;
  ilan: number;
  aktifIlan: number;
  bekleyenDestek: number;
  bekleyenSikayet: number;
  cokCiftlikIstegi: number;
  /** Sahibinin Auth hesabi silinmis ciftlikler. */
  sahipsizCiftlik: number;
  /** Auth karsiligi olmayan userProfiles belgeleri. */
  oksuzProfil: number;
  /** Son 14 gunun gunluk yeni kayit sayisi, eskiden yeniye. */
  kayitEgrisi: { gun: string; sayi: number }[];
}

export async function panelOzeti(): Promise<PanelOzet> {
  const yediGunOnce = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);

  const [kullanicilar, ciftlikSnap, profilSnap, ilanSnap, destekSnap, sikayetSnap, istekSnap] =
    await Promise.all([
      tumAuthKullanicilari(),
      adminDb.collection('farms').get(),
      adminDb.collection('userProfiles').get(),
      adminDb.collection('listings').get(),
      adminDb.collection('feedback').where('status', '==', 'pending').count().get(),
      adminDb.collection('reports').where('status', '==', 'pending').count().get(),
      adminDb.collection('multiFarmRequests').where('status', '==', 'pending').count().get(),
    ]);

  // Son 14 gunun kayit egrisi. Auth'un creationTime'i yeterli, ayri bir
  // ozet belgesi tutmaya gerek yok.
  const kayitEgrisi: { gun: string; sayi: number }[] = [];
  for (let i = 13; i >= 0; i--) {
    const g = new Date();
    g.setHours(0, 0, 0, 0);
    g.setDate(g.getDate() - i);
    const ertesi = new Date(g.getTime() + 24 * 60 * 60 * 1000);
    kayitEgrisi.push({
      gun: g.toISOString().slice(0, 10),
      sayi: kullanicilar.filter((u) => {
        if (!u.metadata.creationTime) return false;
        const t = new Date(u.metadata.creationTime).getTime();
        return t >= g.getTime() && t < ertesi.getTime();
      }).length,
    });
  }

  // Hayvan ve arac toplamlari ciftlik basina birer sayim sorgusu.
  // Bu olcekte ucuz; yuzlerce ciftlige cikarsa gunluk bir ozet
  // belgesine tasinmali.
  const sayimlar = await Promise.all(
    ciftlikSnap.docs.map(async (d) => {
      const [h, a] = await Promise.all([
        d.ref.collection('animals').count().get(),
        d.ref.collection('vehicles').count().get(),
      ]);
      return { hayvan: h.data().count, arac: a.data().count };
    }),
  );

  const ilanlar = ilanSnap.docs.map((d) => d.data());

  // Artik veri: hesabi silinmis ama Firestore kaydi duran kullanicilar.
  const yasayanUid = new Set(kullanicilar.map((u) => u.uid));
  const oksuzProfil = profilSnap.docs.filter((d) => !yasayanUid.has(d.id)).length;
  const sahipsizCiftlik = ciftlikSnap.docs.filter(
    (d) => !yasayanUid.has(d.data().ownerId as string),
  ).length;

  return {
    kullanici: kullanicilar.length,
    yeniKullanici7: kullanicilar.filter(
      (u) => u.metadata.creationTime && new Date(u.metadata.creationTime) >= yediGunOnce,
    ).length,
    engelli: kullanicilar.filter((u) => u.disabled).length,
    ciftlik: ciftlikSnap.size,
    yeniCiftlik7: ciftlikSnap.docs.filter((d) => {
      const t = iso(d.data().createdAt);
      return t ? new Date(t) >= yediGunOnce : false;
    }).length,
    hayvan: sayimlar.reduce((t, s) => t + s.hayvan, 0),
    arac: sayimlar.reduce((t, s) => t + s.arac, 0),
    ilan: ilanSnap.size,
    aktifIlan: ilanlar.filter((l) => (l.status ?? 'active') === 'active').length,
    bekleyenDestek: destekSnap.data().count,
    bekleyenSikayet: sikayetSnap.data().count,
    cokCiftlikIstegi: istekSnap.data().count,
    sahipsizCiftlik,
    oksuzProfil,
    kayitEgrisi,
  };
}

export interface IlanRow {
  id: string;
  title: string;
  category: string | null;
  status: string;
  price: number | null;
  city: string | null;
  sellerUserId: string;
  sellerName: string | null;
  viewCount: number;
  photoCount: number;
  createdAt: string | null;
}

export async function ilanlariGetir(): Promise<IlanRow[]> {
  const snap = await adminDb.collection('listings').get();
  return snap.docs
    .map((d): IlanRow => {
      const l = d.data();
      return {
        id: d.id,
        title: (l.title as string | undefined) ?? '(başlıksız)',
        category: (l.category as string | undefined) ?? null,
        status: (l.status as string | undefined) ?? 'active',
        price: typeof l.price === 'number' ? l.price : null,
        city: (l.city as string | undefined) ?? null,
        sellerUserId: (l.sellerUserId as string | undefined) ?? '',
        sellerName: (l.sellerName as string | undefined) ?? null,
        viewCount: typeof l.viewCount === 'number' ? l.viewCount : 0,
        photoCount: Array.isArray(l.photoUrls) ? l.photoUrls.length : 0,
        createdAt: iso(l.createdAt),
      };
    })
    .sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''));
}

export interface GunlukRow {
  id: string;
  action: string;
  targetType: string;
  targetId: string;
  reason: string | null;
  adminEmail: string | null;
  adminRole: string | null;
  at: string | null;
  details: Record<string, unknown> | null;
}

export async function gunlugeBak(limit = 300): Promise<GunlukRow[]> {
  const snap = await adminDb
    .collection('adminAuditLogs')
    .orderBy('at', 'desc')
    .limit(limit)
    .get();

  return snap.docs.map((d): GunlukRow => {
    const g = d.data();
    return {
      id: d.id,
      action: (g.action as string | undefined) ?? '',
      targetType: (g.targetType as string | undefined) ?? '',
      targetId: (g.targetId as string | undefined) ?? '',
      reason: (g.reason as string | undefined) ?? null,
      adminEmail: (g.adminEmail as string | undefined) ?? null,
      adminRole: (g.adminRole as string | undefined) ?? null,
      at: iso(g.at),
      details: (g.details as Record<string, unknown> | undefined) ?? null,
    };
  });
}


/** Silinmek uzere isaretlenmis hesaplar. */
export async function silinenleriGetir(): Promise<SilmeKaydi[]> {
  const snap = await adminDb.collection(DELETED_COLLECTION).get();
  return snap.docs
    .map((d): SilmeKaydi => {
      const s = d.data();
      return {
        uid: d.id,
        email: (s.email as string | undefined) ?? null,
        displayName: (s.displayName as string | undefined) ?? null,
        reason: (s.reason as string | undefined) ?? null,
        requestedAt: iso(s.requestedAt),
        requestedByEmail: (s.requestedByEmail as string | undefined) ?? null,
        purgeAfter: iso(s.purgeAfter),
      };
    })
    .sort((a, b) => (a.purgeAfter ?? '').localeCompare(b.purgeAfter ?? ''));
}

/** Suresi dolmus askilar — panelde hatirlatma icin. */
export async function suresiDolmusAskilar(): Promise<{ uid: string; until: string | null }[]> {
  const snap = await adminDb
    .collection(SANCTIONS_COLLECTION)
    .where('status', '==', 'suspended')
    .get();
  const simdi = Date.now();
  return snap.docs
    .map((d) => ({ uid: d.id, until: iso(d.data().until) }))
    .filter((s) => s.until !== null && new Date(s.until).getTime() <= simdi);
}

export interface MailKaydi {
  id: string;
  konu: string;
  metin: string;
  hedefAdi: string;
  aliciSayisi: number;
  gonderilen: number;
  basarisizSayisi: number;
  gonderenEmail: string | null;
  gonderildi: string | null;
}

export async function mailKayitlariGetir(): Promise<MailKaydi[]> {
  const snap = await adminDb
    .collection('mailLogs')
    .orderBy('gonderildi', 'desc')
    .limit(100)
    .get();

  return snap.docs.map((d): MailKaydi => {
    const m = d.data();
    return {
      id: d.id,
      konu: (m.konu as string | undefined) ?? '',
      metin: (m.metin as string | undefined) ?? '',
      hedefAdi: (m.hedefAdi as string | undefined) ?? '',
      aliciSayisi: (m.aliciSayisi as number | undefined) ?? 0,
      gonderilen: (m.gonderilen as number | undefined) ?? 0,
      basarisizSayisi: (m.basarisizSayisi as number | undefined) ?? 0,
      gonderenEmail: (m.gonderenEmail as string | undefined) ?? null,
      gonderildi: iso(m.gonderildi),
    };
  });
}

export interface DestekKaydi {
  id: string;
  userId: string;
  userEmail: string;
  userName: string;
  type: string;
  message: string;
  status: string;
  adminReply: string | null;
  repliedAt: string | null;
  repliedByEmail: string | null;
  createdAt: string | null;
}

export async function destekGetir(): Promise<DestekKaydi[]> {
  const snap = await adminDb.collection('feedback').get();
  return snap.docs
    .map((d): DestekKaydi => {
      const f = d.data();
      return {
        id: d.id,
        userId: (f.userId as string | undefined) ?? '',
        userEmail: (f.userEmail as string | undefined) ?? '',
        userName: (f.userName as string | undefined) ?? '',
        type: (f.type as string | undefined) ?? 'question',
        message: (f.message as string | undefined) ?? '',
        status: (f.status as string | undefined) ?? 'pending',
        adminReply: (f.adminReply as string | undefined) ?? null,
        repliedAt: iso(f.repliedAt),
        repliedByEmail: (f.repliedByEmail as string | undefined) ?? null,
        createdAt: iso(f.createdAt),
      };
    })
    // Cevaplanmamislar once, icinde en eskisi once: bekleyen kimse
    // unutulmasin.
    .sort((a, b) => {
      if (a.status !== b.status) return a.status === 'pending' ? -1 : 1;
      return (a.createdAt ?? '').localeCompare(b.createdAt ?? '');
    });
}

export interface DuyuruKaydi {
  id: string;
  title: string;
  body: string;
  type: string;
  version: string | null;
  createdAt: string | null;
  createdBy: string | null;
}

export async function duyurulariGetir(): Promise<DuyuruKaydi[]> {
  const snap = await adminDb.collection('app_announcements').get();
  return snap.docs
    .map((d): DuyuruKaydi => {
      const a = d.data();
      return {
        id: d.id,
        title: (a.title as string | undefined) ?? '',
        body: (a.body as string | undefined) ?? '',
        type: (a.type as string | undefined) ?? 'announcement',
        version: (a.version as string | undefined) ?? null,
        createdAt: iso(a.createdAt),
        createdBy: (a.createdBy as string | undefined) ?? null,
      };
    })
    .sort((a, b) => (b.createdAt ?? '').localeCompare(a.createdAt ?? ''));
}

export interface SikayetKaydi {
  id: string;
  targetType: string;
  targetId: string;
  targetOwnerId: string | null;
  reason: string;
  reasonLabel: string;
  detail: string | null;
  reporterId: string;
  reporterEmail: string | null;
  reporterName: string | null;
  status: string;
  resolution: string | null;
  resolvedByEmail: string | null;
  resolvedAt: string | null;
  createdAt: string | null;
}

/** Ayni hedefe gelen sikayetler bir arada: tekrar eden sikayet sinyaldir. */
export interface SikayetGrubu {
  targetType: string;
  targetId: string;
  targetOwnerId: string | null;
  baslik: string | null;
  sikayetler: SikayetKaydi[];
  bekleyen: number;
}

export async function sikayetleriGetir(): Promise<SikayetGrubu[]> {
  const snap = await adminDb.collection('reports').get();

  const kayitlar = snap.docs.map((d): SikayetKaydi => {
    const r = d.data();
    return {
      id: d.id,
      targetType: (r.targetType as string | undefined) ?? 'listing',
      targetId: (r.targetId as string | undefined) ?? '',
      targetOwnerId: (r.targetOwnerId as string | undefined) ?? null,
      reason: (r.reason as string | undefined) ?? 'other',
      reasonLabel: (r.reasonLabel as string | undefined) ?? '',
      detail: (r.detail as string | undefined) ?? null,
      reporterId: (r.reporterId as string | undefined) ?? '',
      reporterEmail: (r.reporterEmail as string | undefined) ?? null,
      reporterName: (r.reporterName as string | undefined) ?? null,
      status: (r.status as string | undefined) ?? 'pending',
      resolution: (r.resolution as string | undefined) ?? null,
      resolvedByEmail: (r.resolvedByEmail as string | undefined) ?? null,
      resolvedAt: iso(r.resolvedAt),
      createdAt: iso(r.createdAt),
    };
  });

  // Sikayet edilen ilanlarin basliklarini tek seferde al.
  const ilanIdleri = [
    ...new Set(kayitlar.filter((k) => k.targetType === 'listing').map((k) => k.targetId)),
  ].filter(Boolean);

  const basliklar = new Map<string, string>();
  await Promise.all(
    ilanIdleri.map(async (id) => {
      const doc = await adminDb.collection('listings').doc(id).get();
      const t = doc.data()?.title as string | undefined;
      basliklar.set(id, t ?? '(silinmiş ilan)');
    }),
  );

  const gruplar = new Map<string, SikayetGrubu>();
  for (const k of kayitlar) {
    const anahtar = `${k.targetType}:${k.targetId}`;
    if (!gruplar.has(anahtar)) {
      gruplar.set(anahtar, {
        targetType: k.targetType,
        targetId: k.targetId,
        targetOwnerId: k.targetOwnerId,
        baslik: k.targetType === 'listing' ? (basliklar.get(k.targetId) ?? null) : null,
        sikayetler: [],
        bekleyen: 0,
      });
    }
    const g = gruplar.get(anahtar)!;
    g.sikayetler.push(k);
    if (k.status === 'pending') g.bekleyen += 1;
  }

  return [...gruplar.values()]
    .map((g) => ({
      ...g,
      sikayetler: g.sikayetler.sort((a, b) =>
        (b.createdAt ?? '').localeCompare(a.createdAt ?? ''),
      ),
    }))
    // Once bekleyeni cok olanlar: tekrar eden sikayet oncelikli.
    .sort((a, b) => b.bekleyen - a.bekleyen || b.sikayetler.length - a.sikayetler.length);
}

export interface KatilmaIstegi {
  id: string;
  userId: string;
  userName: string | null;
  userEmail: string | null;
  farmId: string;
  farmName: string;
  /** Davet kodundaki rol; kod bulunamadiysa null. */
  rol: FarmRole | null;
  inviteCode: string | null;
  durum: IstekDurumu;
  requestedAt: string | null;
  reviewedAt: string | null;
  redNedeni: string | null;
  /** Doluysa onaylanamaz; nedeni yoneticiye gosteriliyor. */
  engel: string | null;
  /** Kullanicinin bugun uye oldugu ciftlikler. */
  mevcutCiftlikler: { id: string; name: string }[];
}

/** Ikinci (ve sonraki) ciftlige katilma istekleri. */
export async function katilmaIstekleriniGetir(): Promise<KatilmaIstegi[]> {
  const snap = await adminDb.collection('multiFarmRequests').get();
  if (snap.empty) return [];

  const [authKullanicilar, uyelikler, ciftlikSnap] = await Promise.all([
    tumAuthKullanicilari(),
    uyeliklerHaritasi(),
    adminDb.collection('farms').get(),
  ]);
  const hesaplar = new Map(authKullanicilar.map((u) => [u.uid, u]));
  const ciftlikler = new Map(ciftlikSnap.docs.map((d) => [d.id, d.data()]));

  const istekler = await Promise.all(
    snap.docs.map(async (d): Promise<KatilmaIstegi> => {
      const i = d.data();
      const userId = kimlik(i.userId) ?? '';
      const farmId = kimlik(i.farmId) ?? '';
      const kod = kimlik(i.inviteCode);
      const durum = istekDurumu(i.status);
      const hesap = hesaplar.get(userId);
      const ciftlik = ciftlikler.get(farmId);

      // Davet yalnizca karar verilecek isteklerde okunuyor.
      let rol = typeof i.role === 'string' && i.role in FARM_ROLE_LABEL ? (i.role as FarmRole) : null;
      let engel: string | null = null;
      if (durum === 'pending') {
        const davet = kod
          ? (await adminDb.collection('farmInvites').doc(kod).get()).data()
          : undefined;
        const davetEdenUid = kimlik(davet?.createdBy);
        const davetEden =
          ciftlik && davetEdenUid
            ? (
                await adminDb
                  .collection('farms')
                  .doc(farmId)
                  .collection('members')
                  .doc(davetEdenUid)
                  .get()
              ).data()
            : undefined;
        ({ rol, engel } = istekDenetle({
          istek: i,
          davet,
          ciftlik,
          davetEden,
          hesapAcik: hesap !== undefined && !hesap.disabled,
        }));
      }

      return {
        id: d.id,
        userId,
        // Ad ve e-posta once Auth'tan: istekteki degerleri istemci yaziyor.
        userName: hesap?.displayName ?? metin(i.userName),
        userEmail: hesap?.email ?? metin(i.userEmail),
        farmId,
        farmName: metin(ciftlik?.name) ?? metin(i.farmName) ?? '(silinmiş çiftlik)',
        rol,
        inviteCode: kod,
        durum,
        requestedAt: iso(i.requestedAt),
        reviewedAt: iso(i.reviewedAt),
        redNedeni: metin(i.rejectReason),
        engel,
        mevcutCiftlikler: (uyelikler.get(userId) ?? [])
          .filter((id) => ciftlikler.has(id) && !ciftlikler.get(id)?.deletedAt)
          .map((id) => ({
            id,
            name: (ciftlikler.get(id)?.name as string | undefined) ?? '(isimsiz)',
          })),
      };
    }),
  );

  // Bekleyenler once ve en eskisi basta; sonuclananlar yeniden eskiye.
  return istekler.sort((a, b) => {
    const ab = a.durum === 'pending';
    if (ab !== (b.durum === 'pending')) return ab ? -1 : 1;
    return ab
      ? (a.requestedAt ?? '').localeCompare(b.requestedAt ?? '')
      : (b.reviewedAt ?? '').localeCompare(a.reviewedAt ?? '');
  });
}


// ── Silme kuyrugu: kullanicinin kendi baslattiklari ──────────

export interface BekleyenSilme {
  uid: string;
  email: string | null;
  displayName: string | null;
  deletedAt: string | null;
  /** Bu tarihten sonra kalici silinir. */
  purgeAfter: string | null;
  kalanGun: number;
}

export interface BekleyenCiftlikSilme {
  id: string;
  name: string;
  deletedBy: string | null;
  /** 'owner' = ciftlik dogrudan silindi, 'ownerAccount' = sahibi hesabini sildi. */
  deleteReason: string | null;
  deletedAt: string | null;
  purgeAfter: string | null;
  kalanGun: number;
}

function kalan(deletedAt: Date | null): { purgeAfter: string | null; kalanGun: number } {
  if (!deletedAt) return { purgeAfter: null, kalanGun: 0 };
  const bitis = new Date(deletedAt.getTime() + SILME_BEKLEME_GUNU * 864e5);
  const gun = Math.ceil((bitis.getTime() - Date.now()) / 864e5);
  return { purgeAfter: bitis.toISOString(), kalanGun: gun < 0 ? 0 : gun };
}

/** Kullanicinin uygulamadan kendi baslattigi hesap silmeleri. */
export async function kendiSilmeTalepleri(): Promise<BekleyenSilme[]> {
  const snap = await adminDb
    .collection('userProfiles')
    .where('accountStatus', '==', 'pendingDelete')
    .get();

  return snap.docs
    .map((d) => {
      const v = d.data();
      const t = v.deletedAt?.toDate?.() ?? null;
      return {
        uid: d.id,
        email: (v.email as string | undefined) ?? null,
        displayName: (v.displayName as string | undefined) ?? null,
        deletedAt: t ? t.toISOString() : null,
        ...kalan(t),
      };
    })
    .sort((a, b) => a.kalanGun - b.kalanGun);
}

/** Silme kuyrugundaki ciftlikler. */
export async function silinecekCiftlikler(): Promise<BekleyenCiftlikSilme[]> {
  const snap = await adminDb.collection('farms').where('deletedAt', '!=', null).get();

  return snap.docs
    .map((d) => {
      const v = d.data();
      const t = v.deletedAt?.toDate?.() ?? null;
      return {
        id: d.id,
        name: (v.name as string | undefined) ?? '(isimsiz)',
        deletedBy: (v.deletedBy as string | undefined) ?? null,
        deleteReason: (v.deleteReason as string | undefined) ?? null,
        deletedAt: t ? t.toISOString() : null,
        ...kalan(t),
      };
    })
    .sort((a, b) => a.kalanGun - b.kalanGun);
}
