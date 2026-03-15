import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();

interface TaskData {
  id: string;
  title: string;
  description: string;
  assignedTo: string;
  assignedToName?: string;
  assignedBy: string;
  assignedByName?: string;
  status: string;
  priority: string;
  deadline?: admin.firestore.Timestamp;
}

interface UserData {
  uid: string;
  name: string;
  fcmToken?: string;
  role: string;
}

interface CommentData {
  taskId: string;
  userId: string;
  userName: string;
  text: string;
}

async function sendPushNotification(
  fcmToken: string,
  title: string,
  body: string,
  data?: Record<string, string>
): Promise<void> {
  try {
    await messaging.send({
      token: fcmToken,
      notification: {
        title,
        body,
      },
      data: data || {},
      android: {
        priority: "high",
        notification: {
          channelId: "high_importance_channel",
          priority: "high",
          defaultSound: true,
        },
      },
      apns: {
        payload: {
          aps: {
            alert: {
              title,
              body,
            },
            sound: "default",
            badge: 1,
          },
        },
      },
    });
    functions.logger.info(`Notification sent to token: ${fcmToken.substring(0, 20)}...`);
  } catch (error) {
    functions.logger.error("Error sending notification:", error);
  }
}

async function createInAppNotification(
  userId: string,
  title: string,
  body: string,
  type: string,
  taskId?: string
): Promise<void> {
  try {
    await db.collection("users").doc(userId).collection("notifications").add({
      title,
      body,
      type,
      taskId: taskId || null,
      read: false,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (error) {
    functions.logger.error("Error creating in-app notification:", error);
  }
}

export const onTaskCreated = functions.firestore
  .document("tasks/{taskId}")
  .onCreate(async (snapshot, context) => {
    const task = snapshot.data() as TaskData;
    const taskId = context.params.taskId;

    functions.logger.info(`Task created: ${taskId}`);

    const workerDoc = await db.collection("users").doc(task.assignedTo).get();
    if (!workerDoc.exists) return;

    const worker = workerDoc.data() as UserData;

    const title = "New Task Assigned";
    const body = `You have been assigned: "${task.title}"`;

    await createInAppNotification(
      task.assignedTo,
      title,
      body,
      "task_assigned",
      taskId
    );

    if (worker.fcmToken) {
      await sendPushNotification(worker.fcmToken, title, body, {
        taskId,
        type: "task_assigned",
      });
    }
  });

export const onTaskUpdated = functions.firestore
  .document("tasks/{taskId}")
  .onUpdate(async (change, context) => {
    const beforeData = change.before.data() as TaskData;
    const afterData = change.after.data() as TaskData;
    const taskId = context.params.taskId;

    if (beforeData.status !== afterData.status) {
      functions.logger.info(`Task ${taskId} status changed: ${beforeData.status} -> ${afterData.status}`);

      const managerDoc = await db.collection("users").doc(afterData.assignedBy).get();
      if (!managerDoc.exists) return;

      const manager = managerDoc.data() as UserData;

      const statusText = afterData.status.replace("_", " ");
      const title = "Task Status Updated";
      const body = `"${afterData.title}" is now ${statusText}`;

      await createInAppNotification(
        afterData.assignedBy,
        title,
        body,
        "status_change",
        taskId
      );

      if (manager.fcmToken) {
        await sendPushNotification(manager.fcmToken, title, body, {
          taskId,
          type: "status_change",
          newStatus: afterData.status,
        });
      }
    }
  });

export const onCommentAdded = functions.firestore
  .document("tasks/{taskId}/comments/{commentId}")
  .onCreate(async (snapshot, context) => {
    const comment = snapshot.data() as CommentData;
    const taskId = context.params.taskId;

    functions.logger.info(`Comment added to task: ${taskId}`);

    const taskDoc = await db.collection("tasks").doc(taskId).get();
    if (!taskDoc.exists) return;

    const task = taskDoc.data() as TaskData;

    const usersToNotify: string[] = [];

    if (comment.userId !== task.assignedTo) {
      usersToNotify.push(task.assignedTo);
    }
    if (comment.userId !== task.assignedBy) {
      usersToNotify.push(task.assignedBy);
    }

    const title = "New Comment";
    const body = `${comment.userName} commented on "${task.title}"`;

    for (const userId of usersToNotify) {
      await createInAppNotification(
        userId,
        title,
        body,
        "new_comment",
        taskId
      );

      const userDoc = await db.collection("users").doc(userId).get();
      if (userDoc.exists) {
        const user = userDoc.data() as UserData;
        if (user.fcmToken) {
          await sendPushNotification(user.fcmToken, title, body, {
            taskId,
            type: "new_comment",
          });
        }
      }
    }
  });

export const checkDeadlines = functions.pubsub
  .schedule("every 1 hours")
  .onRun(async () => {
    functions.logger.info("Running deadline check...");

    const now = new Date();
    const twentyFourHoursLater = new Date(now.getTime() + 24 * 60 * 60 * 1000);

    const tasksSnapshot = await db
      .collection("tasks")
      .where("status", "in", ["pending", "in_progress"])
      .where("deadline", "<=", admin.firestore.Timestamp.fromDate(twentyFourHoursLater))
      .where("deadline", ">", admin.firestore.Timestamp.fromDate(now))
      .get();

    functions.logger.info(`Found ${tasksSnapshot.size} tasks with approaching deadlines`);

    for (const doc of tasksSnapshot.docs) {
      const task = doc.data() as TaskData;
      const taskId = doc.id;

      const notificationRef = db
        .collection("users")
        .doc(task.assignedTo)
        .collection("notifications");

      const existingNotification = await notificationRef
        .where("taskId", "==", taskId)
        .where("type", "==", "task_deadline")
        .where("createdAt", ">", admin.firestore.Timestamp.fromDate(
          new Date(now.getTime() - 12 * 60 * 60 * 1000)
        ))
        .limit(1)
        .get();

      if (!existingNotification.empty) {
        continue;
      }

      const title = "Deadline Approaching";
      const body = `"${task.title}" is due in less than 24 hours`;

      await createInAppNotification(
        task.assignedTo,
        title,
        body,
        "task_deadline",
        taskId
      );

      const workerDoc = await db.collection("users").doc(task.assignedTo).get();
      if (workerDoc.exists) {
        const worker = workerDoc.data() as UserData;
        if (worker.fcmToken) {
          await sendPushNotification(worker.fcmToken, title, body, {
            taskId,
            type: "task_deadline",
          });
        }
      }
    }

    return null;
  });

export const cleanOldNotifications = functions.pubsub
  .schedule("every 24 hours")
  .onRun(async () => {
    functions.logger.info("Cleaning old notifications...");

    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

    const usersSnapshot = await db.collection("users").get();
    let deletedCount = 0;

    for (const userDoc of usersSnapshot.docs) {
      const notificationsSnapshot = await userDoc.ref
        .collection("notifications")
        .where("createdAt", "<", admin.firestore.Timestamp.fromDate(thirtyDaysAgo))
        .get();

      const batch = db.batch();
      notificationsSnapshot.docs.forEach((doc) => {
        batch.delete(doc.ref);
        deletedCount++;
      });
      await batch.commit();
    }

    functions.logger.info(`Deleted ${deletedCount} old notifications`);
    return null;
  });
