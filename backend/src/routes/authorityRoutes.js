
const express = require("express");
const router = express.Router();

const { authenticateToken } = require("../middleware/authMiddleware");
const authority = require("../controllers/authorityController");

// ================= AUTHENTICATION =================

router.use(authenticateToken);

// Only ADMIN / Authority can access these routes
router.use((req, res, next) => {
    if (req.user.role !== "ADMIN") {
        return res.status(403).json({
            success: false,
            message: "Authority access only"
        });
    }

    next();
});

// ================= DASHBOARD =================

router.get("/dashboard", authority.dashboard);

// ================= TOURISTS =================

router.get("/tourists", authority.getTourists);

// ================= INCIDENTS =================

router.get("/incidents", authority.getIncidents);
router.patch("/incidents/:id/status", authority.updateIncidentStatus);

// ================= SAFETY ZONES =================

router.get("/zones", authority.getZones);
router.post("/zones", authority.createZone);

// ================= DIGITAL ID =================

router.get("/digital-ids", authority.getDigitalIDs);
router.patch("/digital-ids/:id/verify", authority.verifyDigitalID);
router.patch("/digital-ids/:id/revoke", authority.revokeDigitalID);

// ================= AI RISK DETECTION =================

// Tourist risk alerts
router.get("/risk-alerts", authority.getRiskAlerts);

// Update risk alert status
router.patch("/risk-alerts/:id/status", authority.updateRiskAlertStatus);

// Individual tourist risk history
router.get("/risk-history/:userId", authority.getTouristRiskHistory);

// Authority risk heatmap
router.get("/risk-heatmap", authority.getRiskHeatmap);

module.exports = router;
