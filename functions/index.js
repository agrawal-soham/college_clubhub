const functions = require('firebase-functions/v2');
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

exports.onAnnouncementCreated = functions.firestore
  .document('announcements/{announcementId}')
  .onCreate(async (event) => {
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
  });

exports.onEventCreated = functions.firestore
  .document('events/{eventId}')
  .onCreate(async (event) => {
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
  });

exports.onJoinRequestCreated = functions.firestore
  .document('join_requests/{requestId}')
  .onCreate(async (event) => {
    try {
      const snap = event.data;
      if (!snap.exists) {
        return;
      }

      const data = snap.data();
      const clubId = data.clubId;
      const userName = data.userName;
      const clubDoc = await admin.firestore().doc(`clubs/${clubId}`).get();
      const clubName = clubDoc.exists ? clubDoc.data()?.clubName || 'Club' : 'Club';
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
  });
