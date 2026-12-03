
const express = require("express");

const {
  createSafetyReport,
  getSafetyReports,
} = require("../controllers/safetyReportController");

const { authenticateToken } = require("../middleware/authMiddleware");

const router = express.Router();

router.post("/", authenticateToken, createSafetyReport);

router.get("/", authenticateToken, getSafetyReports);

module.exports = router;
