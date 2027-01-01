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
  const artikVeri = o.sahipsizCiftlik + o.oksuzProfil;

  return (
    <>
      <Baslik baslik="Panel" alt={`Hoş geldiniz${adSoyad ? ', ' + adSoyad : ''}`} />

      <div className="space-y-10 p-4 sm:p-6 lg:p-8">
        {artikVeri > 0 && (
          <div className="kart overflow-hidden border-amber-400/25 bg-amber-400/[0.07] p-5">
            <div className="flex flex-wrap items-start gap-4">
              <span className="text-2xl">⚠️</span>
              <div className="min-w-0 flex-1">
                <p className="font-medium text-amber-100">Veritabanında artık kayıt var</p>
                <p className="mt-1 text-sm text-amber-100/70">
                  {o.oksuzProfil > 0 && (
                    <>
                      <strong>{sayi(o.oksuzProfil)}</strong> kullanıcı profili, Firebase hesabı
                      silinmiş kişilere ait.{' '}
                    </>
                  )}
                  {o.sahipsizCiftlik > 0 && (
                    <>
                      <strong>{sayi(o.sahipsizCiftlik)}</strong> çiftliğin sahibi artık yok.{' '}
                    </>
                  )}
                  Bu yüzden çiftlik listesindeki bazı sahip e-postaları kullanıcı listesinde
                  görünmüyor — sayılar çelişkili değil, farklı şeyleri sayıyorlar.
                </p>
              </div>
              <Link href="/ciftlikler?suzgec=sahipsiz" className="dugme-ikincil shrink-0">
                İncele
              </Link>
            </div>
          </div>
        )}

        <Bolum baslik="Kullanıcılar">
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            <Istatistik
              etiket="Toplam kullanıcı"
              deger={sayi(o.kullanici)}
              href="/kullanicilar"
            />
            <Istatistik
              etiket="Son 7 gün"
              deger={`+${sayi(o.yeniKullanici7)}`}
              alt="yeni kayıt"
              renk="vurgu"
              href="/kullanicilar?suzgec=yeni"
            />
            <Istatistik
              etiket="Engelli hesap"
              deger={sayi(o.engelli)}
              renk={o.engelli > 0 ? 'kirmizi' : 'notr'}
              href="/kullanicilar?suzgec=engelli"
            />
          </div>
        </Bolum>

        <Egri veri={o.kayitEgrisi} />

        <Bolum baslik="Çiftlikler">
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            <Istatistik etiket="Toplam çiftlik" deger={sayi(o.ciftlik)} href="/ciftlikler" />
            <Istatistik
              etiket="Son 7 gün"
              deger={`+${sayi(o.yeniCiftlik7)}`}
              alt="yeni çiftlik"
              renk="vurgu"
              href="/ciftlikler?suzgec=yeni"
            />
            <Istatistik
              etiket="Kayıtlı hayvan"
              deger={sayi(o.hayvan)}
              renk="notr"
              alt="tüm çiftlikler"
              href="/ciftlikler"
            />
            <Istatistik
              etiket="Kayıtlı araç"
              deger={sayi(o.arac)}
              renk="notr"
              alt="tüm çiftlikler"
              href="/ciftlikler"
            />
          </div>
        </Bolum>

        <Bolum baslik="Pazar">
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
            <Istatistik etiket="Toplam ilan" deger={sayi(o.ilan)} href="/ilanlar" />
            <Istatistik
              etiket="Yayındaki ilan"
              deger={sayi(o.aktifIlan)}
              renk="marka"
              href="/ilanlar?suzgec=aktif"
            />
            <Istatistik
              etiket="Yayından kalkmış"
              deger={sayi(o.ilan - o.aktifIlan)}
              renk="notr"
              href="/ilanlar?suzgec=pasif"
            />
          </div>
        </Bolum>

        {(o.bekleyenSikayet > 0 || o.bekleyenDestek > 0 || o.cokCiftlikIstegi > 0) && (
          <Bolum baslik="Bekleyen işler">
            <div className="kart divide-y divide-white/[0.07] overflow-hidden">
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
                  metin="onay bekleyen çiftliğe katılma isteği"
                  href="/istekler"
                />
              )}
            </div>
          </Bolum>
        )}
      </div>
    </>
  );
}

function Bolum({ baslik, children }: { baslik: string; children: React.ReactNode }) {
  return (
    <section>
      <h2 className="mb-3 text-xs font-semibold uppercase tracking-[0.12em] text-slate-400">
        {baslik}
      </h2>
      {children}
    </section>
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
      <span className="flex h-8 min-w-8 items-center justify-center rounded-full bg-vurgu-500/90 px-2 text-sm font-semibold tabular-nums text-white shadow-[0_0_16px_-2px_rgba(245,127,23,.8)]">
        {sayiDeger}
      </span>
      <span className="flex-1 text-sm text-slate-200">{metin}</span>
      {href && <span className="text-slate-500 transition group-hover:translate-x-0.5">›</span>}
    </>
  );

  if (!href) {
    return <div className="flex items-center gap-3 px-5 py-4">{icerik}</div>;
  }

  return (
    <Link
      href={href}
      className="group flex items-center gap-3 px-5 py-4 transition hover:bg-white/[0.06]"
    >
      {icerik}
    </Link>
  );
}
