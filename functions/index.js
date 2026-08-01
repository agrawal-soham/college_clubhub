const { onDocumentCreated, onDocumentWritten } = require('firebase-functions/v2/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

admin.initializeApp();

const notificationsCollection = () => admin.firestore().collection('notifications');

const createNotificationPayload = ({ topic, title, body, data }) => ({
  topic,
  notification: { title, body },
  data,
  android: { priority: 'high' },
  apns: { payload: { aps: { sound: 'default' } } },
});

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

      // Check if status changed to 'live'
      if (beforeData?.status !== 'live' && afterData?.status === 'live') {
        const liveTitle = `${clubName}: Interview is LIVE!`;
        const liveBody = `${eventTitle} interviews are now live!`;

        await recordNotification({
          audience: 'all',
          title: liveTitle,
          body: liveBody,
          screen: 'events',
          clubId,
          clubName,
          sourceType: 'interview_live',
          sourceId: event.params.interviewId,
        });

        await admin.messaging().send(createNotificationPayload({
          topic: 'app_all_users',
          title: liveTitle,
          body: liveBody,
          data: {
            screen: 'events',
            interviewId: event.params.interviewId,
            clubId,
          },
        }));
      }

      // Only fire live candidate updates when activeCandidates / currentCandidateId actually changes
      if (beforeData?.currentCandidateId === afterData?.currentCandidateId) {
        return;
      }

      // If candidate was cleared (interview done/absent), don't send
      if (!afterData?.currentCandidateId) {
        return;
      }

      const candidateName = afterData.currentCandidateName || 'A candidate';
      const panelId = afterData.currentPanelId || '';

      let panelName = panelId;
      const panels = afterData.panels || [];
      const panel = panels.find((p) => p.id === panelId);
      if (panel) {
        panelName = panel.name || panelId;
      }

      await admin.messaging().send({
        topic: 'app_all_users',
        data: {
          screen: 'interview_live',
          interviewId: event.params.interviewId,
          candidateName,
          panelId,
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
