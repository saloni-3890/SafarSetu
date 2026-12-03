const {
    User,
    SosAlert,
    IncidentReport,
    SafetyReport,
    TouristLocation,
    SafetyZone,
    DigitalID,
     TouristRiskAssessment,
     TouristRiskAlert
} = require("../models/associations");
const {
    sendAuthorityRiskNotification
} = require("../services/notificationService");
const { Op } = require("sequelize");
const crypto = require("crypto");
const {
    withDigitalIDContract,
    getDigitalIDFromBlockchain
} = require("../services/fabricService");

// ================= DASHBOARD =================

exports.dashboard = async (req, res) => {
    try {
        const [
            totalTourists,
            activeSOS,
            totalIncidents,
            pendingIncidents,
            totalZones,
            verifiedIDs,
            pendingIDs
        ] = await Promise.all([
            User.count({ where: { role: "USER" } }),
            SosAlert.count({
                where: { status: { [Op.notIn]: ["RESOLVED", "CLOSED"] } }
            }),
            IncidentReport.count(),
            IncidentReport.count({
                where: { status: { [Op.notIn]: ["RESOLVED", "CLOSED"] } }
            }),
            SafetyZone.count({ where: { isActive: true } }),
            DigitalID.count({ where: { status: "VERIFIED" } }),
            DigitalID.count({ where: { status: "PENDING" } })
        ]);

        res.json({
            success: true,
            statistics: {
                totalTourists,
                activeSOS,
                totalIncidents,
                pendingIncidents,
                totalZones,
                verifiedIDs,
                pendingIDs
            }
        });
    } catch (error) {
        console.error("Authority dashboard:", error);
        res.status(500).json({
            success: false,
            message: "Dashboard error"
        });
    }
};

// ================= TOURISTS =================

exports.getTourists = async (req, res) => {
    try {
        const latest = await TouristLocation.findAll({
            attributes: [
                "userId",
                "latitude",
                "longitude",
                "accuracy",
                "recordedAt"
            ],
           include: [
    {
        model: User,
        as: "user",
        attributes: ["id", "name", "phone", "email"],
        where: { role: "USER" }
    },
    {
        model: TouristRiskAssessment,
        as: "riskAssessment",
        required: false
    }
],
            order: [["recordedAt", "DESC"]]
        });

        const seen = new Set();
        const tourists = [];

        for (const item of latest) {
            if (!seen.has(item.userId)) {
                seen.add(item.userId);
                tourists.push(item);
            }
        }

        res.json({ success: true, tourists });
    } catch (error) {
        console.error("Tourist locations:", error);
        res.status(500).json({
            success: false,
            message: "Unable to load tourists"
        });
    }
};

// ================= INCIDENTS =================

exports.getIncidents = async (req, res) => {
    try {
        const incidents = await IncidentReport.findAll({
            include: [{
                model: User,
                as: "user",
                attributes: ["id", "name", "phone", "email"]
            }],
            order: [["createdAt", "DESC"]]
        });

        res.json({ success: true, incidents });
    } catch (error) {
        console.error("Get incidents:", error);
        res.status(500).json({
            success: false,
            message: "Unable to load incidents"
        });
    }
};

exports.updateIncidentStatus = async (req, res) => {
    try {
        const { status } = req.body;

        const allowed = [
            "SUBMITTED",
            "VERIFIED",
            "RESPONDER_ASSIGNED",
            "RESPONDER_REACHED",
            "RESOLVED"
        ];

        if (!allowed.includes(status)) {
            return res.status(400).json({
                success: false,
                message: "Invalid incident status"
            });
        }

        const incident = await IncidentReport.findByPk(req.params.id);

        if (!incident) {
            return res.status(404).json({
                success: false,
                message: "Incident not found"
            });
        }

        await incident.update({ status });

        res.json({ success: true, incident });
    } catch (error) {
        console.error("Update incident:", error);
        res.status(500).json({
            success: false,
            message: "Unable to update incident"
        });
    }
};

// ================= SAFETY ZONES =================

exports.getZones = async (req, res) => {
    try {
        const zones = await SafetyZone.findAll({
            where: { isActive: true },
            order: [["createdAt", "DESC"]]
        });

        res.json({ success: true, zones });
    } catch (error) {
        res.status(500).json({
            success: false,
            message: "Unable to load zones"
        });
    }
};

exports.createZone = async (req, res) => {
    try {
        const {
            name,
            type,
            latitude,
            longitude,
            radius,
            description
        } = req.body;

        if (
            !name ||
            !["SAFE", "RESTRICTED", "HIGH_RISK"].includes(type) ||
            !Number.isFinite(Number(latitude)) ||
            !Number.isFinite(Number(longitude)) ||
            !Number.isFinite(Number(radius)) ||
            Number(radius) <= 0
        ) {
            return res.status(400).json({
                success: false,
                message: "Valid zone details are required"
            });
        }

        const zone = await SafetyZone.create({
            name,
            type,
            latitude: Number(latitude),
            longitude: Number(longitude),
            radius: Number(radius),
            description
        });

        res.status(201).json({ success: true, zone });
    } catch (error) {
        console.error("Create zone:", error);
        res.status(500).json({
            success: false,
            message: "Unable to create zone"
        });
    }
};

// ================= DIGITAL ID LIST =================

exports.getDigitalIDs = async (req, res) => {
    try {
        const ids = await DigitalID.findAll({
            include: [{
                model: User,
                as: "user",
                attributes: ["id", "name", "email", "phone"]
            }],
            order: [["createdAt", "DESC"]]
        });

        res.json({
            success: true,
            digitalIDs: ids
        });
    } catch (error) {
        console.error("Get Digital IDs:", error);
        res.status(500).json({
            success: false,
            message: "Unable to load digital IDs"
        });
    }
};

// ================= VERIFY DIGITAL ID ON BLOCKCHAIN =================


exports.verifyDigitalID = async (req, res) => {
    try {
        const { status } = req.body;

        if (!["VERIFIED", "REJECTED"].includes(status)) {
            return res.status(400).json({
                success: false,
                message: "Invalid verification status"
            });
        }

        const digitalID = await DigitalID.findByPk(req.params.id);

        if (!digitalID) {
            return res.status(404).json({
                success: false,
                message: "Digital ID not found"
            });
        }

        if (digitalID.status !== "PENDING") {
            return res.status(409).json({
                success: false,
                message: "Only pending Digital IDs can be verified"
            });
        }

        // Fetch blockchain record
        const blockchainID = await getDigitalIDFromBlockchain(
            digitalID.idNumber
        );

        // Reject revoked or already processed blockchain records
        if (blockchainID.status === "REVOKED") {
            return res.status(409).json({
                success: false,
                message: "This Digital ID has been revoked"
            });
        }

        if (blockchainID.status !== "PENDING") {
            return res.status(409).json({
                success: false,
                message: "Blockchain Digital ID is not pending"
            });
        }

        // Compare SQL hash with blockchain hash
        const sqlHash = String(digitalID.verificationHash).toLowerCase();
        const fabricHash = String(blockchainID.hash).toLowerCase();

        if (
            !/^[a-f0-9]{64}$/.test(sqlHash) ||
            !/^[a-f0-9]{64}$/.test(fabricHash)
        ) {
            return res.status(400).json({
                success: false,
                message: "Invalid verification hash"
            });
        }

        const hashesMatch = crypto.timingSafeEqual(
            Buffer.from(sqlHash, "hex"),
            Buffer.from(fabricHash, "hex")
        );

        if (!hashesMatch) {
            return res.status(409).json({
                success: false,
                message: "Digital ID hash mismatch. Possible tampering detected."
            });
        }

        // Recalculate hash from current user data
        const user = await User.findByPk(digitalID.userId);

        if (!user) {
            return res.status(404).json({
                success: false,
                message: "Digital ID owner not found"
            });
        }

        const currentHash = crypto
            .createHash("sha256")
            .update(`${user.id}:${user.email}:${digitalID.idNumber}`)
            .digest("hex");

        if (
            !crypto.timingSafeEqual(
                Buffer.from(sqlHash, "hex"),
                Buffer.from(currentHash, "hex")
            )
        ) {
            return res.status(409).json({
                success: false,
                message: "Tourist details have changed. Hash verification failed."
            });
        }

        const issuer = req.user.email;

        // Update blockchain first
        await withDigitalIDContract(contract =>
            contract.submitTransaction(
                "VerifyDigitalID",
                digitalID.idNumber,
                status,
                issuer
            )
        );

        // Update PostgreSQL after blockchain succeeds
        await digitalID.update({
            status,
            issuer,
            verifiedAt: new Date()
        });

        return res.json({
            success: true,
            message: "Digital ID hash verified and blockchain status updated",
            digitalID
        });

    } catch (error) {
        console.error("Verify Digital ID:", error);

        return res.status(500).json({
            success: false,
            message: "Blockchain verification failed",
            error: error.message
        });
    }
};
// ================= REVOKE DIGITAL ID =================

exports.revokeDigitalID = async (req, res) => {
    try {
        const digitalID = await DigitalID.findByPk(req.params.id);

        if (!digitalID) {
            return res.status(404).json({
                success: false,
                message: "Digital ID not found"
            });
        }

        if (digitalID.status === "REVOKED") {
            return res.status(409).json({
                success: false,
                message: "Digital ID is already revoked"
            });
        }

        const blockchainID = await getDigitalIDFromBlockchain(
            digitalID.idNumber
        );

        if (blockchainID.status !== digitalID.status) {
            return res.status(409).json({
                success: false,
                message: "SQL and Blockchain status mismatch"
            });
        }

        const sqlHash = String(digitalID.verificationHash).toLowerCase();
        const fabricHash = String(blockchainID.hash).toLowerCase();

        if (
            !/^[a-f0-9]{64}$/.test(sqlHash) ||
            !/^[a-f0-9]{64}$/.test(fabricHash) ||
            !crypto.timingSafeEqual(
                Buffer.from(sqlHash, "hex"),
                Buffer.from(fabricHash, "hex")
            )
        ) {
            return res.status(409).json({
                success: false,
                message: "Digital ID hash mismatch"
            });
        }

        const issuer = req.user.email;

        await withDigitalIDContract(contract =>
            contract.submitTransaction(
                "RevokeDigitalID",
                digitalID.idNumber,
                issuer
            )
        );

        await digitalID.update({
            status: "REVOKED",
            issuer,
            verifiedAt: new Date()
        });

        return res.json({
            success: true,
            message: "Digital ID revoked successfully",
            digitalID
        });

    } catch (error) {
        console.error("Revoke Digital ID:", error);

        return res.status(500).json({
            success: false,
            message: "Digital ID revocation failed",
            error: error.message
        });
    }
};
// ================= TOURIST LOCATION =================

// ================= TOURIST LOCATION + AI RISK DETECTION =================

// Calculate distance between two GPS coordinates in meters
const calculateDistance = (lat1, lon1, lat2, lon2) => {
    const R = 6371000;
    const toRad = value => value * Math.PI / 180;

    const dLat = toRad(lat2 - lat1);
    const dLon = toRad(lon2 - lon1);

    const a =
        Math.sin(dLat / 2) ** 2 +
        Math.cos(toRad(lat1)) *
        Math.cos(toRad(lat2)) *
        Math.sin(dLon / 2) ** 2;

    return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
};


exports.submitTouristLocation = async (req, res) => {
    try {
        const { latitude, longitude, accuracy } = req.body;

        if (
            latitude === undefined || latitude === null || latitude === "" ||
            longitude === undefined || longitude === null || longitude === ""
        ) {
            return res.status(400).json({
                success: false,
                message: "Latitude and longitude are required"
            });
        }

        const lat = Number(latitude);
        const lon = Number(longitude);
        const gpsAccuracy = accuracy == null ? null : Number(accuracy);

        if (
            !Number.isFinite(lat) ||
            !Number.isFinite(lon) ||
            lat < -90 || lat > 90 ||
            lon < -180 || lon > 180 ||
            (gpsAccuracy !== null &&
                (!Number.isFinite(gpsAccuracy) || gpsAccuracy < 0))
        ) {
            return res.status(400).json({
                success: false,
                message: "Valid GPS coordinates are required"
            });
        }

        const userId = req.user.id;
        const recordedAt = new Date();

        // Previous GPS point
        const previousLocation = await TouristLocation.findOne({
            where: { userId },
            order: [["recordedAt", "DESC"]]
        });

        let distance = 0;
        let timeGap = 30;
        let speed = 0;
        let gpsFiltered = false;

        if (previousLocation) {
            const rawDistance = calculateDistance(
                Number(previousLocation.latitude),
                Number(previousLocation.longitude),
                lat,
                lon
            );

            timeGap = Math.max(
                1,
                (recordedAt - new Date(previousLocation.recordedAt)) / 1000
            );

            const previousAccuracy =
                Number(previousLocation.accuracy || 10);

            // Ignore unreliable GPS readings for movement calculations
            if (gpsAccuracy !== null && gpsAccuracy > 50) {
                gpsFiltered = true;
            } else {
                // Remove stationary GPS jitter
                const jitterThreshold = Math.max(
                    8,
                    ((gpsAccuracy || 10) + previousAccuracy) * 0.5
                );

                if (rawDistance <= jitterThreshold) {
                    distance = 0;
                    speed = 0;
                    gpsFiltered = true;
                } else {
                    const calculatedSpeed = (rawDistance / timeGap) * 3.6;

                    // Reject physically implausible GPS jumps
                    if (calculatedSpeed > 180) {
                        gpsFiltered = true;
                    } else {
                        distance = rawDistance;
                        speed = calculatedSpeed;
                    }
                }
            }
        }

        // Save every GPS reading for audit/history
        const location = await TouristLocation.create({
            userId,
            latitude: lat,
            longitude: lon,
            accuracy: gpsAccuracy,
            recordedAt
        });

        // Recent movement history for adaptive anomaly detection
       const recentAssessments = await TouristRiskAssessment.findAll({
    where: { userId },
    attributes: ["speedKmh", "riskLevel"],
    order: [["assessedAt", "DESC"]],
    limit: 20
});

const previousRiskLevel =
    recentAssessments[0]?.riskLevel ?? "NORMAL";

        const movementHistory = recentAssessments
            .map(item => Number(item.speedKmh))
            .filter(value => Number.isFinite(value) && value >= 0 && value <= 180);

        // Check active safety zones
        const zones = await SafetyZone.findAll({
            where: { isActive: true }
        });

        let zoneRisk = 0;
        let matchedZone = null;
        let matchedZoneType = null;

        for (const zone of zones) {
            const zoneDistance = calculateDistance(
                lat,
                lon,
                Number(zone.latitude),
                Number(zone.longitude)
            );

            if (zoneDistance <= Number(zone.radius)) {
                let currentRisk = 0;

                if (zone.type === "RESTRICTED") currentRisk = 1;
                if (zone.type === "HIGH_RISK") currentRisk = 2;

                if (
                    matchedZone === null ||
                    currentRisk > zoneRisk
                ) {
                    zoneRisk = currentRisk;
                    matchedZone = zone.name;
                    matchedZoneType = zone.type;
                }
            }
        }

        let riskAssessment = null;
        let riskAlert = null;
        let mlServiceStatus = "UNAVAILABLE";

        try {
            const mlResponse = await fetch(
                `${process.env.ML_SERVICE_URL || "http://127.0.0.1:8001"}/predict`,
                {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({
                        speed_kmh: speed,
                        accuracy_m: gpsAccuracy ?? 10,
                        distance_m: distance,
                        time_gap_s: timeGap,
                        zone_risk: zoneRisk,
                        safe_zone: matchedZoneType === "SAFE",
                        gps_filtered: gpsFiltered,
                        movement_history: movementHistory
                    }),
                    signal: AbortSignal.timeout(5000)
                }
            );

            if (!mlResponse.ok) {
                throw new Error(`ML service returned ${mlResponse.status}`);
            }

            const mlResult = await mlResponse.json();

            if (!mlResult.success) {
                throw new Error("ML prediction was unsuccessful");
            }

            riskAssessment = await TouristRiskAssessment.create({
                userId,
                locationId: location.id,
                speedKmh: speed,
                distanceM: distance,
                timeGapS: timeGap,
                zoneRisk,
                riskScore: mlResult.risk_score,
                riskLevel: mlResult.risk_level,
                anomalyDetected: mlResult.anomaly_detected,
                anomalyScore: mlResult.anomaly_score,
               mlPrediction: mlResult.ml_prediction,
mlConfidence: mlResult.ml_confidence,
modelStatus: mlResult.model_status,
                reasons: {
                    ...mlResult.reasons,
                    gps_filtered: gpsFiltered,
                    matched_zone: matchedZone,
                    matched_zone_type: matchedZoneType
                },
                assessedAt: new Date()
            });

          
            // Create alert for HIGH_RISK / CRITICAL
            if (
                ["HIGH_RISK", "CRITICAL"].includes(mlResult.risk_level)
            ) {
                const [alert, created] = await TouristRiskAlert.findOrCreate({
                    where: {
                        riskAssessmentId: riskAssessment.id
                    },
                    defaults: {
                        userId,
                        riskAssessmentId: riskAssessment.id,
                        riskLevel: mlResult.risk_level,
                        riskScore: mlResult.risk_score,
                        message: mlResult.risk_level === "CRITICAL"
                            ? "Critical tourist safety risk detected"
                            : "High tourist safety risk detected",
                        status: "ACTIVE",
                        triggeredAt: new Date()
                    }
                });

                riskAlert = alert;

                // Notify authority only when risk level escalates
                const riskRank = {
                    NORMAL: 0,
                    CAUTION: 1,
                    HIGH_RISK: 2,
                    CRITICAL: 3
                };

                const previousRank = riskRank[previousRiskLevel] ?? 0;
                const currentRank = riskRank[mlResult.risk_level] ?? 0;

                if (
                    created &&
                    currentRank >= 2 &&
                    currentRank > previousRank
                ) {
                    try {
                        const tourist = await User.findByPk(userId, {
                            attributes: ["id", "name"]
                        });

                        await sendAuthorityRiskNotification({
                            touristName: tourist?.name ?? "Tourist",
                            userId,
                            riskLevel: mlResult.risk_level,
                            riskScore: mlResult.risk_score,
                            latitude: lat,
                            longitude: lon,
                            assessmentId: riskAssessment.id
                        });
                    } catch (notificationError) {
                        console.error(
                            "Authority notification failed:",
                            notificationError.message
                        );
                    }
                }
            }

            

            mlServiceStatus = "CONNECTED";

        } catch (mlError) {
            console.error("ML Risk Detection Error:", mlError.message);
        }

        return res.status(201).json({
            success: true,
            location,
            movement: {
                distanceM: Number(distance.toFixed(2)),
                speedKmh: Number(speed.toFixed(2)),
                timeGapS: Number(timeGap.toFixed(2)),
                gpsFiltered
            },
            safetyZone: {
                zoneRisk,
                matchedZone,
                matchedZoneType
            },
            riskAssessment,
            riskAlert,
            mlServiceStatus
        });

    } catch (error) {
        console.error("Save tourist location:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to save location"
        });
    }
};

// ================= CREATE DIGITAL ID ON BLOCKCHAIN =================

exports.createDigitalID = async (req, res) => {
    let digitalID;

    try {
        const user = await User.findByPk(req.user.id);

        if (!user) {
            return res.status(404).json({
                success: false,
                message: "User not found"
            });
        }

        const existing = await DigitalID.findOne({
            where: { userId: user.id }
        });

        if (existing) {
            return res.status(409).json({
                success: false,
                message: "Digital ID already exists",
                digitalID: existing
            });
        }

        const idNumber = `SAFAR-${user.id}-${Date.now()}`;

        const verificationHash = crypto
            .createHash("sha256")
            .update(`${user.id}:${user.email}:${idNumber}`)
            .digest("hex");

        // Create SQL record
        digitalID = await DigitalID.create({
            userId: user.id,
            idNumber,
            verificationHash,
            status: "PENDING"
        });

        try {
            // Submit Digital ID to Hyperledger Fabric
            await withDigitalIDContract(contract =>
                contract.submitTransaction(
                    "CreateDigitalID",
                    idNumber,
                    verificationHash
                )
            );

        } catch (fabricError) {
            // Remove SQL record if blockchain transaction fails
            await digitalID.destroy();
            throw fabricError;
        }

        return res.status(201).json({
            success: true,
            message: "Digital ID created successfully on Blockchain",
            digitalID
        });

    } catch (error) {
        console.error("Create Digital ID:", error);

        return res.status(500).json({
            success: false,
            message: "Unable to create Digital ID",
            error: error.message
        });
    }
};
// ================= PUBLIC DIGITAL ID VERIFICATION =================

exports.publicVerifyDigitalID = async (req, res) => {
    try {
        const { idNumber } = req.params;

        if (!idNumber) {
            return res.status(400).json({
                success: false,
                message: "Digital ID number is required"
            });
        }

        const digitalID = await DigitalID.findOne({
            where: { idNumber }
        });

        if (!digitalID) {
            return res.status(404).json({
                success: true,
                valid: false,
                status: "NOT_FOUND",
                message: "Digital ID not found"
            });
        }

        const blockchainID = await getDigitalIDFromBlockchain(idNumber);

        const sqlHash = String(digitalID.verificationHash).toLowerCase();
        const fabricHash = String(blockchainID.hash).toLowerCase();

        if (
            !/^[a-f0-9]{64}$/.test(sqlHash) ||
            !/^[a-f0-9]{64}$/.test(fabricHash) ||
            !crypto.timingSafeEqual(
                Buffer.from(sqlHash, "hex"),
                Buffer.from(fabricHash, "hex")
            )
        ) {
            return res.status(200).json({
                success: true,
                valid: false,
                status: "TAMPERED",
                message: "Digital ID hash mismatch"
            });
        }

        if (digitalID.status !== blockchainID.status) {
            return res.status(200).json({
                success: true,
                valid: false,
                status: "MISMATCH",
                message: "SQL and Blockchain records do not match"
            });
        }

        if (blockchainID.status === "REVOKED") {
            return res.json({
                success: true,
                valid: false,
                status: "REVOKED",
                message: "This Digital ID has been revoked"
            });
        }

        if (blockchainID.status !== "VERIFIED") {
            return res.json({
                success: true,
                valid: false,
                status: blockchainID.status,
                message: "Digital ID is not verified"
            });
        }

        const user = await User.findByPk(digitalID.userId);

        if (!user) {
            return res.json({
                success: true,
                valid: false,
                status: "INVALID",
                message: "Digital ID owner not found"
            });
        }

        const currentHash = crypto.createHash("sha256")
            .update(`${user.id}:${user.email}:${digitalID.idNumber}`)
            .digest("hex");

        if (!crypto.timingSafeEqual(
            Buffer.from(sqlHash, "hex"),
            Buffer.from(currentHash, "hex")
        )) {
            return res.json({
                success: true,
                valid: false,
                status: "TAMPERED",
                message: "Tourist details have changed"
            });
        }

        return res.json({
            success: true,
            valid: true,
            status: "VERIFIED",
            message: "Genuine Digital ID verified on Blockchain",
            digitalID: {
                idNumber: digitalID.idNumber,
                issuer: digitalID.issuer,
                verifiedAt: digitalID.verifiedAt
            }
        });

    } catch (error) {
        console.error("Public Digital ID verification:", error);

        return res.status(500).json({
            success: false,
            message: "Digital ID verification failed"
        });
    }
};

exports.getRiskAlerts = async (req, res) => {
    try {
        const alerts = await TouristRiskAlert.findAll({
            include: [
                {
                    model: User,
                    as: "user",
                    attributes: ["id", "name", "phone", "email"]
                },
                {
                    model: TouristRiskAssessment,
                    as: "riskAssessment",
                    include: [{
                        model: TouristLocation,
                        as: "location"
                    }]
                }
            ],
            order: [["triggeredAt", "DESC"]],
            limit: 100
        });

        return res.json({
            success: true,
            total: alerts.length,
            alerts
        });
    } catch (error) {
        console.error("Get risk alerts:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to load risk alerts"
        });
    }
};

exports.updateRiskAlertStatus = async (req, res) => {
    try {
        const { status } = req.body;

        if (!["ACKNOWLEDGED", "RESOLVED"].includes(status)) {
            return res.status(400).json({
                success: false,
                message: "Status must be ACKNOWLEDGED or RESOLVED"
            });
        }

        const alert = await TouristRiskAlert.findByPk(req.params.id);

        if (!alert) {
            return res.status(404).json({
                success: false,
                message: "Risk alert not found"
            });
        }

        const updates = { status };

        if (status === "ACKNOWLEDGED") {
            updates.acknowledgedAt = new Date();
        }

        if (status === "RESOLVED") {
            updates.resolvedAt = new Date();
        }

        await alert.update(updates);

        return res.json({
            success: true,
            message: `Risk alert ${status.toLowerCase()} successfully`,
            alert
        });
    } catch (error) {
        console.error("Update risk alert:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to update risk alert"
        });
    }
};

exports.getTouristRiskHistory = async (req, res) => {
    try {
        const user = await User.findOne({
            where: {
                id: req.params.userId,
                role: "USER"
            },
            attributes: ["id", "name", "phone", "email"]
        });

        if (!user) {
            return res.status(404).json({
                success: false,
                message: "Tourist not found"
            });
        }

        const history = await TouristRiskAssessment.findAll({
            where: { userId: user.id },
            include: [{
                model: TouristLocation,
                as: "location"
            }],
            order: [["assessedAt", "DESC"]],
            limit: 100
        });

        return res.json({
            success: true,
            tourist: user,
            total: history.length,
            history
        });
    } catch (error) {
        console.error("Tourist risk history:", error);
        return res.status(500).json({
            success: false,
            message: "Unable to load tourist risk history"
        });
    }
    
};
// ================= RISK HEATMAP =================

exports.getRiskHeatmap = async (req, res) => {
    try {
        const assessments = await TouristRiskAssessment.findAll({
            where: {
                riskLevel: {
                    [Op.in]: ["CAUTION", "HIGH_RISK", "CRITICAL"]
                }
            },
            include: [{
                model: TouristLocation,
                as: "location",
                attributes: [
                    "latitude",
                    "longitude",
                    "recordedAt"
                ],
                required: true
            }],
            order: [["assessedAt", "DESC"]],
            limit: 500
        });

        const heatmap = assessments.map(item => ({
            id: item.id,
            latitude: Number(item.location.latitude),
            longitude: Number(item.location.longitude),
            riskScore: Number(item.riskScore),
            riskLevel: item.riskLevel,
            assessedAt: item.assessedAt
        }));

        return res.json({
            success: true,
            count: heatmap.length,
            data: heatmap
        });

    } catch (error) {
        console.error("Risk heatmap error:", error);

        return res.status(500).json({
            success: false,
            message: "Unable to load risk heatmap"
        });
    }
};
