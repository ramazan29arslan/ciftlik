import { cert, getApp, getApps, initializeApp, type App, type ServiceAccount } from 'firebase-admin/app';
import { getAuth, type Auth } from 'firebase-admin/auth';
import { getFirestore, type Firestore } from 'firebase-admin/firestore';
import { getStorage, type Storage } from 'firebase-admin/storage';

/**
 * Admin SDK guvenlik kurallarini atlar: panel butun kullanicilari ve
 * ciftlikleri bu sayede gorebiliyor. Yetki kontrolu bu yuzden tamamen
 * bizim elimizde (src/lib/auth.ts), Firestore kurallari korumuyor.
 *
 * Baslatma tembel: Vercel derlemesi sirasinda sayfalar iceri aktarilirken
 * calismasin, yoksa derleme calisma zamani gizli anahtarlarina ihtiyac
 * duyar ve ortam degiskenleri olmadan patlar.
 *
 * Anahtar iki yoldan gelebilir:
 *  - Ortam degiskenleri (FIREBASE_PROJECT_ID / CLIENT_EMAIL / PRIVATE_KEY)
 *  - GOOGLE_APPLICATION_CREDENTIALS ile gosterilen serviceAccount.json
 */
function kimlik(): ServiceAccount | undefined {
  const projectId = process.env.FIREBASE_PROJECT_ID;
  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  const privateKey = process.env.FIREBASE_PRIVATE_KEY;

  if (projectId && clientEmail && privateKey) {
    return {
      projectId,
      clientEmail,
      // Ortam degiskeninde satir sonlari \n metni olarak saklaniyor.
      privateKey: privateKey.replace(/\\n/g, '\n'),
    };
  }
  return undefined;
}

let uygulama: App | undefined;

function app(): App {
  if (uygulama) return uygulama;
  if (getApps().length > 0) return (uygulama = getApp());

  const k = kimlik();
  if (k) {
    uygulama = initializeApp({ credential: cert(k), projectId: k.projectId });
  } else if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    // Admin SDK dosyayi kendisi bulur.
    uygulama = initializeApp();
  } else {
    throw new Error(
      'Firebase kimlik bilgisi yok. FIREBASE_PROJECT_ID, FIREBASE_CLIENT_EMAIL ve ' +
        'FIREBASE_PRIVATE_KEY tanimlayin ya da GOOGLE_APPLICATION_CREDENTIALS ile ' +
        'serviceAccount.json dosyasini gosterin.',
    );
  }
  return uygulama;
}

/**
 * Proxy: ozelligine ilk erisildiginde SDK baslatilir. Boylece
 * "import { adminDb }" tek basina hicbir sey calistirmaz.
 */
function tembel<T extends object>(uret: () => T): T {
  let gercek: T | undefined;
  const al = () => (gercek ??= uret());
  return new Proxy({} as T, {
    get: (_, ad) => {
      const hedef = al() as Record<string | symbol, unknown>;
      const deger = hedef[ad];
      // Metotlar gercek nesneye bagli kalmali, aksi halde SDK icindeki
      // "this" Proxy'yi gosterir.
      return typeof deger === 'function' ? (deger as (...a: unknown[]) => unknown).bind(hedef) : deger;
    },
  });
}

export const adminAuth: Auth = tembel(() => getAuth(app()));
export const adminDb: Firestore = tembel(() => getFirestore(app()));
export const adminStorage: Storage = tembel(() => getStorage(app()));

/** Varsayilan depo kovasi. Fotograflar burada: farms/… ve listings/… */
export function kova() {
  const ad =
    process.env.FIREBASE_STORAGE_BUCKET ??
    `${process.env.FIREBASE_PROJECT_ID ?? 'ciftlik-yonetim-1'}.firebasestorage.app`;
  return adminStorage.bucket(ad);
}
