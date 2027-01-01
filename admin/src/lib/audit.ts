import { FieldValue } from 'firebase-admin/firestore';
import { adminDb } from './firebase-admin';
import type { AdminSession } from './types';

/**
 * Panelden yapilan her degisiklik buraya yazilir.
 *
 * Bunu en basta kurmak onemli: sonradan eklenirse ilk haftalarin kaydi
 * hic olmaz. Bir sikayet geldiginde "kim, ne zaman, neden" sorusunun
 * tek cevabi bu koleksiyon.
 *
 * Kayitlar panelden silinemez; Firestore kurallari bu koleksiyona
 * istemci erisimini zaten kapatiyor (catch-all deny).
 */
export const AUDIT_COLLECTION = 'adminAuditLogs';

export type AuditAction =
  | 'user.disable'
  | 'user.enable'
  | 'user.delete'
  | 'user.restore'
  | 'user.warn'
  | 'user.restrict'
  | 'user.suspend'
  | 'user.role'
  | 'listing.hide'
  | 'listing.restore'
  | 'listing.delete'
  | 'farm.delete'
  | 'farm.restore'
  | 'farm.join.approve'
  | 'farm.join.reject'
  | 'mail.send'
  | 'announcement.publish'
  | 'feedback.reply'
  | 'report.resolve'
  | 'system.purge';

export interface AuditEntry {
  action: AuditAction;
  /** Islemin hedefi: kullanici uid'i, ilan id'si, ciftlik id'si... */
  targetType: 'user' | 'farm' | 'listing' | 'feedback' | 'report' | 'broadcast' | 'system';
  targetId: string;
  /** Yonetici bunu neden yapti — yaptirimlarda zorunlu tutuluyor. */
  reason?: string;
  /** Degisen alanlar, once/sonra. */
  details?: Record<string, unknown>;
}

export async function recordAudit(
  session: AdminSession,
  entry: AuditEntry,
): Promise<void> {
  await adminDb.collection(AUDIT_COLLECTION).add({
    ...entry,
    adminUid: session.uid,
    adminEmail: session.email,
    adminRole: session.role,
    at: FieldValue.serverTimestamp(),
  });
}
