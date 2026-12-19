'use client';

import { signInWithEmailAndPassword } from 'firebase/auth';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import { clientAuth } from '@/lib/firebase-client';

export default function GirisSayfasi() {
  const router = useRouter();
  const [eposta, setEposta] = useState('');
  const [parola, setParola] = useState('');
  const [hata, setHata] = useState<string | null>(null);
  const [bekliyor, setBekliyor] = useState(false);

  async function gonder(e: React.FormEvent) {
    e.preventDefault();
    setHata(null);
    setBekliyor(true);
    try {
      const cred = await signInWithEmailAndPassword(clientAuth(), eposta, parola);
      const idToken = await cred.user.getIdToken();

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
    } catch {
      setHata('E-posta veya parola hatalı.');
    } finally {
      setBekliyor(false);
    }
  }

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

        <form onSubmit={gonder} className="kart space-y-4 p-6">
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

          {hata && (
            <p className="rounded-lg bg-red-50 px-3 py-2 text-sm text-red-700" role="alert">
              {hata}
            </p>
          )}

          <button type="submit" disabled={bekliyor} className="dugme-birincil w-full">
            {bekliyor ? 'Kontrol ediliyor…' : 'Giriş yap'}
          </button>
        </form>

        <p className="mt-6 text-center text-xs text-marka-300">
          Bu panelin tüm işlemleri kaydedilir.
        </p>
      </div>
    </main>
  );
}
