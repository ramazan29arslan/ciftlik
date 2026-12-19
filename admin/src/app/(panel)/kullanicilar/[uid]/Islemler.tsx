'use client';

import IslemDugmesi from '@/components/Islem';
import {
  kullaniciAskiyaAl,
  kullaniciGeriAl,
  kullaniciKisitla,
  kullaniciSil,
  kullaniciUyar,
  kullaniciYasakla,
  kullaniciyiKaliciSil,
  yaptirimKaldir,
} from '@/lib/actions';
import { SILME_BEKLEME_GUNU, type SanctionStatus } from '@/lib/sanctions';

export default function Islemler({
  uid,
  ad,
  durum,
  silinmekUzere,
  geriAlinabilir,
}: {
  uid: string;
  ad: string;
  durum: SanctionStatus;
  silinmekUzere: boolean;
  geriAlinabilir: boolean;
}) {
  if (silinmekUzere) {
    return (
      <div className="flex flex-wrap gap-2">
        {geriAlinabilir && (
          <IslemDugmesi
            etiket="Hesabı geri al"
            baslik="Hesabı geri al"
            aciklama={`${ad} hesabı yeniden açılacak ve silme kuyruğundan çıkacak.`}
            cesit="birincil"
            eylem={(g) => kullaniciGeriAl(uid, g)}
          />
        )}
        <IslemDugmesi
          etiket="Kalıcı olarak sil"
          baslik="Kalıcı silme — geri dönüşü yok"
          aciklama={`${ad} hesabı, sahibi olduğu çiftlikler, ilanları ve depodaki fotoğrafları kalıcı olarak silinecek. Bu işlem geri alınamaz. Başkalarının da üye olduğu çiftlikler silinmez, sahipsiz kalır.`}
          cesit="tehlike"
          onayKelimesi="KALICI SİL"
          eylem={(g) => kullaniciyiKaliciSil(uid, g)}
        />
      </div>
    );
  }

  return (
    <div className="flex flex-wrap gap-2">
      {durum !== 'none' && (
        <IslemDugmesi
          etiket="Yaptırımı kaldır"
          baslik="Yaptırımı kaldır"
          aciklama={`${ad} üzerindeki yaptırım kalkacak, girişi varsa yeniden açılacak.`}
          cesit="birincil"
          eylem={(g) => yaptirimKaldir(uid, g)}
        />
      )}

      <IslemDugmesi
        etiket="Uyar"
        baslik="Uyarı gönder"
        aciklama="Kullanıcı uygulamayı kullanmaya devam eder, sadece kayda geçer."
        eylem={(g) => kullaniciUyar(uid, g)}
      />

      <IslemDugmesi
        etiket="Kısıtla"
        baslik="İlan vermeyi kısıtla"
        aciklama="Kullanıcı uygulamayı kullanmaya devam eder ama yeni ilan veremez."
        eylem={(g) => kullaniciKisitla(uid, g)}
      />

      <IslemDugmesi
        etiket="Askıya al"
        baslik="Hesabı süreli askıya al"
        aciklama="Girişi kapatılır ve açık oturumları düşer. Süre dolunca otomatik kalkmaz, buradan kaldırmanız gerekir."
        cesit="tehlike"
        gunSor
        eylem={(g, gun) => kullaniciAskiyaAl(uid, g, gun ?? 7)}
      />

      <IslemDugmesi
        etiket="Yasakla"
        baslik="Hesabı süresiz yasakla"
        aciklama="Girişi süresiz kapatılır. Verisi durur, istenirse geri açılabilir."
        cesit="tehlike"
        onayKelimesi="YASAKLA"
        eylem={(g) => kullaniciYasakla(uid, g)}
      />

      <IslemDugmesi
        etiket="Hesabı sil"
        baslik="Hesabı sil"
        aciklama={`Hesap hemen kapatılır ama verisi ${SILME_BEKLEME_GUNU} gün durur ve bu süre içinde geri alınabilir. Kalıcı silme ayrı bir adım.`}
        cesit="tehlike"
        onayKelimesi="SİL"
        eylem={(g) => kullaniciSil(uid, g)}
      />
    </div>
  );
}
