importScripts('https://www.gstatic.com/firebasejs/9.0.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.0.0/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyCKWHzdnLI186hZP4QoZ1fOGeTX0Y4rpIw',
  authDomain: 'worker-dfa6c.firebaseapp.com',
  projectId: 'worker-dfa6c',
  storageBucket: 'worker-dfa6c.firebasestorage.app',
  messagingSenderId: '898024306951',
  appId: '1:898024306951:web:PLACEHOLDER_WEB_APP_ID',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage(function(payload) {
  console.log('[firebase-messaging-sw.js] Received background message ', payload);
  const notificationTitle = payload.notification.title;
  const notificationOptions = {
    body: payload.notification.body,
    icon: '/icons/AppIcon.png',
  };

  self.registration.showNotification(notificationTitle, notificationOptions);
});
