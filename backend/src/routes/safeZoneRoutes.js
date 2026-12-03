
const express = require("express");
const router = express.Router();

const {
    getSafeZones,
} = require("../controllers/safeZoneController");

// GET /api/safe-zones/nearby
router.get("/nearby", getSafeZones);

module.exports = router;
