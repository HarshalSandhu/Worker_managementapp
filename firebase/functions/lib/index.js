"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.checkDeadlines = exports.onTaskUpdated = exports.onTaskCreated = exports.verifyTelegramLinkCode = exports.testSendMessage = exports.deleteWebhook = exports.getTelegramBotInfo = exports.saveBotToken = exports.setupTelegramWebhook = exports.telegramWebhook = void 0;
const admin = require("firebase-admin");
const functions = require("firebase-functions");
admin.initializeApp();
const db = admin.firestore();
class TelegramBotService {
    constructor(botToken, adminId) {
        this.botToken = botToken;
        this.adminId = adminId;
    }
    async sendMessage(chatId, text, parseMode = "HTML") {
        try {
            const response = await fetch(`https://api.telegram.org/bot${this.botToken}/sendMessage`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify({
                    chat_id: chatId,
                    text,
                    parse_mode: parseMode,
                }),
            });
            if (!response.ok) {
                functions.logger.error(`Failed to send message: ${response.statusText}`);
            }
        }
        catch (error) {
            functions.logger.error("Error sending Telegram message:", error);
        }
    }
    async sendTaskCreatedNotification(task, scheduled = false) {
        const scheduledText = scheduled
            ? `\n📅 <b>Scheduled:</b> ${task.scheduledAt ? new Date(task.scheduledAt.toDate()).toLocaleString() : "Immediate"}`
            : "";
        const deadlineText = task.deadline
            ? `\n⏰ <b>Deadline:</b> ${new Date(task.deadline.toDate()).toLocaleString()}`
            : "";
        const message = `✅ <b>Task Created</b>
    
📝 <b>Title:</b> ${task.title}
👤 <b>Worker:</b> ${task.workerName}
🏷️ <b>Priority:</b> ${task.priority}${scheduledText}${deadlineText}
    
Task ID: <code>${task.id}</code>`;
        const chatId = await this.getChatId();
        if (chatId) {
            return this.sendMessage(chatId, message);
        }
    }
    async getChatId() {
        const userDoc = await db.collection("users").doc(this.adminId).get();
        if (!userDoc.exists)
            return null;
        const userData = userDoc.data();
        const chatId = userData.telegramChatId;
        if (!chatId)
            return null;
        return parseInt(chatId, 10);
    }
    getAdminId() {
        return this.adminId;
    }
}
function generateLinkCode() {
    const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    let code = "";
    for (let i = 0; i < 6; i++) {
        code += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    return code;
}
function parseTaskCommand(text) {
    const patterns = [
        /^\/task\s+(\w+)\s+(.+?)\s+(tomorrow|today|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\s+(\d{1,2}(?::\d{2})?\s*(?:am|pm)?)/i,
        /^\/task\s+(\w+)\s+(.+?)\s+(\d{4}-\d{2}-\d{2})/,
        /^\/task\s+(\w+)\s+(.+?)\s+(daily|weekly|monthly)$/i,
        /^\/task\s+(\w+)\s+(.+)/i,
    ];
    for (const pattern of patterns) {
        const match = text.trim().match(pattern);
        if (match) {
            const [, workerName, title, dateStr, timeStr] = match;
            let scheduledAt;
            let recurringType;
            if (dateStr) {
                if (["daily", "weekly", "monthly"].includes(dateStr.toLowerCase())) {
                    recurringType = dateStr.toLowerCase();
                }
                else {
                    scheduledAt = parseDateTime(dateStr, timeStr);
                }
            }
            return {
                workerName: workerName.trim(),
                title: title.trim(),
                scheduledAt,
                recurringType,
            };
        }
    }
    return null;
}
function parseDateTime(dateStr, timeStr) {
    var _a;
    const now = new Date();
    let date;
    switch (dateStr.toLowerCase()) {
        case "today":
            date = now;
            break;
        case "tomorrow":
            date = new Date(now);
            date.setDate(date.getDate() + 1);
            break;
        case "monday":
        case "tuesday":
        case "wednesday":
        case "thursday":
        case "friday":
        case "saturday":
        case "sunday":
            date = getNextDayOfWeek(dateStr.toLowerCase());
            break;
        default:
            if (/^\d{4}-\d{2}-\d{2}$/.test(dateStr)) {
                date = new Date(dateStr);
            }
            else {
                date = now;
            }
    }
    if (timeStr) {
        const timeMatch = timeStr.match(/(\d{1,2})(?::(\d{2}))?\s*(am|pm)?/i);
        if (timeMatch) {
            let hours = parseInt(timeMatch[1], 10);
            const minutes = parseInt(timeMatch[2] || "0", 10);
            const period = (_a = timeMatch[3]) === null || _a === void 0 ? void 0 : _a.toLowerCase();
            if (period === "pm" && hours < 12)
                hours += 12;
            if (period === "am" && hours === 12)
                hours = 0;
            date.setHours(hours, minutes, 0, 0);
        }
    }
    else {
        date.setHours(9, 0, 0, 0);
    }
    return date;
}
function getNextDayOfWeek(dayName) {
    const days = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
    const targetDay = days.indexOf(dayName);
    const today = new Date();
    const result = new Date(today);
    const todayDay = today.getDay();
    const diff = targetDay - todayDay;
    if (diff <= 0) {
        result.setDate(today.getDate() + 7 + diff);
    }
    else {
        result.setDate(today.getDate() + diff);
    }
    return result;
}
async function handleTelegramUpdate(update, botToken, adminId) {
    if (!update.message || !update.message.text)
        return;
    const chatId = update.message.chat.id;
    const text = update.message.text.trim();
    functions.logger.info(`Telegram update for admin ${adminId} from ${chatId}: ${text}`);
    const bot = new TelegramBotService(botToken, adminId);
    const command = text.split(" ")[0].toLowerCase();
    switch (command) {
        case "/start":
            await bot.sendMessage(chatId, `👋 <b>Welcome to Worker Management Bot!</b>\n\n` +
                `Use this bot to manage YOUR tasks.\n\n` +
                `📋 <b>Available Commands:</b>\n` +
                `/help - Show all commands\n` +
                `/link - Link your chat to admin account\n` +
                `/task [worker] [title] [date] - Create task\n` +
                `/tasks - List your active tasks\n` +
                `/cancel [task_id] - Cancel a task`);
            break;
        case "/help":
            await bot.sendMessage(chatId, `📋 <b>Available Commands:</b>\n\n` +
                `<b>Account:</b>\n` +
                `/link - Link your Telegram chat\n` +
                `/unlink - Unlink your Telegram\n\n` +
                `<b>Tasks:</b>\n` +
                `/task [worker] [title] [date] - Create task\n` +
                `/schedule [worker] [title] [date] [time] - Schedule task\n` +
                `/tasks - List YOUR active tasks\n` +
                `/cancel [task_id] - Cancel task\n\n` +
                `<b>Examples:</b>\n` +
                `/task John Fix bug tomorrow 10am\n` +
                `/task John Daily report daily\n` +
                `/task Alice Update docs 2024-01-15`);
            break;
        case "/link":
            const existingLink = await db.collection("telegram_link_codes")
                .where("chatId", "==", chatId)
                .where("adminId", "==", adminId)
                .where("used", "==", false)
                .limit(1)
                .get();
            if (!existingLink.empty) {
                await bot.sendMessage(chatId, `🔗 <b>Already Linked!</b>\n\n` +
                    `Your Telegram is already linked to this bot.\n` +
                    `Use /unlink to disconnect.`);
                break;
            }
            const linkCode = generateLinkCode();
            await db.collection("telegram_link_codes").add({
                adminId,
                chatId,
                code: linkCode,
                createdAt: admin.firestore.FieldValue.serverTimestamp(),
                expiresAt: new Date(Date.now() + 5 * 60 * 1000),
                used: false,
            });
            await bot.sendMessage(chatId, `🔗 <b>Link Code Generated</b>\n\n` +
                `Your code: <code>${linkCode}</code>\n\n` +
                `⚠️ Code expires in 5 minutes.\n` +
                `Go to the app → Telegram Settings → Enter code`);
            break;
        case "/unlink":
            await db.collection("users").doc(adminId).update({
                telegramChatId: admin.firestore.FieldValue.delete(),
                telegramNotifications: false,
            });
            await bot.sendMessage(chatId, `✅ Your Telegram has been unlinked.`);
            break;
        case "/tasks":
            const tasksSnapshot = await db.collection("tasks")
                .where("adminId", "==", adminId)
                .where("status", "in", ["pending", "in_progress", "scheduled"])
                .orderBy("createdAt", "desc")
                .limit(10)
                .get();
            if (tasksSnapshot.empty) {
                await bot.sendMessage(chatId, `📋 You have no active tasks.`);
            }
            else {
                let response = `📋 <b>Your Active Tasks:</b>\n\n`;
                tasksSnapshot.docs.forEach((doc, index) => {
                    const task = doc.data();
                    const status = task.status === "scheduled" ? "📅" : task.status === "pending" ? "⏳" : "🔄";
                    response += `${index + 1}. ${status} <b>${task.title}</b>\n`;
                    response += `   👤 ${task.workerName}\n`;
                    if (task.scheduledAt) {
                        response += `   📅 ${new Date(task.scheduledAt.toDate()).toLocaleString()}\n`;
                    }
                    else if (task.deadline) {
                        response += `   ⏰ ${new Date(task.deadline.toDate()).toLocaleString()}\n`;
                    }
                    response += `   ID: <code>${doc.id}</code>\n\n`;
                });
                await bot.sendMessage(chatId, response);
            }
            break;
        case "/task":
        case "/schedule":
            const taskInfo = parseTaskCommand(text);
            if (!taskInfo) {
                await bot.sendMessage(chatId, `❌ Invalid command format.\n\n` +
                    `Usage: /task [worker] [title] [date]\n` +
                    `Example: /task John Fix bug tomorrow 10am`);
                break;
            }
            const workerQuery = await db.collection("users")
                .where("name", "==", taskInfo.workerName)
                .where("role", "==", "worker")
                .where("adminId", "==", adminId)
                .limit(1)
                .get();
            if (workerQuery.empty) {
                await bot.sendMessage(chatId, `❌ Worker "${taskInfo.workerName}" not found.\n\n` +
                    `Make sure the worker exists and is assigned to you.`);
                break;
            }
            const adminDoc = await db.collection("users").doc(adminId).get();
            const adminData = adminDoc.data();
            const now = admin.firestore.Timestamp.now();
            const taskRef = await db.collection("tasks").add({
                title: taskInfo.title,
                description: "",
                workerName: taskInfo.workerName,
                adminName: adminData.name,
                adminId: adminId,
                status: taskInfo.scheduledAt ? "scheduled" : "pending",
                priority: "medium",
                priorityOrder: 0,
                scheduledAt: taskInfo.scheduledAt ? admin.firestore.Timestamp.fromDate(taskInfo.scheduledAt) : null,
                deadline: null,
                isRecurring: !!taskInfo.recurringType,
                recurringType: taskInfo.recurringType,
                createdAt: now,
                updatedAt: now,
            });
            await bot.sendMessage(chatId, `✅ <b>Task Created!</b>\n\n` +
                `📝 <b>${taskInfo.title}</b>\n` +
                `👤 Worker: ${taskInfo.workerName}\n` +
                `📅 Status: ${taskInfo.scheduledAt ? "Scheduled" : "Pending"}\n\n` +
                `Task ID: <code>${taskRef.id}</code>`);
            break;
        case "/cancel":
            const taskIdToCancel = text.replace("/cancel", "").trim();
            if (!taskIdToCancel) {
                await bot.sendMessage(chatId, `Usage: /cancel [task_id]`);
                break;
            }
            const taskToCancel = await db.collection("tasks").doc(taskIdToCancel).get();
            if (!taskToCancel.exists) {
                await bot.sendMessage(chatId, `❌ Task not found.`);
                break;
            }
            const taskData = taskToCancel.data();
            if (taskData.adminId !== adminId) {
                await bot.sendMessage(chatId, `❌ You can only cancel YOUR tasks.`);
                break;
            }
            await taskToCancel.ref.update({
                status: "cancelled",
                updatedAt: admin.firestore.Timestamp.now(),
            });
            await bot.sendMessage(chatId, `✅ Task "${taskData.title}" has been cancelled.`);
            break;
        default:
            if (text.startsWith("/")) {
                await bot.sendMessage(chatId, `❓ Unknown command. Type /help for available commands.`);
            }
            break;
    }
}
// ========== Cloud Functions ==========
// Main Telegram webhook - routes to the correct admin's bot
exports.telegramWebhook = functions.https.onRequest(async (req, res) => {
    if (req.method !== "POST") {
        res.status(405).send("Method not allowed");
        return;
    }
    try {
        const update = req.body;
        // Extract bot token from Authorization header or query param
        const botToken = req.headers['x-telegram-bot-token'] ||
            req.query['token'];
        if (!botToken) {
            functions.logger.error("No bot token provided");
            res.status(400).json({ error: "Bot token required" });
            return;
        }
        // Find admin by bot token
        const adminSnapshot = await db.collection("users")
            .where("telegramBotToken", "==", botToken)
            .where("role", "==", "admin")
            .limit(1)
            .get();
        if (adminSnapshot.empty) {
            functions.logger.error("Admin not found for bot token");
            res.status(404).json({ error: "Bot not configured" });
            return;
        }
        const adminId = adminSnapshot.docs[0].id;
        await handleTelegramUpdate(update, botToken, adminId);
        res.json({ ok: true });
    }
    catch (error) {
        functions.logger.error("Error handling Telegram update:", error);
        res.status(500).json({ error: "Internal error" });
    }
});
// Setup webhook for a specific admin's bot
exports.setupTelegramWebhook = functions.https.onRequest(async (req, res) => {
    const { adminId, botToken } = req.body;
    if (!adminId || !botToken) {
        res.status(400).json({ error: "adminId and botToken required" });
        return;
    }
    functions.logger.info(`Setting up webhook for admin ${adminId}`);
    const webhookUrl = `https://us-central1-${process.env.GCLOUD_PROJECT}.cloudfunctions.net/telegramWebhook?token=${botToken}`;
    try {
        // First, verify the bot token is valid
        const botInfoResponse = await fetch(`https://api.telegram.org/bot${botToken}/getMe`);
        const botInfo = await botInfoResponse.json();
        if (!botInfo.ok) {
            functions.logger.error(`Invalid bot token: ${botInfo.description}`);
            res.status(400).json({ error: "Invalid bot token", details: botInfo.description });
            return;
        }
        functions.logger.info(`Bot verified: @${botInfo.result.username}`);
        // Set the webhook
        const webhookResponse = await fetch(`https://api.telegram.org/bot${botToken}/setWebhook`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                url: webhookUrl,
                allowed_updates: ["message"],
            }),
        });
        const webhookData = await webhookResponse.json();
        if (!webhookData.ok) {
            functions.logger.error(`Failed to set webhook: ${webhookData.description}`);
            res.status(500).json({ error: "Failed to set webhook", details: webhookData.description });
            return;
        }
        functions.logger.info(`Webhook set to: ${webhookUrl}`);
        // Save bot config to Firestore using the exact document path
        const userRef = db.collection("users").doc(adminId);
        await userRef.set({
            telegramBotToken: botToken,
            telegramBotUsername: botInfo.result.username,
        }, { merge: true });
        // Verify it was saved
        const savedDoc = await userRef.get();
        functions.logger.info(`User doc exists: ${savedDoc.exists}`);
        if (savedDoc.exists) {
            functions.logger.info(`Saved data: ${JSON.stringify(savedDoc.data())}`);
        }
        functions.logger.info(`Bot config saved for admin ${adminId}`);
        res.json({
            ok: true,
            message: "Webhook set successfully",
            botUsername: botInfo.result.username,
            webhookUrl,
            savedToDoc: savedDoc.exists,
        });
    }
    catch (error) {
        functions.logger.error("Error setting webhook:", error);
        res.status(500).json({ error: "Failed to set webhook", details: String(error) });
    }
});
// Debug function to save bot token directly
exports.saveBotToken = functions.https.onRequest(async (req, res) => {
    const { adminId, botToken, botUsername } = req.body;
    if (!adminId || !botToken) {
        res.status(400).json({ error: "adminId and botToken required" });
        return;
    }
    try {
        const userRef = db.collection("users").doc(adminId);
        await userRef.set({
            telegramBotToken: botToken,
            telegramBotUsername: botUsername || "bot",
        }, { merge: true });
        const savedDoc = await userRef.get();
        res.json({
            ok: true,
            saved: savedDoc.exists,
            data: savedDoc.data(),
        });
    }
    catch (error) {
        functions.logger.error("Error saving bot token:", error);
        res.status(500).json({ error: String(error) });
    }
});
// Get bot info
exports.getTelegramBotInfo = functions.https.onRequest(async (req, res) => {
    const botToken = req.query['token'];
    if (!botToken) {
        res.status(400).json({ error: "token required" });
        return;
    }
    try {
        const response = await fetch(`https://api.telegram.org/bot${botToken}/getMe`);
        const data = await response.json();
        res.json(data);
    }
    catch (error) {
        functions.logger.error("Error getting bot info:", error);
        res.status(500).json({ error: "Failed to get bot info" });
    }
});
// Delete webhook and get updates (for testing)
exports.deleteWebhook = functions.https.onRequest(async (req, res) => {
    const botToken = req.query['token'];
    if (!botToken) {
        res.status(400).json({ error: "token required" });
        return;
    }
    try {
        // Delete webhook
        const deleteResponse = await fetch(`https://api.telegram.org/bot${botToken}/deleteWebhook`);
        const deleteData = await deleteResponse.json();
        // Get webhook info
        const infoResponse = await fetch(`https://api.telegram.org/bot${botToken}/getWebhookInfo`);
        const infoData = await infoResponse.json();
        res.json({
            deleteWebhook: deleteData,
            webhookInfo: infoData,
        });
    }
    catch (error) {
        functions.logger.error("Error deleting webhook:", error);
        res.status(500).json({ error: "Failed to delete webhook" });
    }
});
// Test sending a message from bot to chat
exports.testSendMessage = functions.https.onRequest(async (req, res) => {
    const { botToken, chatId, message } = req.body;
    if (!botToken || !chatId || !message) {
        res.status(400).json({ error: "botToken, chatId, and message required" });
        return;
    }
    try {
        const response = await fetch(`https://api.telegram.org/bot${botToken}/sendMessage`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                chat_id: chatId,
                text: message,
                parse_mode: "HTML",
            }),
        });
        const data = await response.json();
        res.json(data);
    }
    catch (error) {
        functions.logger.error("Error sending test message:", error);
        res.status(500).json({ error: "Failed to send message" });
    }
});
// Verify link code from Flutter app
exports.verifyTelegramLinkCode = functions.https.onRequest(async (req, res) => {
    const { code, uid } = req.body;
    if (!code || !uid) {
        res.status(400).json({ error: "code and uid required" });
        return;
    }
    const normalizedCode = code.toUpperCase().trim();
    try {
        // Find the link code
        const codeSnapshot = await db.collection("telegram_link_codes")
            .where("code", "==", normalizedCode)
            .where("used", "==", false)
            .where("expiresAt", ">", admin.firestore.Timestamp.now())
            .limit(1)
            .get();
        if (codeSnapshot.empty) {
            res.json({ ok: false, error: "Invalid or expired code" });
            return;
        }
        const codeData = codeSnapshot.docs[0].data();
        // Verify this code belongs to the requesting admin
        if (codeData.adminId !== uid) {
            res.json({ ok: false, error: "Code does not belong to this admin" });
            return;
        }
        // Mark code as used and link the chat
        await codeSnapshot.docs[0].ref.update({ used: true });
        await db.collection("users").doc(uid).update({
            telegramChatId: codeData.chatId.toString(),
            telegramNotifications: true,
        });
        // Send confirmation to Telegram
        const adminDoc = await db.collection("users").doc(uid).get();
        const adminData = adminDoc.data();
        if (adminData.telegramBotToken) {
            const bot = new TelegramBotService(adminData.telegramBotToken, uid);
            await bot.sendMessage(codeData.chatId, `✅ <b>Successfully Linked!</b>\n\n` +
                `Your Telegram is now connected to your admin account.\n` +
                `You can now receive task updates.`);
        }
        res.json({ ok: true, chatId: codeData.chatId });
    }
    catch (error) {
        functions.logger.error("Error verifying link code:", error);
        res.status(500).json({ error: "Internal error" });
    }
});
// ========== Existing Cloud Functions ==========
async function sendPushNotification(fcmToken, title, body, data) {
    try {
        await admin.messaging().send({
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
    }
    catch (error) {
        functions.logger.error("Error sending notification:", error);
    }
}
async function createInAppNotification(userId, title, body, type, taskId) {
    try {
        await db.collection("users").doc(userId).collection("notifications").add({
            title,
            body,
            type,
            taskId: taskId || null,
            read: false,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
    }
    catch (error) {
        functions.logger.error("Error creating in-app notification:", error);
    }
}
exports.onTaskCreated = functions.firestore
    .document("tasks/{taskId}")
    .onCreate(async (snapshot, context) => {
    const task = snapshot.data();
    const taskId = context.params.taskId;
    functions.logger.info(`Task created: ${taskId}`);
    // Find worker
    const workersSnapshot = await db.collection("users")
        .where("name", "==", task.workerName)
        .where("adminId", "==", task.adminId)
        .limit(1)
        .get();
    if (workersSnapshot.empty)
        return;
    const workerId = workersSnapshot.docs[0].id;
    const worker = workersSnapshot.docs[0].data();
    const title = "New Task Assigned";
    const body = `You have been assigned: "${task.title}"`;
    await createInAppNotification(workerId, title, body, "task_assigned", taskId);
    if (worker.fcmToken) {
        await sendPushNotification(worker.fcmToken, title, body, {
            taskId,
            type: "task_assigned",
        });
    }
});
exports.onTaskUpdated = functions.firestore
    .document("tasks/{taskId}")
    .onUpdate(async (change, context) => {
    const beforeData = change.before.data();
    const afterData = change.after.data();
    const taskId = context.params.taskId;
    if (beforeData.status !== afterData.status) {
        functions.logger.info(`Task ${taskId} status changed: ${beforeData.status} -> ${afterData.status}`);
        // Notify admin
        const adminDoc = await db.collection("users").doc(afterData.adminId).get();
        if (!adminDoc.exists)
            return;
        const admin = adminDoc.data();
        const statusText = afterData.status.replace("_", " ");
        const title = "Task Status Updated";
        const body = `"${afterData.title}" is now ${statusText}`;
        await createInAppNotification(afterData.adminId, title, body, "status_change", taskId);
        if (admin.fcmToken) {
            await sendPushNotification(admin.fcmToken, title, body, {
                taskId,
                type: "status_change",
                newStatus: afterData.status,
            });
        }
        // Send Telegram notification if configured
        if (admin.telegramBotToken && admin.telegramChatId && admin.telegramNotifications) {
            const bot = new TelegramBotService(admin.telegramBotToken, afterData.adminId);
            await bot.sendMessage(parseInt(admin.telegramChatId, 10), `📋 <b>Task Update</b>\n\n` +
                `📝 <b>${afterData.title}</b>\n` +
                `👤 Worker: ${afterData.workerName}\n` +
                `🔄 Status: <b>${statusText}</b>`);
        }
    }
});
exports.checkDeadlines = functions.pubsub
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
    for (const doc of tasksSnapshot.docs) {
        const task = doc.data();
        // Find worker
        const workersSnapshot = await db.collection("users")
            .where("name", "==", task.workerName)
            .where("adminId", "==", task.adminId)
            .limit(1)
            .get();
        if (workersSnapshot.empty)
            continue;
        const workerId = workersSnapshot.docs[0].id;
        const worker = workersSnapshot.docs[0].data();
        const title = "Deadline Approaching";
        const body = `"${task.title}" is due in less than 24 hours`;
        await createInAppNotification(workerId, title, body, "task_deadline", doc.id);
        if (worker.fcmToken) {
            await sendPushNotification(worker.fcmToken, title, body, {
                taskId: doc.id,
                type: "task_deadline",
            });
        }
    }
    return null;
});
//# sourceMappingURL=index.js.map