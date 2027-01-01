/** Panel yetkisi. Firebase custom claim olarak tasiniyor. */
export type AdminRole = 'super' | 'support';

export const ADMIN_ROLE_LABEL: Record<AdminRole, string> = {
  super: 'Süper Yönetici',
  support: 'Destek',
};

/** Destek personeli okur ve cevap yazar; silme ve yaptirim super'e ait. */
export function canMutate(role: AdminRole): boolean {
  return role === 'super';
}

export interface AdminSession {
  uid: string;
  email: string | null;
  name: string | null;
  role: AdminRole;
}

/** Ciftlik icindeki rol — uygulamadaki FarmRole ile ayni. */
export type FarmRole = 'owner' | 'admin' | 'member' | 'viewer';

export const FARM_ROLE_LABEL: Record<FarmRole, string> = {
  owner: 'Sahip',
  admin: 'Yönetici',
  member: 'Üye',
  viewer: 'Görüntüleyici',
};

export interface UserRow {
  uid: string;
  email: string | null;
  displayName: string | null;
  createdAt: string | null;
  lastSignInAt: string | null;
  disabled: boolean;
  /** farms koleksiyonundan hesaplanan gercek uyelikler. */
  farmIds: string[];
  isSuperAdmin: boolean;
  /** Panel yetkisi (custom claim). Uygulama kullanicisi degil, yonetici hesabi. */
  adminRole: AdminRole | null;
  /** Son giriste uygulamanin bildirdigi platform. Bilinmiyorsa null. */
  platform: Platform | null;
  platformSurum: string | null;
}

/** Uygulamanin kendi bildirdigi calisma ortami. */
export type Platform = 'ios' | 'android' | 'windows' | 'macos' | 'linux' | 'web';

export const PLATFORM_LABEL: Record<Platform, string> = {
  ios: 'iOS',
  android: 'Android',
  windows: 'Windows',
  macos: 'macOS',
  linux: 'Linux',
  web: 'Web',
};

export function platformOku(v: unknown): Platform | null {
  return typeof v === 'string' && v in PLATFORM_LABEL ? (v as Platform) : null;
}

export interface FarmRow {
  id: string;
  name: string;
  ownerId: string;
  ownerName: string | null;
  ownerEmail: string | null;
  createdAt: string | null;
  memberCount: number;
  /** Sahibinin Firebase Auth hesabi artik yok — artik veri. */
  sahipsiz: boolean;
  /** Silme kuyrugundaysa dolu. Listede silinecekler isaretli gorunsun. */
  deletedAt: string | null;
}

/** farms/{id} altindaki sayilabilir koleksiyonlar. */
export const FARM_COLLECTIONS = [
  'animals',
  'vehicles',
  'buildings',
  'fields',
  'stockItems',
  'documents',
  'milkRecords',
  'vaccinations',
  'fuelRecords',
  'maintenanceRecords',
  'stockMovements',
] as const;

export type FarmCollection = (typeof FARM_COLLECTIONS)[number];

export const FARM_COLLECTION_LABEL: Record<FarmCollection, string> = {
  animals: 'Hayvan',
  vehicles: 'Araç',
  buildings: 'Yapı',
  fields: 'Tarla',
  stockItems: 'Stok',
  documents: 'Belge',
  milkRecords: 'Süt kaydı',
  vaccinations: 'Aşı',
  fuelRecords: 'Yakıt',
  maintenanceRecords: 'Bakım',
  stockMovements: 'Stok hareketi',
};

/*
 * Bu iki etiket tablosu actions.ts'te duramaz: 'use server' dosyasi yalnizca
 * async fonksiyon disa aktarabilir. Nesne disa aktarinca Next o dosyadaki
 * butun islemleri calisma aninda 500 ile dusuruyor; derleme ve tip kontrolu
 * bunu yakalamiyor.
 */
export type MailHedefi = 'hepsi' | 'ciftlikSahipleri' | 'ilanVerenler';

export const MAIL_HEDEF_ADI: Record<MailHedefi, string> = {
  hepsi: 'Tüm kullanıcılar',
  ciftlikSahipleri: 'Çiftlik sahipleri',
  ilanVerenler: 'İlan vermiş olanlar',
};

export type DuyuruTipi = 'announcement' | 'update' | 'fix';

export const DUYURU_TIPI_ADI: Record<DuyuruTipi, string> = {
  announcement: 'Duyuru',
  update: 'Yenilik',
  fix: 'Düzeltme',
};
