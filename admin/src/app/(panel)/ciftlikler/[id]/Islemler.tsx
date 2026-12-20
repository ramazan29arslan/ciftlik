'use client';

import IslemDugmesi from '@/components/Islem';
import { ciftlikGeriAl, ciftlikKaliciSil, ciftlikSil } from '@/lib/actions';
import { SILME_BEKLEME_GUNU } from '@/lib/sanctions';

/**
 * Onay metni kaydin boyutunu soyluyor.
 *
 * "Bu çiftliği silmek istiyor musunuz?" diye sormak, yanlis satira basan
 * yoneticiye hicbir sey anlatmiyor. Kac uyenin erisimini kaybedecegi ve kac
 * kaydin gidecegi yazarsa, yanlis ciftlik secildigi o ekranda fark ediliyor.
 */
export default function Islemler({
  farmId,
  ad,
  uyeSayisi,
  kayitSayisi,
  silinmekUzere,
  geriAlinabilir,
}: {
  farmId: string;
  ad: string;
  uyeSayisi: number;
  kayitSayisi: number;
  silinmekUzere: boolean;
  geriAlinabilir: boolean;
}) {
  const kapsam = `${ad}: ${uyeSayisi} üye, ${kayitSayisi} kayıt`;

  if (silinmekUzere) {
    return (
      <div className="flex flex-wrap gap-2">
        {geriAlinabilir ? (
          <IslemDugmesi
            etiket="Çiftliği geri al"
            baslik="Çiftliği geri al"
            aciklama={`${kapsam}. Çiftlik silme kuyruğundan çıkacak ve üyeler yeniden erişebilecek. Kimin hangi çiftlikte çalıştığı duruyor, üyelikler kaybolmadı.`}
            cesit="birincil"
            eylem={(g) => ciftlikGeriAl(farmId, g)}
          />
        ) : (
          <p className="text-sm text-slate-400">
            Saklama süresi dolmuş; bu çiftlik artık geri alınamaz.
          </p>
        )}
        <IslemDugmesi
          etiket="Kalıcı olarak sil"
          baslik="Kalıcı silme — geri dönüşü yok"
          aciklama={`${kapsam}. Hayvanlar, tarlalar, stok ve bütün kayıt defterleri, çiftliğe ait fotoğraflarla birlikte kalıcı olarak silinecek. Bu işlem geri alınamaz.`}
          cesit="tehlike"
          onayKelimesi="KALICI SİL"
          eylem={(g) => ciftlikKaliciSil(farmId, g)}
        />
      </div>
    );
  }

  return (
    <div className="flex flex-wrap gap-2">
      <IslemDugmesi
        etiket="Çiftliği sil"
        baslik="Çiftliği sil"
        aciklama={`${kapsam}. Çiftlik üyelerin ekranından hemen kalkar ve açık davet kodları kapanır, ama verisi ${SILME_BEKLEME_GUNU} gün durur ve bu süre içinde geri alınabilir. Kalıcı silme ayrı bir adım.`}
        cesit="tehlike"
        onayKelimesi="SİL"
        eylem={(g) => ciftlikSil(farmId, g)}
      />
    </div>
  );
}
