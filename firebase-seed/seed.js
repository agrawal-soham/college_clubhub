const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function seedData() {

  // ─── CLUBS ───────────────────────────────────────────────
  const clubs = {
    ieee: {
      name: "IEEE",
      emoji: "⚡",
      category: "Technical",
      description: "Institute of Electrical and Electronics Engineers",
      members: 120
    },
    ecell: {
      name: "E-Cell",
      emoji: "💡",
      category: "Technical",
      description: "Entrepreneurship Cell of the college",
      members: 85
    },
    rotaract: {
      name: "Rotaract",
      emoji: "🌸",
      category: "Student Welfare",
      description: "Service and leadership development club",
      members: 60
    },
    manchatantra: {
      name: "Manchatantra",
      emoji: "🎭",
      category: "Cultural",
      description: "Dramatics and performing arts club",
      members: 45
    }
  };

  for (const [id, data] of Object.entries(clubs)) {
    await db.collection('clubs').doc(id).set(data);
    console.log(`✅ Club added: ${id}`);
  }

  // ─── EVENTS ──────────────────────────────────────────────
  const events = {
    hacksagon: {
      title: "Hacksagon",
      emoji: "💻",
      clubId: "ieee",
      clubName: "IEEE",
      category: "Technical",
      type: "Hackathon",
      date: admin.firestore.Timestamp.fromDate(new Date('2026-03-20')),
      venue: "Main Hall"
    },
    striyochit: {
      title: "Striyochit",
      emoji: "🌸",
      clubId: "rotaract",
      clubName: "Rotaract",
      category: "Student Welfare",
      type: "Cultural",
      date: admin.firestore.Timestamp.fromDate(new Date('2026-03-25')),
      venue: "Auditorium"
    }
  };

  for (const [id, data] of Object.entries(events)) {
    await db.collection('events').doc(id).set(data);
    console.log(`✅ Event added: ${id}`);
  }

  // ─── USERS ───────────────────────────────────────────────
  const users = {
    test_user_1: {
      name: "Soham",
      email: "soham@test.com",
      avatarUrl: "",
      joinedAt: admin.firestore.Timestamp.now()
    }
  };

  for (const [id, data] of Object.entries(users)) {
    await db.collection('users').doc(id).set(data);
    console.log(`✅ User added: ${id}`);
  }

  // ─── MEMBERSHIPS ─────────────────────────────────────────
  const memberships = [
    {
      userId: "test_user_1",
      clubId: "manchatantra",
      role: "Executive",
      joinedAt: admin.firestore.Timestamp.now()
    },
    {
      userId: "test_user_1",
      clubId: "ieee",
      role: "Member",
      joinedAt: admin.firestore.Timestamp.now()
    },
    {
      userId: "test_user_1",
      clubId: "ecell",
      role: "Member",
      joinedAt: admin.firestore.Timestamp.now()
    },
    {
      userId: "test_user_1",
      clubId: "rotaract",
      role: "Member",
      joinedAt: admin.firestore.Timestamp.now()
    }
  ];

  for (const data of memberships) {
    const docId = `${data.userId}_${data.clubId}`;
    await db.collection('memberships').doc(docId).set(data);
    console.log(`✅ Membership added: ${docId}`);
  }

  console.log('🎉 All data seeded successfully!');
  process.exit(0);
}

seedData().catch(console.error);