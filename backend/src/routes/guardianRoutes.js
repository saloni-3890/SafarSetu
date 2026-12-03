const express = require("express");
const router = express.Router();

const { authenticateToken } = require("../middleware/authMiddleware");

const {
    getGuardianSettings,
    updateGuardianSettings,
    createGuardianEvent,
    getGuardianEvents,
} = require("../controllers/guardianController");

router.get("/", authenticateToken, getGuardianSettings);
router.put("/", authenticateToken, updateGuardianSettings);

router.post("/events", authenticateToken, createGuardianEvent);
router.get("/events", authenticateToken, getGuardianEvents);

module.exports = router;