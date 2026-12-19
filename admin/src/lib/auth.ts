import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import { adminAuth } from './firebase-admin';
import type { AdminRole, AdminSession } from './types';

export const SESSION_COOKIE = 'ciftlik_admin_session';
export const SESSION_MAX_AGE_MS = 1000 * 60 * 60 * 8; // 8 saat

/**
 * Oturum cerezini dogrular ve panel yetkisini okur.
 *
 * Yetki custom claim'de tutuluyor, Firestore'da degil: kullanici kendi
 * profiline yazabiliyor, dolayisiyla oradaki bir bayrak yetki icin
 * guvenilir degil. Claim'i yalnizca Admin SDK yazabilir.
 *
 * checkRevoked: true — yetkisi alinan ya da parolasi degisen bir admin
 * cerezinin suresi dolana kadar icerde kalmasin.
 */
export async function getSession(): Promise<AdminSession | null> {
  const cookie = (await cookies()).get(SESSION_COOKIE)?.value;
  if (!cookie) return null;

  try {
    const decoded = await adminAuth.verifySessionCookie(cookie, true);
    const role = decoded.adminRole as AdminRole | undefined;
    if (role !== 'super' && role !== 'support') return null;

    return {
      uid: decoded.uid,
      email: decoded.email ?? null,
      name: (decoded.name as string | undefined) ?? null,
      role,
    };
  } catch {
    // Suresi dolmus, iptal edilmis ya da bozuk cerez.
    return null;
  }
}

/** Sayfa icin: oturum yoksa girise yollar. */
export async function requireSession(): Promise<AdminSession> {
  const session = await getSession();
  if (!session) redirect('/giris');
  return session;
}

/** Yazma islemi icin: destek personeli reddedilir. */
export async function requireSuper(): Promise<AdminSession> {
  const session = await requireSession();
  if (session.role !== 'super') redirect('/?yetkisiz=1');
  return session;
}
