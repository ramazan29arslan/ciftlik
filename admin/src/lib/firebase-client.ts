'use client';

import { getApp, getApps, initializeApp } from 'firebase/app';
import { browserSessionPersistence, getAuth, setPersistence } from 'firebase/auth';

/**
 * Yalniz giris icin. Panel verisinin tamami sunucu tarafindan,
 * Admin SDK ile okunuyor — tarayici Firestore'a hic bagllanmiyor.
 *
 * Kalicilik session: sekme kapaninca Firebase oturumu duser. Panelin
 * kendi oturumu zaten httpOnly cerezde ve 8 saatte doluyor.
 */
const config = {
  apiKey: process.env.NEXT_PUBLIC_FIREBASE_API_KEY!,
  authDomain: process.env.NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN!,
  projectId: process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID!,
};

export function clientAuth() {
  const app = getApps().length ? getApp() : initializeApp(config);
  const auth = getAuth(app);
  void setPersistence(auth, browserSessionPersistence);
  return auth;
}
