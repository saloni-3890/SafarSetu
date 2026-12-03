const GuardianSetting = require("../models/GuardianSetting");
const GuardianEvent = require("../models/GuardianEvent");

const getGuardianSettings = async (req, res) => {
    try {
        const userId = req.user.id;

        const [settings] = await GuardianSetting.findOrCreate({
            where: { userId },
            defaults: {
                userId,
                guardianEnabled: false,
                voiceDetection: true,
                panicDetection: true,
                phoneSnatchDetection: true,
            },
        });

        return res.status(200).json({
            success: true,
            settings,
        });
    } catch (error) {
        console.error("Get Guardian Settings Error:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to fetch Guardian settings",
        });
    }
};

const updateGuardianSettings = async (req, res) => {
    try {
        const userId = req.user.id;

        const allowedFields = [
            "guardianEnabled",
            "voiceDetection",
            "panicDetection",
            "phoneSnatchDetection",
        ];

        const updates = {};

        for (const field of allowedFields) {
            if (Object.prototype.hasOwnProperty.call(req.body, field)) {
                if (typeof req.body[field] !== "boolean") {
                    return res.status(400).json({
                        success: false,
                        message: `${field} must be true or false`,
                    });
                }

                updates[field] = req.body[field];
            }
        }

        if (Object.keys(updates).length === 0) {
            return res.status(400).json({
                success: false,
                message: "At least one valid setting is required",
            });
        }

        const [settings] = await GuardianSetting.findOrCreate({
            where: { userId },
            defaults: { userId },
        });

        await settings.update(updates);

        return res.status(200).json({
            success: true,
            settings,
        });
    } catch (error) {
        console.error("Update Guardian Settings Error:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to update Guardian settings",
        });
    }
};

const createGuardianEvent = async (req, res) => {
    try {
        const { eventType, description } = req.body;

        const allowedTypes = [
            "VOICE_DISTRESS",
            "SUDDEN_MOTION",
            "PANIC",
        ];

        if (!allowedTypes.includes(eventType)) {
            return res.status(400).json({
                success: false,
                message: "Invalid Guardian event type",
            });
        }

        const event = await GuardianEvent.create({
            userId: req.user.id,
            eventType,
            description: description || null,
            status: "DETECTED",
        });

        return res.status(201).json({
            success: true,
            message: "Guardian event recorded",
            event,
        });
    } catch (error) {
        console.error("Create Guardian Event Error:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to save Guardian event",
        });
    }
};

const getGuardianEvents = async (req, res) => {
    try {
        const events = await GuardianEvent.findAll({
            where: { userId: req.user.id },
            order: [["createdAt", "DESC"]],
            limit: 50,
        });

        return res.status(200).json({
            success: true,
            events,
        });
    } catch (error) {
        console.error("Get Guardian Events Error:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to fetch Guardian events",
        });
    }
};

module.exports = {
    getGuardianSettings,
    updateGuardianSettings,
    createGuardianEvent,
    getGuardianEvents,
};