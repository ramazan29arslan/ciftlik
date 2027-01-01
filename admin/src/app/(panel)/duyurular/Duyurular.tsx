'use client';

import { useRouter } from 'next/navigation';
import { useState, useTransition } from 'react';
import IslemDugmesi from '@/components/Islem';
import { Bos, Rozet, tarih } from '@/components/ui';
import { duyuruSil, duyuruYayinla } from '@/lib/actions';
import type { DuyuruKaydi } from '@/lib/data';
import { DUYURU_TIPI_ADI, type DuyuruTipi } from '@/lib/types';

const TIPLER: DuyuruTipi[] = ['announcement', 'update', 'fix'];

const TIP_RENK: Record<string, 'mavi' | 'yesil' | 'sari' | 'gri'> = {
  announcement: 'mavi',
  update: 'yesil',
  fix: 'sari',
};

export function Yayinla() {
  const router = useRouter();
  const [baslik, setBaslik] = useState('');
  const [govde, setGovde] = useState('');
  const [tip, setTip] = useState<DuyuruTipi>('announcement');
  const [surum, setSurum] = useState('');
  const [mesaj, setMesaj] = useState<string | null>(null);
  const [bekliyor, basla] = useTransition();

  function gonder() {
    basla(async () => {
      const s = await duyuruYayinla(baslik, govde, tip, surum);
      setMesaj(s.mesaj);
      if (s.tamam) {
        setBaslik('');
        setGovde('');
        setSurum('');
        router.refresh();
      }
    });
  }

  return (
    <div className="kart space-y-4 p-6">
      <div>
        <label className="mb-1.5 block text-sm font-medium text-slate-200">Tür</label>
        <div className="flex gap-2">
          {TIPLER.map((t) => (
            <button
              key={t}
              onClick={() => setTip(t)}
              className={`rounded-lg border px-3 py-2 text-sm font-medium transition ${
                tip === t
                  ? 'border-marka-600 bg-marka-400/15 text-marka-300'
                  : 'border-white/15 bg-white/[0.06] text-slate-300 hover:bg-white/[0.04]'
              }`}
            >
              {DUYURU_TIPI_ADI[t]}
            </button>
          ))}
        </div>
      </div>

      <div className="grid gap-4 sm:grid-cols-3">
        <div className="sm:col-span-2">
          <label htmlFor="d-baslik" className="mb-1.5 block text-sm font-medium text-slate-200">
            Başlık
          </label>
          <input
            id="d-baslik"
            className="girdi"
            value={baslik}
            onChange={(e) => setBaslik(e.target.value)}
          />
        </div>
        <div>
          <label htmlFor="d-surum" className="mb-1.5 block text-sm font-medium text-slate-200">
            Sürüm <span className="font-normal text-slate-400">(isteğe bağlı)</span>
          </label>
          <input
            id="d-surum"
            className="girdi"
            placeholder="1.0.0"
            value={surum}
            onChange={(e) => setSurum(e.target.value)}
          />
        </div>
      </div>

      <div>
        <label htmlFor="d-govde" className="mb-1.5 block text-sm font-medium text-slate-200">
          İçerik
        </label>
        <textarea
          id="d-govde"
          rows={5}
          className="girdi resize-y"
          value={govde}
          onChange={(e) => setGovde(e.target.value)}
        />
      </div>

      {mesaj && <p className="rounded-lg bg-marka-400/15 px-3 py-2 text-sm text-marka-300">{mesaj}</p>}

      <div className="flex justify-end">
        <button
          className="dugme-birincil"
          disabled={baslik.trim().length < 3 || govde.trim().length < 10 || bekliyor}
          onClick={gonder}
        >
          {bekliyor ? 'Yayınlanıyor…' : 'Yayınla'}
        </button>
      </div>
    </div>
  );
}

export function Liste({ duyurular, silebilir }: { duyurular: DuyuruKaydi[]; silebilir: boolean }) {
  if (duyurular.length === 0) return <Bos mesaj="Henüz duyuru yayınlanmamış." />;

  return (
    <div className="space-y-3">
      {duyurular.map((d) => (
        <div key={d.id} className="kart p-5">
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div className="min-w-0">
              <div className="flex flex-wrap items-center gap-2">
                <Rozet renk={TIP_RENK[d.type] ?? 'gri'}>
                  {DUYURU_TIPI_ADI[d.type as DuyuruTipi] ?? d.type}
                </Rozet>
                {d.version && <Rozet renk="gri">{d.version}</Rozet>}
              </div>
              <h3 className="mt-2 font-medium text-slate-100">{d.title}</h3>
              <p className="mt-1.5 whitespace-pre-wrap text-sm leading-relaxed text-slate-200">
                {d.body}
              </p>
              <p className="mt-2 text-xs text-slate-400">
                {tarih(d.createdAt, true)}
                {d.createdBy && ` · ${d.createdBy}`}
              </p>
            </div>
            {silebilir && (
              <IslemDugmesi
                etiket="Kaldır"
                baslik="Duyuruyu kaldır"
                aciklama={`"${d.title}" duyurusu uygulamadan kalkacak.`}
                cesit="tehlike"
                eylem={(g) => duyuruSil(d.id, g)}
              />
            )}
          </div>
        </div>
      ))}
    </div>
  );
}
