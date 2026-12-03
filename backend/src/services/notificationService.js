const { messaging } = require("../config/firebaseAdmin");
const sendSosNotification = async (contacts, alert) => {
    try {
        for (const contact of contacts) {

            // =========================
            // FCM Notification
            // =========================
            if (contact.fcmToken) {
                try {
                    const message = {
                        token: contact.fcmToken,

                        notification: {
                            title: "SOS ALERT",
                            body: `Emergency alert! Location: ${alert.latitude}, ${alert.longitude}`,
                        },

                        data: {
                            type: "SOS",
                            latitude: String(alert.latitude ?? ""),
                            longitude: String(alert.longitude ?? ""),
                            alertId: String(alert.id ?? ""),
                        },

                        android: {
                            priority: "high",
                            notification: {
                                channelId: "sos_alerts",
                            },
                        },
                    };

                    const response = await messaging.send(message);

                    console.log(
                        `FCM notification sent to ${contact.name}`
                    );

                    console.log(`FCM message ID: ${response}`);

                } catch (error) {
                    console.error(
                        `FCM failed for ${contact.name}:`,
                        error.message
                    );
                }
            }

            // =========================
            // SMS
            // =========================
            // SMS is handled by the Flutter Android app
            // using native Android SmsManager.
        }

        return true;

    } catch (error) {
        console.error("Notification service error:", error);

        return false;
    }
};
const sendJourneyMissedNotification = async (contacts, journey) => {
    try {
        for (const contact of contacts) {

            if (contact.fcmToken) {
                try {
                    const message = {
                        token: contact.fcmToken,

                        notification: {
                            title: "SAFE JOURNEY ALERT",
                            body: `A Safe Journey for ${journey.destination} appears to have been missed.`,
                        },

                        data: {
                            type: "SAFE_JOURNEY_MISSED",
                            journeyId: String(journey.id ?? ""),
                            destination: String(journey.destination ?? ""),
                            expectedArrival: String(
                                journey.expectedArrival ?? ""
                            ),
                        },

                        android: {
                            priority: "high",
                            notification: {
                                channelId: "sos_alerts",
                            },
                        },
                    };

                    const response = await messaging.send(message);

                    console.log(
                        `Safe Journey alert sent to ${contact.name}`
                    );

                    console.log(
                        `FCM message ID: ${response}`
                    );

                } catch (error) {
                    console.error(
                        `Safe Journey FCM failed for ${contact.name}:`,
                        error.message
                    );
                }
            }
        }

        return true;

    } catch (error) {
        console.error(
            "Safe Journey notification error:",
            error
        );

        return false;
    }
};

const User = require("../models/User");
const admin = require("../config/firebaseAdmin");

const sendAuthorityRiskNotification = async ({
    touristName,
    userId,
    riskLevel,
    riskScore,
    latitude,
    longitude,
    assessmentId
}) => {
    try {
        const authorities = await User.findAll({
            where: {
                role: "ADMIN"
            },
            attributes: ["id", "fcmToken"]
        });

        const tokens = authorities
            .map(user => user.fcmToken)
            .filter(token => token && token.length > 0);

        if (!tokens.length) {
            console.log("No authority FCM tokens registered");
            return;
        }

        const message = {
            tokens,
            notification: {
                title: `${riskLevel} Tourist Safety Alert`,
                body: `${touristName} has risk score ${riskScore}/100`
            },
            data: {
                type: "TOURIST_RISK",
                userId: String(userId),
                assessmentId: String(assessmentId),
                riskLevel: String(riskLevel),
                riskScore: String(riskScore),
                latitude: String(latitude),
                longitude: String(longitude)
            },
            android: {
                priority: "high"
            }
        };

        const result = await messaging.sendEachForMulticast(message);

        console.log(
            "Authority risk notifications:",
            result.successCount,
            "sent;",
            result.failureCount,
            "failed"
        );

    } catch (error) {
        console.error("Authority risk notification error:", error);
    }
};

module.exports = {
    // Preserve your existing exports:
    sendSosNotification,
    sendJourneyMissedNotification,
    sendAuthorityRiskNotification
};

