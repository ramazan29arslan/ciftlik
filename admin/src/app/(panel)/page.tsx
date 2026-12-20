import Link from 'next/link';
import Egri from '@/components/Egri';
import { Baslik, Istatistik, sayi } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { panelOzeti } from '@/lib/data';

// Panel her zaman taze veri gostersin; onbellege alinmis sayilar
// yonetim kararlarini yanlis yonlendirir.
export const dynamic = 'force-dynamic';

export default async function Panel() {
  const oturum = await requireSession();
  const o = await panelOzeti();

  const adSoyad = oturum.name ?? oturum.email?.split('@')[0] ?? '';

  return (
    <>
      <Baslik baslik="Panel" alt={`Hoş geldiniz${adSoyad ? ', ' + adSoyad : ''}`} />

      <div className="space-y-8 p-8">
        <section>
          <h2 className="mb-3 text-sm font-semibold text-slate-700">Kullanıcılar</h2>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            <Istatistik etiket="Toplam kullanıcı" deger={sayi(o.kullanici)} />
            <Istatistik
              etiket="Son 7 gün"
              deger={`+${sayi(o.yeniKullanici7)}`}
              alt="yeni kayıt"
              renk="vurgu"
            />
            <Istatistik
              etiket="Engelli hesap"
              deger={sayi(o.engelli)}
              renk={o.engelli > 0 ? 'kirmizi' : 'notr'}
            />
          </div>
        </section>

        <Egri veri={o.kayitEgrisi} />

        <section>
          <h2 className="mb-3 text-sm font-semibold text-slate-700">Çiftlikler</h2>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            <Istatistik etiket="Toplam çiftlik" deger={sayi(o.ciftlik)} />
            <Istatistik
              etiket="Son 7 gün"
              deger={`+${sayi(o.yeniCiftlik7)}`}
              alt="yeni çiftlik"
              renk="vurgu"
            />
            <Istatistik etiket="Kayıtlı hayvan" deger={sayi(o.hayvan)} renk="notr" />
            <Istatistik etiket="Kayıtlı araç" deger={sayi(o.arac)} renk="notr" />
          </div>
        </section>

        <section>
          <h2 className="mb-3 text-sm font-semibold text-slate-700">Pazar</h2>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            <Istatistik etiket="Toplam ilan" deger={sayi(o.ilan)} />
            <Istatistik etiket="Yayındaki ilan" deger={sayi(o.aktifIlan)} renk="marka" />
            <Istatistik
              etiket="Yayından kalkmış"
              deger={sayi(o.ilan - o.aktifIlan)}
              renk="notr"
            />
          </div>
        </section>

        {(o.bekleyenSikayet > 0 || o.bekleyenDestek > 0 || o.cokCiftlikIstegi > 0) && (
          <section>
            <h2 className="mb-3 text-sm font-semibold text-slate-700">Bekleyen işler</h2>
            <div className="kart divide-y divide-slate-100">
              {o.bekleyenSikayet > 0 && (
                <BekleyenSatir
                  sayiDeger={o.bekleyenSikayet}
                  metin="inceleme bekleyen şikayet"
                  href="/sikayetler"
                />
              )}
              {o.bekleyenDestek > 0 && (
                <BekleyenSatir
                  sayiDeger={o.bekleyenDestek}
                  metin="cevaplanmamış destek mesajı"
                  href="/destek"
                />
              )}
              {o.cokCiftlikIstegi > 0 && (
                <BekleyenSatir
                  sayiDeger={o.cokCiftlikIstegi}
                  metin="bekleyen çok-çiftlik isteği"
                />
              )}
            </div>
          </section>
        )}
      </div>
    </>
  );
}

/** href verilmezse satir bilgi amacli, tiklanamaz. */
function BekleyenSatir({
  sayiDeger,
  metin,
  href,
}: {
  sayiDeger: number;
  metin: string;
  href?: string;
}) {
  const icerik = (
    <>
      <span className="flex h-8 min-w-8 items-center justify-center rounded-full bg-vurgu-500 px-2 text-sm font-semibold text-white tabular-nums">
        {sayiDeger}
      </span>
      <span className="flex-1 text-sm text-slate-700">{metin}</span>
      {href && <span className="text-slate-400">›</span>}
    </>
  );

  if (!href) {
    return <div className="flex items-center gap-3 px-5 py-4">{icerik}</div>;
  }

  return (
    <Link href={href} className="flex items-center gap-3 px-5 py-4 transition hover:bg-slate-50">
      {icerik}
    </Link>
  );
}
