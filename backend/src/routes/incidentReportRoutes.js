const express = require("express");
const router = express.Router();

const { authenticateToken } = require("../middleware/authMiddleware");

const {
    createIncidentReport,
    getMyIncidentReports,
    getIncidentReportById,
} = require("../controllers/incidentReportController");

router.post("/", authenticateToken, createIncidentReport);
router.get("/", authenticateToken, getMyIncidentReports);
router.get("/:id", authenticateToken, getIncidentReportById);

module.exports = router;