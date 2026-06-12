const { onDocumentCreated, onDocumentWritten } = require('firebase-functions/v2/firestore');
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');

admin.initializeApp();

const createNotificationPayload = ({ topic, title, body, data }) => ({
  topic,
  notification: { title, body },
  data,
  android: { priority: 'high' },
  apns: { payload: { aps: { sound: 'default' } } },
});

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

      await admin.messaging().send(createNotificationPayload({
        topic,
        title: `${clubName}: New Notice`,
        body: getSnippet(message),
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

      await admin.messaging().send(createNotificationPayload({
        topic,
        title: `${clubName}: New Event`,
        body: `${title} at ${venue}`,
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

      await admin.messaging().send(createNotificationPayload({
        topic,
        title: `${clubName}: Join Request`,
        body: `${userName} has requested to join`,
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
 */
exports.callInterviewCandidate = onCall(async (request) => {
  try {
    const { candidateUid, interviewTitle, clubName, interviewId } = request.data;

    if (!candidateUid || !interviewId) {
      throw new HttpsError('invalid-argument', 'candidateUid and interviewId are required.');
    }

    // Look up the candidate's FCM token
    const userDoc = await admin.firestore().doc(`users/${candidateUid}`).get();
    if (!userDoc.exists) {
      throw new HttpsError('not-found', 'User not found.');
    }

    const token = userDoc.data()?.fcmToken;
    if (!token) {
      console.warn(`No FCM token for user ${candidateUid}, skipping notification.`);
      return { success: false, reason: 'no_token' };
    }

    await admin.messaging().send({
      token,
      notification: {
        title: `${clubName || 'Club'}: You're being called!`,
        body: `It's your turn for the ${interviewTitle || 'interview'}. Please be ready.`,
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
 * Firestore trigger: when the currentCandidateId field changes on an interview
 * document, broadcast to all app users so the "currently interviewing" banner
 * can update in real time.
 */
exports.onInterviewCandidateChange = onDocumentWritten(
  'interviews/{interviewId}',
  async (event) => {
    try {
      const beforeData = event.data.before?.data();
      const afterData = event.data.after?.data();

      // Only fire when currentCandidateId actually changes
      if (beforeData?.currentCandidateId === afterData?.currentCandidateId) {
        return;
      }

      // If candidate was cleared (interview done/absent), don't send
      if (!afterData?.currentCandidateId) {
        return;
      }

      const clubId = afterData.clubId || '';
      let clubName = 'Club';
      if (clubId) {
        const clubDoc = await admin.firestore().doc(`clubs/${clubId}`).get();
        if (clubDoc.exists) {
          clubName = clubDoc.data()?.name || 'Club';
        }
      }

      const candidateName = afterData.currentCandidateName || 'A candidate';
      const panelId = afterData.currentPanelId || '';

      // Find the panel name from the panels array
      let panelName = panelId;
      const panels = afterData.panels || [];
      const panel = panels.find((p) => p.id === panelId);
      if (panel) {
        panelName = panel.name || panelId;
      }

      // Send a data-only message to all users (no visible notification,
      // just data for the in-app live banner)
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
