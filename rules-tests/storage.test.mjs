import { after, before, beforeEach, describe, test } from 'node:test';
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { deleteObject, getBytes, getDownloadURL, listAll, ref, uploadBytes } from 'firebase/storage';
import { deleteDoc, doc } from 'firebase/firestore';
import {
  CIFTLIK,
  GORUNTULEYICI,
  SAHIP,
  UYE,
  YABANCI,
  YONETICI,
  ornekCiftlik,
  ortamKur,
} from './yardimci.mjs';

let ortam;
const depo = (uid) => ortam.authenticatedContext(uid).storage();
const FOTO = `farms/${CIFTLIK}/animals/inek.jpg`;
const EVRAK = `farms/${CIFTLIK}/documents/ruhsat.pdf`;
const dosya = new Uint8Array([1, 2, 3]);
const yukle = (d, yol, contentType = 'image/jpeg') => uploadBytes(ref(d, yol), dosya, { contentType });

before(async () => {
  // Depolama kurallari uyeligi ayni projenin Firestore'undan okudugu icin
  // proje kimligi emulatorunkiyle ayni olmali.
  ortam = await ortamKur('demo-ciftlik');
});
beforeEach(async () => {
  await ortam.clearFirestore();
  await ornekCiftlik(ortam);
  await ortam.withSecurityRulesDisabled(async (c) => {
    await yukle(c.storage(), FOTO);
    await yukle(c.storage(), EVRAK, 'application/pdf');
    await yukle(c.storage(), `farms/${SAHIP}/animals/kisisel.jpg`);
  });
});
after(() => ortam.cleanup());

describe('Ciftlik dosyalari', () => {
  test('giris yapmamis kullanici okuyamaz ve yazamaz', async () => {
    const d = ortam.unauthenticatedContext().storage();
    await assertFails(getBytes(ref(d, FOTO)));
    await assertFails(yukle(d, FOTO));
  });

  test('yabanci okuyamaz, listeleyemez, yazamaz, silemez', async () => {
    const d = depo(YABANCI);
    await assertFails(getBytes(ref(d, FOTO)));
    await assertFails(getDownloadURL(ref(d, EVRAK)));
    await assertFails(listAll(ref(d, `farms/${CIFTLIK}/documents`)));
    await assertFails(yukle(d, FOTO));
    await assertFails(yukle(d, `farms/${CIFTLIK}/documents/yeni.pdf`, 'application/pdf'));
    await assertFails(deleteObject(ref(d, FOTO)));
  });

  test('goruntuleyici okur ama yazamaz ve silemez', async () => {
    const d = depo(GORUNTULEYICI);
    await assertSucceeds(getBytes(ref(d, FOTO)));
    await assertSucceeds(getDownloadURL(ref(d, EVRAK)));
    await assertFails(yukle(d, FOTO));
    await assertFails(yukle(d, `farms/${CIFTLIK}/animals/yeni.jpg`));
    await assertFails(deleteObject(ref(d, FOTO)));
  });

  for (const uid of [SAHIP, YONETICI, UYE]) {
    test(`${uid} yukler, adresini alir, siler`, async () => {
      const d = depo(uid);
      await assertSucceeds(yukle(d, `farms/${CIFTLIK}/animals/yeni.jpg`));
      await assertSucceeds(getDownloadURL(ref(d, `farms/${CIFTLIK}/animals/yeni.jpg`)));
      await assertSucceeds(deleteObject(ref(d, `farms/${CIFTLIK}/animals/yeni.jpg`)));
    });
  }

  test('ciftlikten cikarilan uye erisimini kaybeder', async () => {
    await assertSucceeds(getBytes(ref(depo(UYE), FOTO)));
    await ortam.withSecurityRulesDisabled((c) =>
      deleteDoc(doc(c.firestore(), `farms/${CIFTLIK}/members/${UYE}`)),
    );
    await assertFails(getBytes(ref(depo(UYE), FOTO)));
    await assertFails(yukle(depo(UYE), FOTO));
  });

  test('kisisel alan yalniz kendisine acik', async () => {
    const yol = `farms/${SAHIP}/animals/kisisel.jpg`;
    await assertSucceeds(yukle(depo(SAHIP), yol));
    await assertSucceeds(getBytes(ref(depo(SAHIP), yol)));
    await assertFails(getBytes(ref(depo(YABANCI), yol)));
    await assertFails(yukle(depo(YABANCI), yol));
  });
});

describe('Pazar ilani fotograflari', () => {
  test('sahibi yazar, giris yapan herkes okur, baskasi yazamaz', async () => {
    const yol = `listings/${SAHIP}/ilan/1.jpg`;
    await assertSucceeds(yukle(depo(SAHIP), yol));
    await assertSucceeds(getBytes(ref(depo(YABANCI), yol)));
    await assertFails(yukle(depo(YABANCI), yol));
  });
});
