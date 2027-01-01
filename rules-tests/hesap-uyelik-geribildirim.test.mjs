// Hesap silme, uye cikarma ve geri bildirim: uygulamanin gonderdigi
// istekler geciyor, yetkisiz kisilerin ayni istekleri reddediliyor.
import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import {
  arrayRemove,
  arrayUnion,
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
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
  YABANCI,
  YONETICI,
  ornekCiftlik,
  ortamKur,
  tohumla,
} from './yardimci.mjs';

let ortam;
const eposta = (uid) => `${uid}@ornek.com`;
const db = (uid) => ortam.authenticatedContext(uid, { email: eposta(uid) }).firestore();

const profilYolu = (uid) => `userProfiles/${uid}`;
const uyeYolu = (uid) => `farms/${CIFTLIK}/members/${uid}`;

before(async () => {
  ortam = await ortamKur('demo-ciftlik-hesap');
});
beforeEach(async () => {
  await ortam.clearFirestore();
  await ornekCiftlik(ortam);
  const profiller = {};
  for (const uid of [SAHIP, YONETICI, UYE, GORUNTULEYICI]) {
    profiller[profilYolu(uid)] = {
      farmIds: [BASKA_CIFTLIK, CIFTLIK],
      activeFarmId: CIFTLIK,
      displayName: uid,
      email: eposta(uid),
    };
  }
  await tohumla(ortam, profiller);
});
after(() => ortam.cleanup());

/** Kurallari atlayarak okur. */
async function gercek(yol) {
  let veri;
  await ortam.withSecurityRulesDisabled(async (ctx) => {
    veri = (await getDoc(doc(ctx.firestore(), yol))).data();
  });
  return veri;
}

// ── Hesap silme ──────────────────────────────────────────────

const sahipOlduklari = (d, uid) => query(collection(d, 'farms'), where('ownerId', '==', uid));
const sildikleri = (d, uid) => query(collection(d, 'farms'), where('deletedBy', '==', uid));

/** HesapYasamDongusu.hesapSilmeyiBaslat */
async function hesapSil(d, uid) {
  const ciftlikler = await getDocs(sahipOlduklari(d, uid));
  const toplu = writeBatch(d);
  toplu.set(
    doc(d, profilYolu(uid)),
    { accountStatus: 'pendingDelete', deletedAt: serverTimestamp() },
    { merge: true },
  );
  for (const c of ciftlikler.docs) {
    toplu.set(
      c.ref,
      { deletedAt: serverTimestamp(), deletedBy: uid, deleteReason: 'ownerAccount' },
      { merge: true },
    );
  }
  await toplu.commit();
  return ciftlikler.size;
}

/** HesapYasamDongusu.giristeGeriAl */
async function geriAl(d, uid) {
  const ciftlikler = await getDocs(sildikleri(d, uid));
  const toplu = writeBatch(d);
  toplu.set(
    doc(d, profilYolu(uid)),
    { accountStatus: 'active', deletedAt: deleteField(), reactivatedAt: serverTimestamp() },
    { merge: true },
  );
  for (const c of ciftlikler.docs) {
    toplu.set(
      c.ref,
      { deletedAt: deleteField(), deletedBy: deleteField(), deleteReason: deleteField() },
      { merge: true },
    );
  }
  await toplu.commit();
  return ciftlikler.size;
}

describe('Hesap silme', () => {
  test('sahip hesabini silince ciftligi de kuyruga giriyor', async () => {
    const adet = await assertSucceeds(hesapSil(db(SAHIP), SAHIP));
    if (adet !== 1) throw new Error(`1 ciftlik bekleniyordu, ${adet} geldi`);
    const ciftlik = await gercek(`farms/${CIFTLIK}`);
    if (!ciftlik.deletedAt || ciftlik.deletedBy !== SAHIP) throw new Error('ciftlik isaretlenmedi');
    const profil = await gercek(profilYolu(SAHIP));
    if (profil.accountStatus !== 'pendingDelete') throw new Error('hesap isaretlenmedi');
  });

  // Geri alma sessizce basarisiz olursa 15 gun sonra temizlik gorevi,
  // yeniden giris yapmis kullanicinin verisini kalici olarak siliyor.
  test('tekrar giriste hesap ve ciftlik geri geliyor', async () => {
    const d = db(SAHIP);
    await hesapSil(d, SAHIP);
    const adet = await assertSucceeds(geriAl(d, SAHIP));
    if (adet !== 1) throw new Error(`1 ciftlik bekleniyordu, ${adet} geldi`);
    if ((await gercek(`farms/${CIFTLIK}`)).deletedAt) throw new Error('ciftlik geri gelmedi');
  });

  test('ciftligi olmayan kullanici da hesabini silebiliyor', async () => {
    await tohumla(ortam, { [profilYolu(YABANCI)]: { email: eposta(YABANCI) } });
    await assertSucceeds(hesapSil(db(YABANCI), YABANCI));
  });

  test('uye hesabini silince uyesi oldugu ciftlik acik kaliyor', async () => {
    await assertSucceeds(hesapSil(db(UYE), UYE));
    if ((await gercek(`farms/${CIFTLIK}`)).deletedAt) throw new Error('ciftlik kapandi');
  });

  test('baskasinin hesabi silinemez', async () => {
    for (const uid of [YABANCI, UYE, YONETICI]) {
      await assertFails(
        setDoc(
          doc(db(uid), profilYolu(SAHIP)),
          { accountStatus: 'pendingDelete', deletedAt: serverTimestamp() },
          { merge: true },
        ),
      );
    }
  });

  test('baskasinin ciftlikleri listelenemez', async () => {
    for (const uid of [YABANCI, UYE, YONETICI]) {
      const d = db(uid);
      await assertFails(getDocs(sahipOlduklari(d, SAHIP)));
      await assertFails(getDocs(sildikleri(d, SAHIP)));
      await assertFails(getDocs(collection(d, 'farms')));
    }
  });

  test('sahip olmayan ciftligi kuyruga koyamaz', async () => {
    for (const uid of [YABANCI, GORUNTULEYICI, UYE, YONETICI]) {
      await assertFails(
        setDoc(
          doc(db(uid), `farms/${CIFTLIK}`),
          { deletedAt: serverTimestamp(), deletedBy: uid, deleteReason: 'ownerAccount' },
          { merge: true },
        ),
      );
    }
  });
});

describe('Ciftligi silen kisi', () => {
  test('sahip, silen olarak baskasini yazamaz', async () => {
    await assertFails(
      setDoc(
        doc(db(SAHIP), `farms/${CIFTLIK}`),
        { deletedAt: serverTimestamp(), deletedBy: UYE, deleteReason: 'ownerAccount' },
        { merge: true },
      ),
    );
  });
});

// ── Uye cikarma ──────────────────────────────────────────────

/** FarmService.removeMember */
function uyeCikar(d, uid) {
  const toplu = writeBatch(d);
  toplu.delete(doc(d, uyeYolu(uid)));
  toplu.set(doc(d, profilYolu(uid)), { farmIds: arrayRemove(CIFTLIK) }, { merge: true });
  return toplu.commit();
}

/** Uyeligi silerken profile de [alanlar] yazmayi dener. */
function uyeCikarVeYaz(d, uid, alanlar) {
  const toplu = writeBatch(d);
  toplu.delete(doc(d, uyeYolu(uid)));
  toplu.set(doc(d, profilYolu(uid)), alanlar, { merge: true });
  return toplu.commit();
}

describe('Uye cikarma', () => {
  for (const [ad, cikaran] of [['sahip', SAHIP], ['yonetici', YONETICI]]) {
    test(`${ad} uyeyi cikarabiliyor, yalniz o ciftlik dusuyor`, async () => {
      await assertSucceeds(uyeCikar(db(cikaran), UYE));
      if (await gercek(uyeYolu(UYE))) throw new Error('uyelik duruyor');
      const { farmIds } = await gercek(profilYolu(UYE));
      if (farmIds.join() !== BASKA_CIFTLIK) throw new Error(`farmIds yanlis: ${farmIds}`);
      await assertFails(getDoc(doc(db(UYE), `farms/${CIFTLIK}`)));
    });
  }

  test('uye, goruntuleyici ve yabanci kimseyi cikaramaz', async () => {
    await assertFails(uyeCikar(db(UYE), GORUNTULEYICI));
    await assertFails(uyeCikar(db(GORUNTULEYICI), UYE));
    await assertFails(uyeCikar(db(YABANCI), UYE));
  });

  test('sahip cikarilamaz, listesinden de dusurulemez', async () => {
    const d = db(YONETICI);
    await assertFails(uyeCikar(d, SAHIP));
    await assertFails(updateDoc(doc(d, profilYolu(SAHIP)), { farmIds: arrayRemove(CIFTLIK) }));
  });

  test('sahibin uyelik belgesi eksikse de listesinden dusurulemez', async () => {
    await ortam.withSecurityRulesDisabled((ctx) => deleteDoc(doc(ctx.firestore(), uyeYolu(SAHIP))));
    await assertFails(
      updateDoc(doc(db(YONETICI), profilYolu(SAHIP)), { farmIds: arrayRemove(CIFTLIK) }),
    );
  });

  test('uyeligi silmeden yalniz listeden dusurulemez', async () => {
    await assertFails(
      updateDoc(doc(db(SAHIP), profilYolu(UYE)), { farmIds: arrayRemove(CIFTLIK) }),
    );
  });

  test('profilde baska hicbir sey degistirilemez', async () => {
    const d = db(SAHIP);
    const dusur = { farmIds: arrayRemove(CIFTLIK) };
    for (const fazlasi of [
      { displayName: 'x' },
      { email: 'x@ornek.com' },
      { accountStatus: 'pendingDelete', deletedAt: serverTimestamp() },
      { isSuperAdmin: true },
      { lastInviteCode: 'YNTKDU22' },
      { activeFarmId: BASKA_CIFTLIK },
    ]) {
      await assertFails(uyeCikarVeYaz(d, UYE, { ...dusur, ...fazlasi }));
    }
  });

  test('baska ciftligin kaydina dokunulamaz', async () => {
    const d = db(SAHIP);
    for (const farmIds of [
      [],
      [CIFTLIK],
      [BASKA_CIFTLIK, CIFTLIK, 'yeni'],
      [BASKA_CIFTLIK, 'yeni'],
      [BASKA_CIFTLIK, BASKA_CIFTLIK],
      'metin',
      deleteField(),
    ]) {
      await assertFails(uyeCikarVeYaz(d, UYE, { farmIds }));
    }
    await assertFails(uyeCikarVeYaz(d, UYE, { farmIds: arrayUnion('yeni') }));
  });

  test('profil okunamaz ve silinemez', async () => {
    await assertFails(getDoc(doc(db(SAHIP), profilYolu(UYE))));
    await assertFails(deleteDoc(doc(db(SAHIP), profilYolu(UYE))));
  });

  // Uygulama bu durumda uyelik belgesini tek basina siliyor.
  test('uye profilini kurcalasa da uyeligi silinebiliyor', async () => {
    await updateDoc(doc(db(UYE), profilYolu(UYE)), { farmIds: [] });
    await assertFails(uyeCikar(db(SAHIP), UYE));
    await assertSucceeds(deleteDoc(doc(db(SAHIP), uyeYolu(UYE))));
  });

  test('uye kendisi ayrilabiliyor', async () => {
    const d = db(UYE);
    await assertSucceeds(
      uyeCikarVeYaz(d, UYE, { farmIds: arrayRemove(CIFTLIK), activeFarmId: deleteField() }),
    );
  });
});

// ── Ciftlik silme ────────────────────────────────────────────

const kuyrugaKoy = (uid) => ({
  deletedAt: serverTimestamp(),
  deletedBy: uid,
  deleteReason: 'owner',
});

describe('Uyeli ciftligi silme', () => {
  test('sahip siliyor, sonra uyelerin listesinden dusuyor', async () => {
    const d = db(SAHIP);
    await assertSucceeds(setDoc(doc(d, `farms/${CIFTLIK}`), kuyrugaKoy(SAHIP), { merge: true }));
    for (const uid of [YONETICI, UYE, GORUNTULEYICI]) {
      await assertSucceeds(
        setDoc(doc(d, profilYolu(uid)), { farmIds: arrayRemove(CIFTLIK) }, { merge: true }),
      );
    }
  });

  // Yayindaki 1.0.0+13 surumu hepsini tek toplu yazimda gonderiyor ve
  // activeFarmId'yi de siliyor.
  test('yayindaki surumun toplu silmesi de geciyor', async () => {
    const d = db(SAHIP);
    const toplu = writeBatch(d);
    toplu.set(doc(d, `farms/${CIFTLIK}`), kuyrugaKoy(SAHIP), { merge: true });
    for (const uid of [SAHIP, YONETICI, UYE, GORUNTULEYICI]) {
      toplu.set(
        doc(d, profilYolu(uid)),
        { farmIds: arrayRemove(CIFTLIK), activeFarmId: deleteField() },
        { merge: true },
      );
    }
    await assertSucceeds(toplu.commit());
  });

  test('baska ciftlikte olan uyenin etkin ciftligi silinemez', async () => {
    await updateDoc(doc(db(UYE), profilYolu(UYE)), { activeFarmId: BASKA_CIFTLIK });
    const d = db(SAHIP);
    await setDoc(doc(d, `farms/${CIFTLIK}`), kuyrugaKoy(SAHIP), { merge: true });
    await assertFails(
      setDoc(
        doc(d, profilYolu(UYE)),
        { farmIds: arrayRemove(CIFTLIK), activeFarmId: deleteField() },
        { merge: true },
      ),
    );
  });

  test('silinmis ciftlikte de uye baskasini listeden dusuremez', async () => {
    await setDoc(doc(db(SAHIP), `farms/${CIFTLIK}`), kuyrugaKoy(SAHIP), { merge: true });
    await assertFails(
      updateDoc(doc(db(UYE), profilYolu(GORUNTULEYICI)), { farmIds: arrayRemove(CIFTLIK) }),
    );
  });
});

// ── Geri bildirim ────────────────────────────────────────────

/** FeedbackModel.toJson */
const mesaj = (uid, degisen = {}) => ({
  userId: uid,
  userEmail: eposta(uid),
  userName: uid,
  type: 'suggestion',
  message: 'Süt kaydına not eklenebilse iyi olur.',
  status: 'pending',
  adminReply: null,
  repliedAt: null,
  createdAt: '2027-01-01T14:05:00.000',
  ...degisen,
});

describe('Geri bildirim', () => {
  test('kullanici uc turde de mesaj gonderebiliyor', async () => {
    const d = db(YABANCI);
    for (const type of ['complaint', 'suggestion', 'question']) {
      await assertSucceeds(setDoc(doc(collection(d, 'feedback')), mesaj(YABANCI, { type })));
    }
  });

  test('e-postasi olmayan hesap da gonderebiliyor', async () => {
    const d = ortam.authenticatedContext(YABANCI).firestore();
    await assertSucceeds(
      setDoc(doc(collection(d, 'feedback')), mesaj(YABANCI, { userEmail: '' })),
    );
  });

  test('kullanici kendi gecmisini ve yaniti gorebiliyor', async () => {
    await tohumla(ortam, {
      'feedback/benim': mesaj(UYE, { status: 'replied', adminReply: 'Ekledik.' }),
      'feedback/baskasinin': mesaj(SAHIP),
    });
    const d = db(UYE);
    const s = await assertSucceeds(
      getDocs(
        query(collection(d, 'feedback'), where('userId', '==', UYE), orderBy('createdAt', 'desc')),
      ),
    );
    if (s.size !== 1) throw new Error(`1 kayit bekleniyordu, ${s.size} geldi`);
  });

  test('baskasinin mesaji okunamaz, tumu listelenemez', async () => {
    await tohumla(ortam, { 'feedback/baskasinin': mesaj(SAHIP) });
    const d = db(UYE);
    await assertFails(getDoc(doc(d, 'feedback/baskasinin')));
    await assertFails(getDocs(collection(d, 'feedback')));
    await assertFails(getDocs(query(collection(d, 'feedback'), where('userId', '==', SAHIP))));
  });

  test('giris yapmadan ya da baskasi adina gonderilemez', async () => {
    await assertFails(
      setDoc(doc(ortam.unauthenticatedContext().firestore(), 'feedback/x'), mesaj(UYE)),
    );
    await assertFails(setDoc(doc(db(YABANCI), 'feedback/x'), mesaj(UYE)));
    await assertFails(
      setDoc(doc(db(YABANCI), 'feedback/x'), mesaj(UYE, { userEmail: eposta(YABANCI) })),
    );
    // Panel yaniti bu adrese mail atiyor: baskasinin adresi yazilamamali.
    await assertFails(
      setDoc(doc(db(YABANCI), 'feedback/x'), mesaj(YABANCI, { userEmail: eposta(UYE) })),
    );
  });

  test('hazir yanitla, fazla alanla ya da bozuk veriyle gonderilemez', async () => {
    const d = db(UYE);
    for (const bozuk of [
      { status: 'replied' },
      { adminReply: 'sahte yanit' },
      { repliedAt: '2027-01-01' },
      { repliedByEmail: 'destek@ornek.com' },
      { type: 'baska' },
      { message: '' },
      { message: 'a'.repeat(5001) },
      { message: 5 },
      { userName: 'a'.repeat(301) },
      { createdAt: 5 },
    ]) {
      await assertFails(setDoc(doc(d, 'feedback/x'), mesaj(UYE, bozuk)));
    }
    await assertSucceeds(
      setDoc(doc(d, 'feedback/x'), mesaj(UYE, { message: 'a'.repeat(5000) })),
    );
  });

  test('gonderilen mesaj degistirilemez ve silinemez', async () => {
    await tohumla(ortam, { 'feedback/benim': mesaj(UYE) });
    const ref = doc(db(UYE), 'feedback/benim');
    await assertFails(updateDoc(ref, { message: 'baska' }));
    await assertFails(updateDoc(ref, { status: 'replied', adminReply: 'sahte' }));
    await assertFails(deleteDoc(ref));
  });
});
