import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { isActiveCard } from './card_activity';
export type Gender = 'male' | 'female' | 'unknown';

export interface Notice {
  kind: string;
  newsId?: string;
  title: string;
  body: string;
  route: string;
  ownerUid?: string;
  /** Lets the matchmaker's app find the friend in its own database. */
  ownerPhoneHash?: string;
}

/** `{male|female}` → the right form for [gender]; masculine when unknown. */
export function g(template: string, gender: Gender | undefined): string {
  return template.replace(/\{([^|{}]*)\|([^|{}]*)\}/g, (_m, male, female) =>
    gender === 'female' ? female : male,
  );
}

/**
 * The switch a notice kind sits under in the app's notification settings —
 * the same mapping as `NotificationPreferences.categoryOf` in the app. A kind
 * nobody mapped is a system notice, so it never escapes the switches.
 */
export function categoryOf(kind: string): string {
  switch (kind) {
    case 'reminder':
    case 'idea':
    case 'friend':
      return 'ideas';
    case 'cardCreated':
    case 'cardUpdated':
      return 'cardFriends';
    case 'matchmakerJoined':
    case 'friendJoined':
      return 'newMatchmakers';
    case 'accessRequest':
    case 'accessApproved':
    case 'accessDeclined':
    case 'shareRequest':
    case 'shareOpened':
    case 'shareStopped':
    case 'statusReport':
      return 'access';
    case 'birthday':
    case 'mazelTov':
      return 'celebrations';
    case 'shareOnwardRequest':
      return 'access';
    case 'ideaProposal':
    case 'ideaProposalApproved':
    case 'ideaProposalDeclined':
      return 'network';
    case 'chatMessage':
      return 'chats';
    case 'support':
      return 'support';
    default:
      return 'system';
  }
}

/** Whether the account behind [tokenDoc] switched [kind] off. */
export function mutes(
  tokenDoc: { get(field: string): unknown },
  kind: string,
): boolean {
  const muted = tokenDoc.get('muted');
  return Array.isArray(muted) && muted.includes(categoryOf(kind));
}

/**
 * Writes the inbox row — the activity event behind "מה חדש אצלי" and the
 * app's badges. **It pushes nothing** (2026-11-29): only a chat message
 * reaches a phone (`onChatMessageCreated`). [push] is kept so the callers'
 * signatures stay as they are, and is ignored.
 */
export async function notify(
  uid: string,
  notice: Notice,
  push = true,
  id?: string,
): Promise<void> {
  const db = getFirestore();
  const membership = [
    'cardUpdated',
    'accessApproved',
    'accessDeclined',
    'mazelTov',
    'birthday',
  ].includes(notice.kind)
    ? await db.doc(`memberships/${uid}`).get()
    : null;
  const paired = membership?.get('state') === 'active';
  const needsGrant =
    !!notice.ownerUid &&
    ['accessApproved', 'cardUpdated', 'birthday', 'mazelTov'].includes(
      notice.kind,
    );
  const inbox = paired
    ? db
        .collection('coupleData')
        .doc(membership!.get('operation'))
        .collection('inbox')
    : db.collection('users').doc(uid).collection('inbox');
  const row = id ? inbox.doc(id) : inbox.doc();
  const written = await db.runTransaction(async (tx) => {
    let message = notice;
    // A delayed fan-out must not resurrect a deleted/unpublished announcement.
    if (notice.kind === 'personalNews' && notice.newsId) {
      const [news, card] = await Promise.all([
        tx.get(db.doc(`personalNews/${notice.newsId}`)),
        tx.get(db.doc(`personalCards/${uid}`)),
      ]);
      if (
        !news.exists ||
        news.get('published') !== true ||
        news.get('notify') !== true ||
        !isActiveCard(card.data())
      )
        return false;
      message = { ...notice, title: news.get('title'), body: news.get('text') };
    }
    if (needsGrant) {
      const [grant, liveMembership] = await Promise.all([
        tx.get(db.doc(`cardAccess/${notice.ownerUid}_${uid}`)),
        tx.get(db.doc(`memberships/${uid}`)),
      ]);
      const livePaired = liveMembership.get('state') === 'active';
      if (
        livePaired !== paired ||
        (paired &&
          liveMembership.get('operation') !== membership!.get('operation'))
      )
        return false;
      if (grant.get('status') !== 'approved') return false;
      if (
        notice.kind === 'accessApproved'
          ? grant.get('cardGranted') === false &&
            grant.get('lookingGranted') !== true
          : grant.get('cardGranted') === false
      )
        return false;
      const recipients = grant.get('granteeUids') ?? [uid];
      if (
        paired
          ? JSON.stringify(recipients) !==
            JSON.stringify(liveMembership.get('members'))
          : JSON.stringify(recipients) !== JSON.stringify([uid])
      )
        return false;
    }
    if (id && (await tx.get(row)).exists) return false;
    tx.set(row, {
      ...message,
      read: false,
      createdAt: FieldValue.serverTimestamp(),
    });
    return message;
  });
  if (!written) return;

  // Nothing but a chat message reaches a phone (2026-11-29): a notice is an
  // activity event the app shows where it belongs and in "מה חדש אצלי".
  void push;

}
