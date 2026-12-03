
const express = require("express");

const {
    getSafetyTimeline,
} = require("../controllers/safetyTimelineController");

const {
    authenticateToken,
} = require("../middleware/authMiddleware");

const router = express.Router();

router.get("/", authenticateToken, getSafetyTimeline);

module.exports = router;
