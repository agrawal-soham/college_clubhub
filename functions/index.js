const { onDocumentCreated, onDocumentWritten } = require('firebase-functions/v2/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { setGlobalOptions } = require('firebase-functions/v2');
const functionsV1 = require('firebase-functions/v1');
const admin = require('firebase-admin');

setGlobalOptions({ region: 'asia-south1' });
admin.initializeApp();

const notificationsCollection = () => admin.firestore().collection('notifications');

const createNotificationPayload = ({ topic, title, body, data }) => ({
  topic,
  notification: { title, body },
  data,
  android: { priority: 'high' },
  apns: { payload: { aps: { sound: 'default' } } },
});

const chunkArray = (items, size) => {
  const chunks = [];
  for (let index = 0; index < items.length; index += size) {
    chunks.push(items.slice(index, index + size));
  }
  return chunks;
};

const recordNotification = async ({
  audience,
  title,
  body,
  screen,
  clubId = '',
  clubName = '',
  recipientUid = '',
  sourceType = '',
  sourceId = '',
}) => {
  await notificationsCollection().add({
    audience,
    title,
    body,
    screen,
    clubId: clubId || '',
    clubName: clubName || '',
    recipientUid: recipientUid || '',
    sourceType: sourceType || '',
    sourceId: sourceId || '',
    createdAt: admin.firestore.Timestamp.now(),
  });
};

const getSnippet = (message) => {
  if (typeof message !== 'string') {
    return '';
  }
  const snippet = message.trim().slice(0, 100);
  return snippet.length < message.length ? `${snippet}...` : snippet;
};

const resolveUserIdByEmail = async (email) => {
  if (!email) {
    return '';
  }

  const trimmed = email.trim();
  for (const candidateEmail of [trimmed.toLowerCase(), trimmed]) {
    const querySnap = await admin
      .firestore()
      .collection('users')
      .where('email', '==', candidateEmail)
      .limit(1)
      .get();

    if (!querySnap.empty) {
      return querySnap.docs[0].id;
    }
  }

  return '';
};

const collectRegisteredRecipientIds = async (interviewId) => {
  const recipientIds = new Set();

  if (!interviewId) {
    return recipientIds;
  }

  const registrationsSnap = await admin
    .firestore()
    .collection('registrations')
    .where('interviewId', '==', interviewId)
    .get();

  for (const doc of registrationsSnap.docs) {
    const data = doc.data() || {};
    const candidateId = data.candidateId?.toString().trim() || '';

    if (candidateId && !candidateId.startsWith('temp_')) {
      recipientIds.add(candidateId);
      continue;
    }

    const resolvedId = await resolveUserIdByEmail(
      data.candidateEmail?.toString() || '',
    );
    if (resolvedId) {
      recipientIds.add(resolvedId);
    }
  }

  return recipientIds;
};

const collectClubMemberIds = async (clubId) => {
  const memberIds = new Set();

  if (!clubId) {
    return memberIds;
  }

  const membershipsSnap = await admin
    .firestore()
    .collection('memberships')
    .where('clubId', '==', clubId)
    .get();

  membershipsSnap.docs.forEach((doc) => {
    const userId = doc.data()?.userId?.toString().trim() || '';
    if (userId) {
      memberIds.add(userId);
    }
  });

  const membersSnap = await admin
    .firestore()
    .collection('clubs')
    .doc(clubId)
    .collection('members')
    .get();

  membersSnap.docs.forEach((doc) => {
    if (doc.id) {
      memberIds.add(doc.id);
    }
  });

  return memberIds;
};

const activeCandidatesSignature = (data) =>
  JSON.stringify(data?.activeCandidates || {});

const pickActiveCandidateUpdate = (beforeData, afterData) => {
  const beforeActive = beforeData?.activeCandidates || {};
  const afterActive = afterData?.activeCandidates || {};
  const changedPanelId = Object.keys(afterActive).find(
    (panelId) => beforeActive[panelId] !== afterActive[panelId],
  );

  if (!changedPanelId || !afterActive[changedPanelId]) {
    return null;
  }

  const activeCandidateNames = afterData?.activeCandidateNames || {};
  return {
    panelId: changedPanelId,
    candidateName: activeCandidateNames[changedPanelId] || 'A candidate',
  };
};

const fetchUsersWithTokens = async (userIds) => {
  const userDocs = await Promise.all(
    userIds.map(async (userId) => {
      const docSnap = await admin.firestore().doc(`users/${userId}`).get();
      return {
        uid: userId,
        token: docSnap.exists && docSnap.data()?.fcmToken
          ? docSnap.data().fcmToken.toString().trim()
          : '',
      };
    }),
  );

  return userDocs;
};

exports.onAnnouncementCreated = onDocumentCreated(
  'announcements/{announcementId}',
  async (event) => {
    try {
      const snap = event.data;
      if (!snap.exists) {
        return;
      }

      const data = snap.data();
      const visibility = data.visibility;
      const clubId = data.clubId;
      const clubName = data.clubName;
      const message = data.message;
      const topic = visibility === 'all'
        ? 'app_all_users'
        : `club_${clubId}_members`;
      const audience = visibility === 'all' ? 'all' : 'club_members';
      const body = getSnippet(message);

      await recordNotification({
        audience,
        title: `${clubName}: New Notice`,
        body,
        screen: 'notices',
        clubId,
        clubName,
        sourceType: 'announcement',
        sourceId: snap.id,
      });
      await admin.messaging().send(createNotificationPayload({
        topic,
        title: `${clubName}: New Notice`,
        body,
        data: {
          screen: 'notices',
          announcementId: snap.id,
        },
      }));
    } catch (error) {
      console.error('onAnnouncementCreated error:', error);
    }
  },
);

exports.onEventCreated = onDocumentCreated(
  'events/{eventId}',
  async (event) => {
    try {
      const snap = event.data;
      if (!snap.exists) {
        return;
      }

      const data = snap.data();
      const clubId = data.clubId;
      const clubName = data.clubName;
      const title = data.title;
      const venue = data.venue;
      const topic = `club_${clubId}_members`;
      const body = `${title} at ${venue}`;

      await recordNotification({
        audience: 'club_members',
        title: `${clubName}: New Event`,
        body,
        screen: 'events',
        clubId,
        clubName,
        sourceType: 'event',
        sourceId: snap.id,
      });

      await admin.messaging().send(createNotificationPayload({
        topic,
        title: `${clubName}: New Event`,
        body,
        data: {
          screen: 'events',
          eventId: snap.id,
        },
      }));
    } catch (error) {
      console.error('onEventCreated error:', error);
    }
  },
);

exports.onInterviewCreated = onDocumentCreated(
  'interviews/{interviewId}',
  async (event) => {
    try {
      const snap = event.data;
      if (!snap.exists) {
        return;
      }

      const data = snap.data();
      const clubId = data.clubId || '';
      const eventId = data.eventId || snap.id;
      if (!clubId) {
        return;
      }

      const [clubDoc, eventDoc] = await Promise.all([
        admin.firestore().doc(`clubs/${clubId}`).get(),
        admin.firestore().doc(`events/${eventId}`).get(),
      ]);

      const clubName = clubDoc.exists ? clubDoc.data()?.name || 'Club' : 'Club';
      const eventTitle = eventDoc.exists
        ? eventDoc.data()?.title || 'Interview'
        : 'Interview';
      const topic = `club_${clubId}_members`;
      const body = `Registration is open for ${eventTitle}`;

      await recordNotification({
        audience: 'club_members',
        title: `${clubName}: Interview Open`,
        body,
        screen: 'interview',
        clubId,
        clubName,
        sourceType: 'interview',
        sourceId: snap.id,
      });

      await admin.messaging().send(createNotificationPayload({
        topic,
        title: `${clubName}: Interview Open`,
        body,
        data: {
          screen: 'interview',
          interviewId: snap.id,
          clubId,
        },
      }));
    } catch (error) {
      console.error('onInterviewCreated error:', error);
    }
  },
);

exports.onJoinRequestCreated = onDocumentCreated(
  'join_requests/{requestId}',
  async (event) => {
    try {
      const snap = event.data;
      if (!snap.exists) {
        return;
      }

      const data = snap.data();
      const clubId = data.clubId;
      const userName = data.userName;
      const clubDoc = await admin.firestore().doc(`clubs/${clubId}`).get();
      const clubName = clubDoc.exists ? clubDoc.data()?.name || 'Club' : 'Club';
      const topic = `club_${clubId}_executives`;
      const body = `${userName} has requested to join`;

      await recordNotification({
        audience: 'club_executives',
        title: `${clubName}: Join Request`,
        body,
        screen: 'club_settings',
        clubId,
        clubName,
        sourceType: 'join_request',
        sourceId: snap.id,
      });

      await admin.messaging().send(createNotificationPayload({
        topic,
        title: `${clubName}: Join Request`,
        body,
        data: {
          screen: 'club_settings',
          clubId,
        },
      }));
    } catch (error) {
      console.error('onJoinRequestCreated error:', error);
    }
  },
);

// --- Interview Functions ---

/**
 * Callable function: sends a targeted push notification to a specific candidate
 * when it's their turn for the interview.
 * Supports candidate lookup by both UID and email.
 */
exports.callInterviewCandidate = onCall(async (request) => {
  try {
    const { candidateUid, candidateEmail, interviewTitle, clubName, interviewId } = request.data;

    if ((!candidateUid && !candidateEmail) || !interviewId) {
      throw new HttpsError('invalid-argument', 'candidateUid or candidateEmail, and interviewId are required.');
    }

    let targetUid = candidateUid || '';
    let userDoc = null;

    if (targetUid && !targetUid.startsWith('temp_')) {
      const docSnap = await admin.firestore().doc(`users/${targetUid}`).get();
      if (docSnap.exists) {
        userDoc = docSnap;
      }
    }

    if (!userDoc && candidateEmail) {
      const querySnap = await admin
        .firestore()
        .collection('users')
        .where('email', '==', candidateEmail.trim().toLowerCase())
        .limit(1)
        .get();

      if (!querySnap.empty) {
        userDoc = querySnap.docs[0];
        targetUid = userDoc.id;
      }
    }

    if (!userDoc && candidateEmail) {
      // Also try raw email case match
      const querySnap = await admin
        .firestore()
        .collection('users')
        .where('email', '==', candidateEmail.trim())
        .limit(1)
        .get();

      if (!querySnap.empty) {
        userDoc = querySnap.docs[0];
        targetUid = userDoc.id;
      }
    }

    const title = `${clubName || 'Club'}: You're being called!`;
    const body = `It's your turn for the ${interviewTitle || 'interview'}. Please be ready.`;

    if (targetUid && !targetUid.startsWith('temp_')) {
      await recordNotification({
        audience: 'direct',
        title,
        body,
        screen: 'interview_call',
        recipientUid: targetUid,
        clubName: clubName || '',
        sourceType: 'interview_call',
        sourceId: interviewId || '',
      });
    }

    if (!userDoc) {
      console.warn(`No user profile found for UID ${candidateUid} / email ${candidateEmail}, notification recorded if UID available.`);
      return { success: false, reason: 'user_not_found' };
    }

    const token = userDoc.data()?.fcmToken;
    if (!token) {
      console.warn(`No FCM token for user ${targetUid}, skipping push notification.`);
      return { success: true, reason: 'no_token' };
    }

    await admin.messaging().send({
      token,
      notification: {
        title,
        body,
      },
      data: {
        screen: 'interview_call',
        interviewId: interviewId || '',
      },
      android: { priority: 'high' },
      apns: { payload: { aps: { sound: 'default', badge: 1 } } },
    });

    return { success: true };
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    console.error('callInterviewCandidate error:', error);
    throw new HttpsError('internal', 'Failed to send notification.');
  }
});

/**
 * Firestore trigger: when an interview document is written,
 * 1. Broadcast to all users if interview status changed to 'live'.
 * 2. Broadcast active candidate changes for in-app banner.
 */
exports.onInterviewCandidateChange = onDocumentWritten(
  'interviews/{interviewId}',
  async (event) => {
    try {
      const beforeData = event.data.before?.data();
      const afterData = event.data.after?.data();

      if (!afterData) {
        return;
      }

      const clubId = afterData.clubId || '';
      let clubName = 'Club';
      let eventTitle = 'Interview';

      if (clubId) {
        const clubDoc = await admin.firestore().doc(`clubs/${clubId}`).get();
        if (clubDoc.exists) {
          clubName = clubDoc.data()?.name || 'Club';
        }
      }

      const eventId = afterData.eventId || event.params.interviewId;
      if (eventId) {
        const eventDoc = await admin.firestore().doc(`events/${eventId}`).get();
        if (eventDoc.exists) {
          eventTitle = eventDoc.data()?.title || 'Interview';
        }
      }

      // Notify registered users, club members, and executives when interview goes live.
      if (beforeData?.status !== 'live' && afterData?.status === 'live' && clubId) {
        const liveTitle = `${clubName}: Interview is LIVE!`;
        const liveBody = `${eventTitle} interviews are now live!`;
        const [registeredIds, memberIds] = await Promise.all([
          collectRegisteredRecipientIds(event.params.interviewId),
          collectClubMemberIds(clubId),
        ]);

        await recordNotification({
          audience: 'club_members',
          title: liveTitle,
          body: liveBody,
          screen: 'events',
          clubId,
          clubName,
          sourceType: 'interview_live',
          sourceId: event.params.interviewId,
        });

        await admin.messaging().send(createNotificationPayload({
          topic: `club_${clubId}_members`,
          title: liveTitle,
          body: liveBody,
          data: {
            screen: 'events',
            interviewId: event.params.interviewId,
            clubId,
          },
        }));

        const registeredNonMembers = Array.from(registeredIds).filter(
          (userId) => !memberIds.has(userId),
        );

        if (registeredNonMembers.length > 0) {
          await Promise.all(
            registeredNonMembers.map((recipientUid) =>
              recordNotification({
                audience: 'direct',
                title: liveTitle,
                body: liveBody,
                screen: 'events',
                clubId,
                clubName,
                recipientUid,
                sourceType: 'interview_live',
                sourceId: event.params.interviewId,
              }),
            ),
          );

          const recipients = await fetchUsersWithTokens(registeredNonMembers);
          const tokens = recipients
            .map((recipient) => recipient.token)
            .filter((token) => token);

          for (const tokenChunk of chunkArray(tokens, 500)) {
            await admin.messaging().sendEachForMulticast({
              tokens: tokenChunk,
              notification: {
                title: liveTitle,
                body: liveBody,
              },
              data: {
                screen: 'events',
                interviewId: event.params.interviewId,
                clubId,
              },
              android: { priority: 'high' },
              apns: { payload: { aps: { sound: 'default', badge: 1 } } },
            });
          }
        }
      }

      // Broadcast active candidate changes for the in-app live banner.
      if (activeCandidatesSignature(beforeData) === activeCandidatesSignature(afterData)) {
        return;
      }

      const activeUpdate = pickActiveCandidateUpdate(beforeData, afterData);
      if (!activeUpdate) {
        return;
      }

      const panels = afterData.panels || [];
      const panel = panels.find((entry) => entry.id === activeUpdate.panelId);
      const panelName = panel?.name || activeUpdate.panelId;

      await admin.messaging().send({
        topic: 'app_all_users',
        data: {
          screen: 'interview_live',
          interviewId: event.params.interviewId,
          candidateName: activeUpdate.candidateName,
          panelId: activeUpdate.panelId,
          panelName,
          clubName,
        },
        android: { priority: 'high' },
        apns: { payload: { aps: { 'content-available': 1 } } },
      });
    } catch (error) {
      console.error('onInterviewCandidateChange error:', error);
    }
  },
);

// --------------------------------------------------
// Test function – sends a simple notification to the global topic
// --------------------------------------------------
exports.sendTestNotification = onCall(async () => {
  await admin.messaging().send({
    topic: 'app_all_users',
    notification: { title: '🔧 Test', body: 'This is a test from callable function.' },
    data: { screen: 'events' },
    android: { priority: 'high' },
    apns: { payload: { aps: { sound: 'default' } } },
  });
  return { success: true };
});

// --------------------------------------------------
// Auth triggers
// --------------------------------------------------
exports.onUserDeleted = functionsV1.region('asia-south1').auth.user().onDelete(async (user) => {
  const uid = user.uid;
  const db = admin.firestore();

  try {
    // 1. Delete the main user document
    await db.collection('users').doc(uid).delete();

    // 2. Delete any pending join requests
    const joinRequestsSnap = await db.collection('join_requests').where('userId', '==', uid).get();
    if (!joinRequestsSnap.empty) {
      const batch = db.batch();
      joinRequestsSnap.docs.forEach((doc) => batch.delete(doc.ref));
      await batch.commit();
    }

    // 3. Remove user from all clubs they are a member of
    const membershipsSnap = await db.collection('memberships').where('userId', '==', uid).get();
    if (!membershipsSnap.empty) {
      // Note: A batch can have up to 500 operations, which is plenty for a typical user's memberships.
      const batch = db.batch();
      const clubRefs = new Set();
      
      membershipsSnap.docs.forEach((doc) => {
        batch.delete(doc.ref);
        const clubId = doc.data().clubId;
        if (clubId) {
          const memberRef = db.collection('clubs').doc(clubId).collection('members').doc(uid);
          batch.delete(memberRef);
          clubRefs.add(clubId);
        }
      });
      
      clubRefs.forEach((clubId) => {
        const clubRef = db.collection('clubs').doc(clubId);
        batch.update(clubRef, { memberCount: admin.firestore.FieldValue.increment(-1) });
      });

      await batch.commit();
    }

    console.log(`Successfully cleaned up data for deleted user: ${uid}`);
  } catch (error) {
    console.error(`Error cleaning up data for user ${uid}:`, error);
  }
});
