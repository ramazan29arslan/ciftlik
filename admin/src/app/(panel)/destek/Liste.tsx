'use client';

import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useState, useTransition } from 'react';
import { Bos, Rozet, tarih } from '@/components/ui';
import { destekCevapla } from '@/lib/actions';
import type { DestekKaydi } from '@/lib/data';

const TIP_ADI: Record<string, string> = {
  complaint: 'Şikayet',
  suggestion: 'Öneri',
  question: 'Soru',
};

const TIP_RENK: Record<string, 'kirmizi' | 'mavi' | 'gri'> = {
  complaint: 'kirmizi',
  suggestion: 'mavi',
  question: 'gri',
};

export default function Liste({ kayitlar }: { kayitlar: DestekKaydi[] }) {
  if (kayitlar.length === 0) return <Bos mesaj="Destek mesajı yok." />;
  return (
    <div className="space-y-3">
      {kayitlar.map((k) => (
        <Kart key={k.id} kayit={k} />
      ))}
    </div>
  );
}

function Kart({ kayit }: { kayit: DestekKaydi }) {
  const router = useRouter();
  const [cevap, setCevap] = useState('');
  const [mailAt, setMailAt] = useState(true);
  const [acik, setAcik] = useState(false);
  const [mesaj, setMesaj] = useState<string | null>(null);
  const [bekliyor, basla] = useTransition();

  const bekleyen = kayit.status === 'pending';

  function gonder() {
    basla(async () => {
      const s = await destekCevapla(kayit.id, cevap, mailAt);
      setMesaj(s.mesaj);
      if (s.tamam) {
        setCevap('');
        setAcik(false);
        router.refresh();
      }
    });
  }

  return (
    <div className={`kart p-5 ${bekleyen ? 'border-l-4 border-l-vurgu-500' : ''}`}>
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div className="min-w-0">
          <div className="flex items-center gap-2">
            <Rozet renk={TIP_RENK[kayit.type] ?? 'gri'}>
              {TIP_ADI[kayit.type] ?? kayit.type}
            </Rozet>
            {bekleyen ? (
              <Rozet renk="sari">Bekliyor</Rozet>
            ) : (
              <Rozet renk="yesil">Cevaplandı</Rozet>
            )}
          </div>
          <p className="mt-2 text-sm text-slate-400">
            {kayit.userId ? (
              <Link href={`/kullanicilar/${kayit.userId}`} className="hover:text-marka-300">
                {kayit.userName || kayit.userEmail || '(isimsiz)'}
              </Link>
            ) : (
              kayit.userName || kayit.userEmail || '(isimsiz)'
            )}{' '}
            · {tarih(kayit.createdAt, true)}
          </p>
        </div>
      </div>

      <p className="mt-3 whitespace-pre-wrap text-sm leading-relaxed text-slate-100">
        {kayit.message}
      </p>

      {kayit.adminReply && (
        <div className="mt-4 rounded-lg bg-marka-400/15 p-4">
          <p className="text-xs font-medium text-marka-300">
            Cevap · {kayit.repliedByEmail ?? '—'} · {tarih(kayit.repliedAt, true)}
          </p>
          <p className="mt-1.5 whitespace-pre-wrap text-sm text-marka-900">
            {kayit.adminReply}
          </p>
        </div>
      )}

      {mesaj && <p className="mt-3 text-sm text-marka-300">{mesaj}</p>}

      {!acik ? (
        <button className="dugme-ikincil mt-4" onClick={() => setAcik(true)}>
          {kayit.adminReply ? 'Tekrar cevapla' : 'Cevapla'}
        </button>
      ) : (
        <div className="mt-4 space-y-3">
          <textarea
            rows={4}
            className="girdi resize-none"
            placeholder="Cevabınızı yazın…"
            value={cevap}
            onChange={(e) => setCevap(e.target.value)}
          />
          <label className="flex items-center gap-2 text-sm text-slate-300">
            <input
              type="checkbox"
              checked={mailAt}
              onChange={(e) => setMailAt(e.target.checked)}
              className="rounded border-white/15"
            />
            E-posta olarak da gönder
            {!kayit.userEmail && (
              <span className="text-slate-400">(adresi yok, gönderilemez)</span>
            )}
          </label>
          <div className="flex gap-2">
            <button
              className="dugme-birincil"
              disabled={cevap.trim().length < 10 || bekliyor}
              onClick={gonder}
            >
              {bekliyor ? 'Gönderiliyor…' : 'Gönder'}
            </button>
            <button className="dugme-ikincil" onClick={() => setAcik(false)}>
              Vazgeç
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
