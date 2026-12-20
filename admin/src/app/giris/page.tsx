'use client';

import { GoogleAuthProvider, signInWithEmailAndPassword, signInWithPopup, type User } from 'firebase/auth';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import { clientAuth } from '@/lib/firebase-client';

export default function GirisSayfasi() {
  const router = useRouter();
  const [eposta, setEposta] = useState('');
  const [parola, setParola] = useState('');
  const [hata, setHata] = useState<string | null>(null);
  const [bekliyor, setBekliyor] = useState<'parola' | 'google' | null>(null);

  /** Firebase oturumu kuruldu; panel cerezini al. */
  async function oturumKur(user: User) {
    const idToken = await user.getIdToken();
    const res = await fetch('/api/oturum', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken }),
    });

    if (!res.ok) {
      const { hata } = await res.json().catch(() => ({ hata: null }));
      setHata(hata ?? 'Giriş yapılamadı.');
      // Yetkisiz hesabin Firebase oturumu acik kalmasin.
      await clientAuth().signOut();
      return;
    }

    router.replace('/');
    router.refresh();
  }

  async function gonder(e: React.FormEvent) {
    e.preventDefault();
    setHata(null);
    setBekliyor('parola');
    try {
      const cred = await signInWithEmailAndPassword(clientAuth(), eposta, parola);
      await oturumKur(cred.user);
    } catch {
      setHata('E-posta veya parola hatalı.');
    } finally {
      setBekliyor(null);
    }
  }

  async function googleIle() {
    setHata(null);
    setBekliyor('google');
    try {
      const saglayici = new GoogleAuthProvider();
      // Hesap secimi her seferinde sorulsun: yonetici hesabi yanlislikla
      // tarayicida acik olan baska bir hesapla karismasin.
      saglayici.setCustomParameters({ prompt: 'select_account' });
      const cred = await signInWithPopup(clientAuth(), saglayici);
      await oturumKur(cred.user);
    } catch (e) {
      const kod = (e as { code?: string })?.code ?? '';
      if (kod === 'auth/popup-closed-by-user' || kod === 'auth/cancelled-popup-request') {
        // Kullanici vazgecti; hata gostermeye gerek yok.
      } else if (kod === 'auth/unauthorized-domain') {
        setHata('Bu adres Firebase’de yetkili alan adları arasında değil.');
      } else {
        setHata('Google ile giriş yapılamadı.');
      }
    } finally {
      setBekliyor(null);
    }
  }

  const mesgul = bekliyor !== null;

  return (
    <main className="flex min-h-screen items-center justify-center bg-gradient-to-br from-marka-700 to-marka-900 px-4">
      <div className="w-full max-w-sm">
        <div className="mb-8 text-center">
          <div className="mx-auto mb-4 flex h-14 w-14 items-center justify-center rounded-2xl bg-white/10 text-3xl">
            🚜
          </div>
          <h1 className="text-xl font-semibold text-white">Çiftlik Yönetim</h1>
          <p className="mt-1 text-sm text-marka-200">Yönetim Paneli</p>
        </div>

        <div className="kart space-y-4 p-6">
          <button
            type="button"
            onClick={googleIle}
            disabled={mesgul}
            className="flex w-full items-center justify-center gap-2.5 rounded-lg border border-slate-300 bg-white px-4 py-2.5 text-sm font-medium text-slate-700 transition hover:bg-slate-50 disabled:opacity-60"
          >
            <svg className="h-4 w-4" viewBox="0 0 48 48" aria-hidden="true">
              <path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z" />
              <path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z" />
              <path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z" />
              <path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z" />
            </svg>
            {bekliyor === 'google' ? 'Google açılıyor…' : 'Google ile giriş yap'}
          </button>

          <div className="flex items-center gap-3">
            <span className="h-px flex-1 bg-slate-200" />
            <span className="text-xs text-slate-400">veya</span>
            <span className="h-px flex-1 bg-slate-200" />
          </div>

          <form onSubmit={gonder} className="space-y-4">
            <div>
              <label htmlFor="eposta" className="mb-1.5 block text-sm font-medium text-slate-700">
                E-posta
              </label>
              <input
                id="eposta"
                type="email"
                required
                autoComplete="username"
                className="girdi"
                value={eposta}
                onChange={(e) => setEposta(e.target.value)}
              />
            </div>

            <div>
              <label htmlFor="parola" className="mb-1.5 block text-sm font-medium text-slate-700">
                Parola
              </label>
              <input
                id="parola"
                type="password"
                required
                autoComplete="current-password"
                className="girdi"
                value={parola}
                onChange={(e) => setParola(e.target.value)}
              />
            </div>

            <button type="submit" disabled={mesgul} className="dugme-birincil w-full">
              {bekliyor === 'parola' ? 'Kontrol ediliyor…' : 'Giriş yap'}
            </button>
          </form>

          {hata && (
            <p className="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700" role="alert">
              {hata}
            </p>
          )}
        </div>

        <p className="mt-6 text-center text-xs text-marka-300">
          Bu panelin tüm işlemleri kaydedilir.
        </p>
      </div>
    </main>
  );
}
