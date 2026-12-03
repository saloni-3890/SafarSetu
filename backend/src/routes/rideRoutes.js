
const express = require("express");
const router = express.Router();

const {
    startRide,
    getActiveRide,
    updateRideLocation,
    endRide,
    getRideHistory,
} = require("../controllers/rideController");

const {
    authenticateToken,
} = require("../middleware/authMiddleware");

router.use(authenticateToken);

router.post("/start", startRide);
router.get("/active", getActiveRide);
router.get("/history", getRideHistory);
router.patch("/:id/location", updateRideLocation);
router.patch("/:id/end", endRide);

module.exports = router;
