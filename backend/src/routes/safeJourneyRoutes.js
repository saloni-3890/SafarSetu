const express = require("express");

const {
    startJourney,
    getActiveJourney,
    checkIn,
    completeJourney,
    cancelJourney,
    getPendingMissedAlerts,
    markMissedAlertSent,
} = require("../controllers/safeJourneyController");

const {
    authenticateToken,
} = require("../middleware/authMiddleware");

const router = express.Router();

router.post("/start", authenticateToken, startJourney);

router.get("/active", authenticateToken, getActiveJourney);

router.post("/check-in", authenticateToken, checkIn);

router.post("/complete", authenticateToken, completeJourney);

router.post("/cancel", authenticateToken, cancelJourney);
router.get("/missed-alerts", authenticateToken, getPendingMissedAlerts);
router.post("/:id/alert-sent", authenticateToken, markMissedAlertSent);

module.exports = router;