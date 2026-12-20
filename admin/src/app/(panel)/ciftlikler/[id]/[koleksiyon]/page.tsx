import { notFound } from 'next/navigation';
import { Baslik, Bos, GeriLink, sayi, tarih } from '@/components/ui';
import { requireSession } from '@/lib/auth';
import { ciftlikGetir, ciftlikKayitlari } from '@/lib/data';
import {
  FARM_COLLECTION_LABEL,
  FARM_COLLECTIONS,
  type FarmCollection,
} from '@/lib/types';

export const dynamic = 'force-dynamic';

/**
 * Her koleksiyonun belge sekli farkli. Onemli alanlari elle sectim;
 * belgede baska ne varsa "ayrintilar" sutununda ozetleniyor, boylece
 * modeller degisirse sayfa bos kalmiyor.
 */
const SUTUNLAR: Record<FarmCollection, string[]> = {
  animals: ['tagNumber', 'name', 'type', 'breed', 'gender', 'birthDate', 'status'],
  vehicles: ['type', 'brand', 'model', 'year', 'plate', 'status'],
  buildings: ['name', 'type', 'area', 'capacity'],
  fields: ['name', 'location', 'area', 'currentCrop'],
  stockItems: ['name', 'category', 'quantity', 'unit', 'minQuantity'],
  documents: ['title', 'type', 'uploadedAt'],
  milkRecords: ['animalId', 'date', 'amount', 'session'],
  vaccinations: ['animalId', 'vaccineName', 'date', 'nextDate'],
  fuelRecords: ['vehicleId', 'date', 'liters', 'cost'],
  maintenanceRecords: ['vehicleId', 'date', 'type', 'cost'],
  stockMovements: ['stockItemId', 'date', 'type', 'quantity'],
};

const BASLIK: Record<string, string> = {
  tagNumber: 'Küpe no', name: 'Ad', type: 'Tür', breed: 'Cins', gender: 'Cinsiyet',
  birthDate: 'Doğum', status: 'Durum', brand: 'Marka', model: 'Model', year: 'Yıl',
  plate: 'Plaka', area: 'Alan', capacity: 'Kapasite', location: 'Konum',
  currentCrop: 'Ekili ürün', category: 'Kategori', quantity: 'Miktar', unit: 'Birim',
  minQuantity: 'Asgari', title: 'Başlık', uploadedAt: 'Yükleme', animalId: 'Hayvan',
  date: 'Tarih', amount: 'Miktar', session: 'Sağım', vaccineName: 'Aşı',
  nextDate: 'Sonraki', vehicleId: 'Araç', liters: 'Litre', cost: 'Tutar',
  stockItemId: 'Stok',
};

function goster(v: unknown): string {
  if (v === null || v === undefined || v === '') return '—';
  if (typeof v === 'boolean') return v ? 'Evet' : 'Hayır';
  if (typeof v === 'number') return sayi(v);
  if (typeof v === 'string') {
    // ISO tarih gibi duruyorsa tarih olarak bicimle
    if (/^\d{4}-\d{2}-\d{2}T/.test(v)) return tarih(v);
    return v;
  }
  return JSON.stringify(v);
}

export default async function KoleksiyonSayfasi({
  params,
}: {
  params: Promise<{ id: string; koleksiyon: string }>;
}) {
  await requireSession();
  const { id, koleksiyon } = await params;

  if (!(FARM_COLLECTIONS as readonly string[]).includes(koleksiyon)) notFound();
  const k = koleksiyon as FarmCollection;

  const [ciftlik, kayitlar] = await Promise.all([
    ciftlikGetir(id),
    ciftlikKayitlari(id, k),
  ]);
  if (!ciftlik) notFound();

  const sutunlar = SUTUNLAR[k];

  return (
    <>
      <Baslik
        baslik={FARM_COLLECTION_LABEL[k]}
        alt={`${ciftlik.name} — ${sayi(kayitlar.length)} kayıt`}
      />

      <div className="space-y-4 p-4 sm:p-6 lg:p-8">
        <GeriLink href={`/ciftlikler/${id}`}>{ciftlik.name}</GeriLink>

        {kayitlar.length === 0 ? (
          <Bos mesaj="Bu çiftlikte bu türde kayıt yok." />
        ) : (
          <>
            <div className="kart overflow-hidden">
              <div className="overflow-x-auto">
                <table className="tablo">
                  <thead>
                    <tr>
                      {sutunlar.map((s) => (
                        <th key={s} className="whitespace-nowrap">
                          {BASLIK[s] ?? s}
                        </th>
                      ))}
                    </tr>
                  </thead>
                  <tbody>
                    {kayitlar.map((kayit) => (
                      <tr key={kayit.id as string}>
                        {sutunlar.map((s) => (
                          <td key={s} className="whitespace-nowrap">
                            {goster(kayit[s])}
                          </td>
                        ))}
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
            {kayitlar.length >= 200 && (
              <p className="text-xs text-slate-400">
                İlk 200 kayıt gösteriliyor.
              </p>
            )}
          </>
        )}
      </div>
    </>
  );
}
