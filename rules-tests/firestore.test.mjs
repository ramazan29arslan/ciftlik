import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import {
  addDoc,
  arrayUnion,
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  increment,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';
import {
  BASKA_CIFTLIK,
  CIFTLIK,
  GORUNTULEYICI,
  SAHIP,
  UYE,
  VERI_KOLEKSIYONLARI,
  YABANCI,
  YONETICI,
  davet,
  gunSonra,
  ornekCiftlik,
  ortamKur,
  tohumla,
} from './yardimci.mjs';

let ortam;
const db = (uid) => ortam.authenticatedContext(uid, { email: `${uid}@ornek.com` }).firestore();

before(async () => {
  ortam = await ortamKur('demo-ciftlik-firestore');
});
beforeEach(async () => {
  await ortam.clearFirestore();
  await ornekCiftlik(ortam);
});
after(() => ortam.cleanup());

const uyeYolu = (uid, ciftlik = CIFTLIK) => `farms/${ciftlik}/members/${uid}`;

const uyeBelgesi = (uid, role, addedBy = SAHIP) => ({
  role,
  displayName: uid,
  email: `${uid}@ornek.com`,
  joinedAt: serverTimestamp(),
  addedBy,
});

/**
 * Uygulamanin davetle katilirken gonderdigi toplu yazim
 * (FarmService._addUserToFarm). `atla`, tek bir parcayi eksik birakip
 * kuralin onu gercekten aradigini gostermek icin.
 */
function davetleKatil(d, uid, kod, { role = 'member', ciftlik = CIFTLIK, atla = [] } = {}) {
  const toplu = writeBatch(d);
  toplu.set(doc(d, uyeYolu(uid, ciftlik)), uyeBelgesi(uid, role));
  toplu.set(
    doc(d, `userProfiles/${uid}`),
    {
      farmIds: arrayUnion(ciftlik),
      displayName: uid,
      email: `${uid}@ornek.com`,
      activeFarmId: ciftlik,
      ...(atla.includes('kod') ? {} : { lastInviteCode: kod }),
    },
    { merge: true },
  );
  if (!atla.includes('sayac')) {
    toplu.update(doc(d, `farmInvites/${kod}`), { usedCount: increment(1) });
  }
  return toplu.commit();
}

describe('Yabanci', () => {
  test('giris yapmamis kullanici hicbir ciftlik verisini okuyamaz', async () => {
    const d = ortam.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(d, `farms/${CIFTLIK}`)));
    await assertFails(getDoc(doc(d, `farms/${CIFTLIK}/animals/kayit`)));
    await assertFails(getDoc(doc(d, 'farmInvites/UYEKDU22')));
  });

  test('ciftlik belgesini, uyelerini ve kayitlarini okuyamaz', async () => {
    const d = db(YABANCI);
    await assertFails(getDoc(doc(d, `farms/${CIFTLIK}`)));
    await assertFails(getDoc(doc(d, uyeYolu(SAHIP))));
    await assertFails(getDocs(collection(d, `farms/${CIFTLIK}/members`)));
    for (const k of VERI_KOLEKSIYONLARI) {
      await assertFails(getDocs(collection(d, `farms/${CIFTLIK}/${k}`)));
      await assertFails(getDoc(doc(d, `farms/${CIFTLIK}/${k}/kayit`)));
    }
  });

  test('ciftlige kayit yazamaz', async () => {
    const d = db(YABANCI);
    for (const k of VERI_KOLEKSIYONLARI) {
      await assertFails(setDoc(doc(d, `farms/${CIFTLIK}/${k}/yeni`), { name: 'x' }));
      await assertFails(deleteDoc(doc(d, `farms/${CIFTLIK}/${k}/kayit`)));
    }
    await assertFails(updateDoc(doc(d, `farms/${CIFTLIK}`), { name: 'x' }));
  });

  for (const role of ['owner', 'admin', 'member', 'viewer']) {
    test(`davetsiz kendini ${role} olarak ekleyemez`, async () => {
      await assertFails(setDoc(doc(db(YABANCI), uyeYolu(YABANCI)), uyeBelgesi(YABANCI, role)));
    });
  }

  test('davet kodlarini listeleyemez', async () => {
    const d = db(YABANCI);
    await assertFails(getDocs(collection(d, 'farmInvites')));
    await assertFails(getDocs(query(collection(d, 'farmInvites'), where('farmId', '==', CIFTLIK))));
    await assertFails(
      getDocs(query(collection(d, 'farmInvites'), where('status', '==', 'active'))),
    );
  });

  test('baskasinin ciftligi icin davet uretemez', async () => {
    const d = db(YABANCI);
    await assertFails(
      setDoc(doc(d, 'farmInvites/SAHTE222'), davet({ createdBy: YABANCI, role: 'admin' })),
    );
    await assertFails(setDoc(doc(d, 'farmInvites/SAHTE222'), davet()));
  });

  test('davet kodunu degistiremez ve silemez', async () => {
    const d = db(YABANCI);
    const ref = doc(d, 'farmInvites/UYEKDU22');
    await assertFails(updateDoc(ref, { role: 'admin' }));
    await assertFails(updateDoc(ref, { expiresAt: gunSonra(365) }));
    await assertFails(updateDoc(ref, { status: 'expired' }));
    await assertFails(updateDoc(ref, { usedCount: 0, maxUses: 1000 }));
    await assertFails(deleteDoc(ref));
  });

  test('katilmadan davetin kullanim hakkini tuketemez', async () => {
    await assertFails(
      updateDoc(doc(db(YABANCI), 'farmInvites/UYEKDU22'), { usedCount: increment(1) }),
    );
  });

  test('baskasinin kisisel alanina ciftlik belgesi acarak giremez', async () => {
    const d = db(YABANCI);
    const toplu = writeBatch(d);
    toplu.set(doc(d, `farms/${SAHIP}`), {
      name: 'Ele gecirme',
      ownerId: YABANCI,
      createdAt: serverTimestamp(),
    });
    toplu.set(doc(d, uyeYolu(YABANCI, SAHIP)), uyeBelgesi(YABANCI, 'owner', YABANCI));
    await assertFails(toplu.commit());
    await assertFails(setDoc(doc(d, `farms/${SAHIP}`), { name: 'x', ownerId: YABANCI }));
    await assertFails(getDoc(doc(d, `farms/${SAHIP}/animals/kisisel`)));
  });

  test('baskasinin adina ciftlik kuramaz', async () => {
    const d = db(YABANCI);
    await assertFails(
      setDoc(doc(d, 'farms/Qw1Er2Ty3Ui4Op5As6Df'), { name: 'x', ownerId: SAHIP }),
    );
  });

  test('ciftlikten cikarilan uye artik okuyamaz ve geri giremez', async () => {
    await ortam.withSecurityRulesDisabled((c) => deleteDoc(doc(c.firestore(), uyeYolu(UYE))));
    const d = db(UYE);
    await assertFails(getDoc(doc(d, `farms/${CIFTLIK}`)));
    await assertFails(getDocs(collection(d, `farms/${CIFTLIK}/animals`)));
    await assertFails(setDoc(doc(d, uyeYolu(UYE)), uyeBelgesi(UYE, 'member')));
  });
});

describe('Davetle katilma', () => {
  test('uygulamadaki akis bastan sona calisir', async () => {
    const d = db(YABANCI);
    await assertSucceeds(getDoc(doc(d, 'farmInvites/UYEKDU22')));
    await assertSucceeds(getDoc(doc(d, uyeYolu(YABANCI))));
    await assertSucceeds(getDoc(doc(d, `userProfiles/${YABANCI}`)));
    await assertSucceeds(davetleKatil(d, YABANCI, 'UYEKDU22'));
    await assertSucceeds(getDoc(doc(d, `farms/${CIFTLIK}`)));
    await assertSucceeds(getDocs(collection(d, `farms/${CIFTLIK}/animals`)));
    await assertSucceeds(setDoc(doc(d, `farms/${CIFTLIK}/animals/yeni`), { name: 'x' }));
  });

  test('suresiz ve sinirsiz davet de gecerli', async () => {
    await tohumla(ortam, {
      'farmInvites/SNRSZ222': davet({ maxUses: null, expiresAt: null, usedCount: 500 }),
    });
    await assertSucceeds(davetleKatil(db(YABANCI), YABANCI, 'SNRSZ222'));
  });

  test('son kullanim hakki calisir, sonrasi reddedilir', async () => {
    await tohumla(ortam, { 'farmInvites/SNHAK222': davet({ usedCount: 9, maxUses: 10 }) });
    await assertSucceeds(davetleKatil(db(YABANCI), YABANCI, 'SNHAK222'));
    await assertFails(davetleKatil(db('baskaYabanci'), 'baskaYabanci', 'SNHAK222'));
  });

  test('suresi dolmus, kapatilmis ya da olmayan kod reddedilir', async () => {
    await tohumla(ortam, {
      'farmInvites/ESKKD222': davet({ expiresAt: gunSonra(-1) }),
      'farmInvites/KPLKD222': davet({ status: 'expired' }),
    });
    const d = db(YABANCI);
    await assertFails(davetleKatil(d, YABANCI, 'ESKKD222'));
    await assertFails(davetleKatil(d, YABANCI, 'KPLKD222'));
    await assertFails(davetleKatil(d, YABANCI, 'YKKD2222', { atla: ['sayac'] }));
  });

  test('davetteki rolden baska rol alinamaz', async () => {
    const d = db(YABANCI);
    await assertFails(davetleKatil(d, YABANCI, 'UYEKDU22', { role: 'admin' }));
    await assertFails(davetleKatil(d, YABANCI, 'UYEKDU22', { role: 'owner' }));
    await assertSucceeds(davetleKatil(d, YABANCI, 'YNTKDU22', { role: 'admin' }));
  });

  test('sahip rolu veren bir davet ise yaramaz', async () => {
    await tohumla(ortam, { 'farmInvites/SHPKD222': davet({ role: 'owner' }) });
    await assertFails(davetleKatil(db(YABANCI), YABANCI, 'SHPKD222', { role: 'owner' }));
  });

  test('bir ciftligin koduyla baska ciftlige girilemez', async () => {
    await assertFails(
      davetleKatil(db(YABANCI), YABANCI, 'UYEKDU22', { ciftlik: BASKA_CIFTLIK }),
    );
  });

  test('kodu bildirmeden ya da sayaci artirmadan katilinamaz', async () => {
    const d = db(YABANCI);
    await assertFails(davetleKatil(d, YABANCI, 'UYEKDU22', { atla: ['kod'] }));
    await assertFails(davetleKatil(d, YABANCI, 'UYEKDU22', { atla: ['sayac'] }));
  });

  test('davetle baskasi adina uyelik acilamaz', async () => {
    const d = db(YABANCI);
    const toplu = writeBatch(d);
    toplu.set(doc(d, uyeYolu('kurban')), uyeBelgesi('kurban', 'member'));
    toplu.set(doc(d, `userProfiles/${YABANCI}`), { lastInviteCode: 'UYEKDU22' }, { merge: true });
    toplu.update(doc(d, 'farmInvites/UYEKDU22'), { usedCount: increment(1) });
    await assertFails(toplu.commit());
  });

  test('mevcut uye davetle rolunu yukseltemez', async () => {
    await assertFails(davetleKatil(db(GORUNTULEYICI), GORUNTULEYICI, 'YNTKDU22', { role: 'admin' }));
  });
});

describe('Goruntuleyici', () => {
  test('ciftligi, uyeleri ve tum kayitlari okur', async () => {
    const d = db(GORUNTULEYICI);
    await assertSucceeds(getDoc(doc(d, `farms/${CIFTLIK}`)));
    await assertSucceeds(getDocs(collection(d, `farms/${CIFTLIK}/members`)));
    for (const k of VERI_KOLEKSIYONLARI) {
      await assertSucceeds(getDocs(collection(d, `farms/${CIFTLIK}/${k}`)));
    }
  });

  for (const k of VERI_KOLEKSIYONLARI) {
    test(`${k} koleksiyonuna yazamaz`, async () => {
      const d = db(GORUNTULEYICI);
      await assertFails(setDoc(doc(d, `farms/${CIFTLIK}/${k}/yeni`), { name: 'x' }));
      await assertFails(updateDoc(doc(d, `farms/${CIFTLIK}/${k}/kayit`), { name: 'x' }));
      await assertFails(deleteDoc(doc(d, `farms/${CIFTLIK}/${k}/kayit`)));
    });
  }

  test('ciftlik belgesini degistiremez', async () => {
    const ref = doc(db(GORUNTULEYICI), `farms/${CIFTLIK}`);
    await assertFails(updateDoc(ref, { name: 'x' }));
    await assertFails(updateDoc(ref, { ownerId: GORUNTULEYICI }));
    await assertFails(updateDoc(ref, { deletedAt: serverTimestamp() }));
  });

  test('kendi rolunu yukseltemez, silip yeniden ekleyemez', async () => {
    const ref = doc(db(GORUNTULEYICI), uyeYolu(GORUNTULEYICI));
    await assertFails(updateDoc(ref, { role: 'member' }));
    await assertFails(setDoc(ref, uyeBelgesi(GORUNTULEYICI, 'owner')));
    await assertSucceeds(deleteDoc(ref));
    await assertFails(setDoc(ref, uyeBelgesi(GORUNTULEYICI, 'owner')));
  });

  test('davet uretemez, listeleyemez, kapatamaz', async () => {
    const d = db(GORUNTULEYICI);
    await assertFails(
      setDoc(doc(d, 'farmInvites/SAHTE222'), davet({ createdBy: GORUNTULEYICI, role: 'admin' })),
    );
    await assertFails(getDocs(query(collection(d, 'farmInvites'), where('farmId', '==', CIFTLIK))));
    await assertFails(updateDoc(doc(d, 'farmInvites/UYEKDU22'), { status: 'expired' }));
  });

  test('baska uyeleri cikaramaz', async () => {
    await assertFails(deleteDoc(doc(db(GORUNTULEYICI), uyeYolu(UYE))));
  });
});

describe('Yazma yetkisi olan uyeler', () => {
  for (const uid of [SAHIP, YONETICI, UYE]) {
    test(`${uid} tum koleksiyonlarda okur, ekler, degistirir, siler`, async () => {
      const d = db(uid);
      await assertSucceeds(getDoc(doc(d, `farms/${CIFTLIK}`)));
      for (const k of VERI_KOLEKSIYONLARI) {
        await assertSucceeds(getDocs(collection(d, `farms/${CIFTLIK}/${k}`)));
        await assertSucceeds(setDoc(doc(d, `farms/${CIFTLIK}/${k}/yeni`), { name: 'x' }));
        await assertSucceeds(updateDoc(doc(d, `farms/${CIFTLIK}/${k}/yeni`), { name: 'y' }));
        await assertSucceeds(deleteDoc(doc(d, `farms/${CIFTLIK}/${k}/yeni`)));
      }
    });
  }

  test('rol alani olmayan eski uyelik uygulamadaki gibi uye sayilir', async () => {
    await tohumla(ortam, { [uyeYolu('eskiUye')]: { displayName: 'Eski' } });
    const d = db('eskiUye');
    await assertSucceeds(setDoc(doc(d, `farms/${CIFTLIK}/animals/yeni`), { name: 'x' }));
    await assertFails(updateDoc(doc(d, uyeYolu(UYE)), { role: 'viewer' }));
  });
});

describe('Uye', () => {
  test('kendini ya da baskasini yukseltemez, uye cikaramaz', async () => {
    const d = db(UYE);
    await assertFails(updateDoc(doc(d, uyeYolu(UYE)), { role: 'owner' }));
    await assertFails(updateDoc(doc(d, uyeYolu(UYE)), { role: 'admin' }));
    await assertFails(updateDoc(doc(d, uyeYolu(GORUNTULEYICI)), { role: 'member' }));
    await assertFails(deleteDoc(doc(d, uyeYolu(GORUNTULEYICI))));
    await assertFails(setDoc(doc(d, uyeYolu('tanidik')), uyeBelgesi('tanidik', 'member', UYE)));
  });

  test('ciftlik belgesini degistiremez', async () => {
    const ref = doc(db(UYE), `farms/${CIFTLIK}`);
    await assertFails(updateDoc(ref, { name: 'x' }));
    await assertFails(updateDoc(ref, { ownerId: UYE }));
    await assertFails(updateDoc(ref, { deletedAt: serverTimestamp(), deletedBy: UYE }));
  });

  test('davet uretemez ve listeleyemez', async () => {
    const d = db(UYE);
    await assertFails(setDoc(doc(d, 'farmInvites/SAHTE222'), davet({ createdBy: UYE })));
    await assertFails(getDocs(query(collection(d, 'farmInvites'), where('farmId', '==', CIFTLIK))));
  });

  test('ciftlikten ayrilabilir', async () => {
    await assertSucceeds(deleteDoc(doc(db(UYE), uyeYolu(UYE))));
  });
});

describe('Yonetici', () => {
  test('davet uretir, listeler, kapatir', async () => {
    const d = db(YONETICI);
    await assertSucceeds(
      setDoc(doc(d, 'farmInvites/YENKD222'), davet({ createdBy: YONETICI, role: 'viewer' })),
    );
    await assertSucceeds(
      getDocs(
        query(
          collection(d, 'farmInvites'),
          where('farmId', '==', CIFTLIK),
          where('status', '==', 'active'),
        ),
      ),
    );
    await assertSucceeds(updateDoc(doc(d, 'farmInvites/YENKD222'), { status: 'expired' }));
  });

  test('kendi ciftligi disinda ya da gecersiz icerikle davet uretemez', async () => {
    const d = db(YONETICI);
    const dene = (degisen) =>
      setDoc(doc(d, 'farmInvites/YENKD222'), davet({ createdBy: YONETICI, ...degisen }));
    await assertFails(dene({ farmId: BASKA_CIFTLIK }));
    await assertFails(dene({ role: 'owner' }));
    await assertFails(dene({ createdBy: SAHIP }));
    await assertFails(getDocs(collection(d, 'farmInvites')));
  });

  test('daveti baska ciftlige tasiyamaz, rolunu degistiremez', async () => {
    const ref = doc(db(YONETICI), 'farmInvites/UYEKDU22');
    await assertFails(updateDoc(ref, { farmId: BASKA_CIFTLIK }));
    await assertFails(updateDoc(ref, { role: 'owner' }));
  });

  test('uyenin rolunu degistirir ve uyeyi cikarir', async () => {
    const d = db(YONETICI);
    await assertSucceeds(updateDoc(doc(d, uyeYolu(UYE)), { role: 'viewer' }));
    await assertSucceeds(deleteDoc(doc(d, uyeYolu(UYE))));
  });

  test('kimseyi sahip yapamaz, gecersiz rol veremez', async () => {
    const d = db(YONETICI);
    await assertFails(updateDoc(doc(d, uyeYolu(UYE)), { role: 'owner' }));
    await assertFails(updateDoc(doc(d, uyeYolu(YONETICI)), { role: 'owner' }));
    await assertFails(updateDoc(doc(d, uyeYolu(UYE)), { role: 'patron' }));
  });

  test('sahibin uyeligine dokunamaz', async () => {
    const d = db(YONETICI);
    await assertFails(updateDoc(doc(d, uyeYolu(SAHIP)), { role: 'viewer' }));
    await assertFails(deleteDoc(doc(d, uyeYolu(SAHIP))));
  });

  test('ciftligi silemez, adini ya da sahibini degistiremez', async () => {
    const ref = doc(db(YONETICI), `farms/${CIFTLIK}`);
    await assertFails(updateDoc(ref, { name: 'x' }));
    await assertFails(updateDoc(ref, { ownerId: YONETICI }));
    await assertFails(updateDoc(ref, { deletedAt: serverTimestamp(), deletedBy: YONETICI }));
  });
});

describe('Sahip', () => {
  test('ciftlik adini ve aktif davetlerdeki adi degistirir', async () => {
    const d = db(SAHIP);
    await assertSucceeds(updateDoc(doc(d, `farms/${CIFTLIK}`), { name: 'Yeni ad' }));
    const davetler = await assertSucceeds(
      getDocs(
        query(
          collection(d, 'farmInvites'),
          where('farmId', '==', CIFTLIK),
          where('status', '==', 'active'),
        ),
      ),
    );
    const toplu = writeBatch(d);
    davetler.forEach((x) => toplu.update(x.ref, { farmName: 'Yeni ad' }));
    await assertSucceeds(toplu.commit());
  });

  test('ciftligi silme kuyruguna koyar ve geri alir, kalici silemez', async () => {
    const ref = doc(db(SAHIP), `farms/${CIFTLIK}`);
    await assertSucceeds(
      setDoc(
        ref,
        { deletedAt: serverTimestamp(), deletedBy: SAHIP, deleteReason: 'owner' },
        { merge: true },
      ),
    );
    await assertSucceeds(
      setDoc(
        ref,
        { deletedAt: deleteField(), deletedBy: deleteField(), deleteReason: deleteField() },
        { merge: true },
      ),
    );
    await assertFails(deleteDoc(ref));
  });

  test('sahipligi istemciden devredemez', async () => {
    await assertFails(updateDoc(doc(db(SAHIP), `farms/${CIFTLIK}`), { ownerId: YABANCI }));
  });

  test('rol degistirir, uye cikarir, kendi uyeligini silemez', async () => {
    const d = db(SAHIP);
    await assertSucceeds(updateDoc(doc(d, uyeYolu(GORUNTULEYICI)), { role: 'member' }));
    await assertSucceeds(updateDoc(doc(d, uyeYolu(UYE)), { role: 'admin' }));
    await assertSucceeds(deleteDoc(doc(d, uyeYolu(YONETICI))));
    await assertFails(deleteDoc(doc(d, uyeYolu(SAHIP))));
  });
});

describe('Ciftlik kurma ve kisisel alan', () => {
  const YENI = 'Qw1Er2Ty3Ui4Op5As6Df';

  const kur = (d, uid, role = 'owner') => {
    const toplu = writeBatch(d);
    toplu.set(doc(d, `farms/${YENI}`), { name: 'Yeni', ownerId: uid, createdAt: serverTimestamp() });
    toplu.set(doc(d, uyeYolu(uid, YENI)), uyeBelgesi(uid, role, uid));
    toplu.set(
      doc(d, `userProfiles/${uid}`),
      { activeFarmId: YENI, farmIds: arrayUnion(YENI), displayName: uid },
      { merge: true },
    );
    return toplu.commit();
  };

  test('giris yapan herkes ciftlik kurar ve sahibi olur', async () => {
    const d = db(YABANCI);
    await assertSucceeds(kur(d, YABANCI));
    await assertSucceeds(getDoc(doc(d, `farms/${YENI}`)));
    await assertSucceeds(setDoc(doc(d, `farms/${YENI}/animals/a`), { name: 'x' }));
    await assertSucceeds(
      setDoc(doc(d, 'farmInvites/YENKD222'), davet({ farmId: YENI, createdBy: YABANCI })),
    );
  });

  test('kurarken kendine sahip disinda rol veremez, uyeliksiz ciftlik acamaz', async () => {
    const d = db(YABANCI);
    await assertFails(kur(d, YABANCI, 'admin'));
    await assertFails(setDoc(doc(d, `farms/${YENI}`), { name: 'Yeni', ownerId: YABANCI }));
  });

  // Eski surumler ciftlik belgesini silip alt koleksiyonlari birakiyordu.
  test('belgesi silinmis ciftligin eski uyesi ciftligi uzerine alamaz', async () => {
    await ortam.withSecurityRulesDisabled((c) =>
      deleteDoc(doc(c.firestore(), `farms/${CIFTLIK}`)),
    );
    const d = db(GORUNTULEYICI);
    const ciftlik = { name: 'x', ownerId: GORUNTULEYICI, createdAt: serverTimestamp() };
    await assertFails(setDoc(doc(d, `farms/${CIFTLIK}`), ciftlik));
    const toplu = writeBatch(d);
    toplu.set(doc(d, `farms/${CIFTLIK}`), ciftlik);
    toplu.set(doc(d, uyeYolu(GORUNTULEYICI)), uyeBelgesi(GORUNTULEYICI, 'owner'));
    await assertFails(toplu.commit());
  });

  test('ciftligi olmayan kullanici kisisel alanini kullanir', async () => {
    const d = db(YABANCI);
    for (const k of VERI_KOLEKSIYONLARI) {
      await assertSucceeds(setDoc(doc(d, `farms/${YABANCI}/${k}/a`), { name: 'x' }));
      await assertSucceeds(getDocs(collection(d, `farms/${YABANCI}/${k}`)));
      await assertSucceeds(deleteDoc(doc(d, `farms/${YABANCI}/${k}/a`)));
    }
    await assertSucceeds(getDocs(collection(d, `farms/${YABANCI}/members`)));
  });
});

// Magazadaki 1.0.0+13 ve oncesinin gonderdigi yazimlar. Kurallar canliya
// alininca eski uygulamada neyin calisip neyin durdugunu belgeler.
describe('Yayindaki surumle uyum (1.0.0+13)', () => {
  test('ikinci ciftlik istegi acilabilir', async () => {
    await assertSucceeds(
      addDoc(collection(db(YABANCI), 'multiFarmRequests'), {
        userId: YABANCI,
        userEmail: `${YABANCI}@ornek.com`,
        userName: YABANCI,
        farmId: CIFTLIK,
        farmName: 'Ornek',
        inviteCode: 'UYEKDU22',
        role: 'member',
        status: 'pending',
        requestedAt: serverTimestamp(),
      }),
    );
  });

  test('aktivite kayitlari siralanarak okunur', async () => {
    await assertSucceeds(
      getDocs(query(collection(db(UYE), `farms/${CIFTLIK}/activityLogs`), orderBy('timestamp', 'desc'))),
    );
  });

  test('eski surum davetle KATILAMAZ: hangi kodu kullandigini bildirmiyor', async () => {
    const d = db(YABANCI);
    const toplu = writeBatch(d);
    toplu.set(doc(d, uyeYolu(YABANCI)), uyeBelgesi(YABANCI, 'member'));
    toplu.set(
      doc(d, `userProfiles/${YABANCI}`),
      { farmIds: arrayUnion(CIFTLIK), activeFarmId: CIFTLIK },
      { merge: true },
    );
    await assertFails(toplu.commit());
  });
});
