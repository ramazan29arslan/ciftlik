// Ikinci ciftlige katilma istekleri (multiFarmRequests). Istegi kullanici
// acar, karari yalnizca yonetici verir.
import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import {
  addDoc,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  updateDoc,
  where,
} from 'firebase/firestore';
import {
  BASKA_CIFTLIK,
  CIFTLIK,
  GORUNTULEYICI,
  YABANCI,
  davet,
  gunSonra,
  ornekCiftlik,
  ortamKur,
  tohumla,
} from './yardimci.mjs';

let ortam;
const db = (uid, claim) => ortam.authenticatedContext(uid, claim).firestore();

const istek = (degisen = {}) => ({
  userId: YABANCI,
  userEmail: `${YABANCI}@ornek.com`,
  userName: YABANCI,
  farmId: CIFTLIK,
  farmName: 'Ornek',
  inviteCode: 'UYEKDU22',
  role: 'member',
  status: 'pending',
  requestedAt: serverTimestamp(),
  ...degisen,
});
const ac = (d, degisen) => addDoc(collection(d, 'multiFarmRequests'), istek(degisen));

before(async () => {
  ortam = await ortamKur('demo-ciftlik-katilma');
});
after(() => ortam.cleanup());
beforeEach(async () => {
  await ortam.clearFirestore();
  await ornekCiftlik(ortam);
  await tohumla(ortam, {
    'farmInvites/IPTALK22': davet({ status: 'expired' }),
    'multiFarmRequests/benim': istek(),
    'multiFarmRequests/ret': istek({ status: 'rejected', rejectReason: 'Taninmiyor.' }),
    'multiFarmRequests/baskasinin': istek({ userId: GORUNTULEYICI }),
  });
});

describe('Istek acma', () => {
  test('gecerli davet koduyla acilir', async () => {
    await assertSucceeds(ac(db(YABANCI)));
  });

  test('baskasi adina acilamaz', async () => {
    await assertFails(ac(db(GORUNTULEYICI)));
  });

  test('onaylanmis olarak acilamaz', async () => {
    await assertFails(ac(db(YABANCI), { status: 'approved' }));
  });

  test('davetteki rolden yuksegi istenemez', async () => {
    await assertFails(ac(db(YABANCI), { role: 'admin' }));
    await assertFails(ac(db(YABANCI), { role: 'owner' }));
  });

  test('kod baska ciftlik icin kullanilamaz', async () => {
    await assertFails(ac(db(YABANCI), { farmId: BASKA_CIFTLIK }));
  });

  test('olmayan ya da iptal edilmis kodla acilamaz', async () => {
    await assertFails(ac(db(YABANCI), { inviteCode: 'YOKBOYLE' }));
    await assertFails(ac(db(YABANCI), { inviteCode: 'IPTALK22' }));
  });

  test('istek tarihi uydurulamaz', async () => {
    // Panel "kod gecerliyken mi acildi" sorusunu bu tarihe bakarak cevapliyor.
    await assertFails(ac(db(YABANCI), { requestedAt: gunSonra(-5) }));
  });
});

describe('Istek okuma ve karar', () => {
  test('kullanici kendi isteklerini ve ret gerekcesini okur', async () => {
    const d = db(YABANCI);
    await assertSucceeds(
      getDocs(query(collection(d, 'multiFarmRequests'), where('userId', '==', YABANCI))),
    );
    await assertSucceeds(getDoc(doc(d, 'multiFarmRequests/ret')));
  });

  test('baskasinin istegi ve bekleyenler listesi okunamaz', async () => {
    const d = db(YABANCI);
    await assertFails(getDoc(doc(d, 'multiFarmRequests/baskasinin')));
    await assertFails(
      getDocs(query(collection(d, 'multiFarmRequests'), where('status', '==', 'pending'))),
    );
  });

  test('kullanici kendi istegini onaylayamaz, reddi geri ceviremez', async () => {
    const d = db(YABANCI);
    await assertFails(updateDoc(doc(d, 'multiFarmRequests/benim'), { status: 'approved' }));
    await assertFails(updateDoc(doc(d, 'multiFarmRequests/ret'), { status: 'pending' }));
  });

  test('ciftlik uyesi baskasinin istegine karar veremez', async () => {
    await assertFails(
      updateDoc(doc(db(GORUNTULEYICI), 'multiFarmRequests/benim'), { status: 'approved' }),
    );
  });

  test('kullanici kendi istegini silebilir, baskasininkini silemez', async () => {
    const d = db(YABANCI);
    await assertSucceeds(deleteDoc(doc(d, 'multiFarmRequests/benim')));
    await assertFails(deleteDoc(doc(d, 'multiFarmRequests/baskasinin')));
  });
});
