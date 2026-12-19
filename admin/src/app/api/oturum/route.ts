import { NextResponse } from 'next/server';
import { adminAuth } from '@/lib/firebase-admin';
import { SESSION_COOKIE, SESSION_MAX_AGE_MS } from '@/lib/auth';

export const runtime = 'nodejs'; // Admin SDK Edge'de calismaz

/**
 * Giris: istemciden gelen ID token dogrulanir, panel yetkisi claim'den
 * okunur ve httpOnly bir oturum cerezi kurulur.
 *
 * Yetkisi olmayan bir hesap gecerli bir Firebase kullanicisi olsa bile
 * burada reddedilir — uygulamanin her kullanicisi ayni Auth havuzunda.
 */
export async function POST(request: Request) {
  let idToken: string;
  try {
    ({ idToken } = await request.json());
    if (typeof idToken !== 'string' || !idToken) throw new Error();
  } catch {
    return NextResponse.json({ hata: 'Geçersiz istek' }, { status: 400 });
  }

  try {
    const decoded = await adminAuth.verifyIdToken(idToken, true);
    const role = decoded.adminRole;

    if (role !== 'super' && role !== 'support') {
      // Kasten belirsiz: hesabin var olup olmadigini sizdirmayalim.
      return NextResponse.json(
        { hata: 'Bu hesabın panele erişim yetkisi yok.' },
        { status: 403 },
      );
    }

    const sessionCookie = await adminAuth.createSessionCookie(idToken, {
      expiresIn: SESSION_MAX_AGE_MS,
    });

    const response = NextResponse.json({ tamam: true });
    response.cookies.set(SESSION_COOKIE, sessionCookie, {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      path: '/',
      maxAge: SESSION_MAX_AGE_MS / 1000,
    });
    return response;
  } catch {
    return NextResponse.json({ hata: 'Giriş doğrulanamadı.' }, { status: 401 });
  }
}

/** Cikis. */
export async function DELETE() {
  const response = NextResponse.json({ tamam: true });
  response.cookies.set(SESSION_COOKIE, '', { path: '/', maxAge: 0 });
  return response;
}
