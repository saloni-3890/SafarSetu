const IncidentReport = require("../models/IncidentReport");

const createIncidentReport = async (req, res) => {
    try {
        const {
            category,
            incidentType,
            severity,
            incidentDateTime,
            locationDescription,
            latitude,
            longitude,
            description,
            peopleInvolved,
            witnessDetails,
            immediateDanger,
            authorityInformed,
            authorityDetails,
        } = req.body;

        const allowedSeverities = ["Low", "Medium", "High", "Critical"];

        if (!category || !description || !incidentDateTime || !locationDescription) {
            return res.status(400).json({
                success: false,
                message: "Category, date, location and description are required.",
            });
        }

        if (!allowedSeverities.includes(severity)) {
            return res.status(400).json({
                success: false,
                message: "Invalid severity level.",
            });
        }

        const parsedDate = new Date(incidentDateTime);

        if (Number.isNaN(parsedDate.getTime())) {
            return res.status(400).json({
                success: false,
                message: "Invalid incident date or time.",
            });
        }

        const report = await IncidentReport.create({
            userId: req.user.id,
            category,
            incidentType: incidentType || null,
            severity,
            incidentDateTime: parsedDate,
            locationDescription,
            latitude: latitude === "" || latitude == null ? null : Number(latitude),
            longitude: longitude === "" || longitude == null ? null : Number(longitude),
            description,
            peopleInvolved: peopleInvolved || null,
            witnessDetails: witnessDetails || null,
            immediateDanger: immediateDanger === true || immediateDanger === "true",
            authorityInformed: authorityInformed === true || authorityInformed === "true",
            authorityDetails: authorityDetails || null,
            status: "SUBMITTED",
        });

        return res.status(201).json({
            success: true,
            message: "Incident report submitted successfully.",
            report,
        });
    } catch (error) {
        console.error("Create incident report error:", error);

        return res.status(500).json({
            success: false,
            message: "Unable to submit incident report.",
        });
    }
};

const getMyIncidentReports = async (req, res) => {
    try {
        const reports = await IncidentReport.findAll({
            where: {
                userId: req.user.id,
            },
            order: [["createdAt", "DESC"]],
        });

        return res.status(200).json({
            success: true,
            count: reports.length,
            reports,
        });
    } catch (error) {
        console.error("Get incident reports error:", error);

        return res.status(500).json({
            success: false,
            message: "Unable to fetch incident reports.",
        });
    }
};

const getIncidentReportById = async (req, res) => {
    try {
        const report = await IncidentReport.findOne({
            where: {
                id: req.params.id,
                userId: req.user.id,
            },
        });

        if (!report) {
            return res.status(404).json({
                success: false,
                message: "Incident report not found.",
            });
        }

        return res.status(200).json({
            success: true,
            report,
        });
    } catch (error) {
        console.error("Get incident report error:", error);

        return res.status(500).json({
            success: false,
            message: "Unable to fetch incident report.",
        });
    }
};

module.exports = {
    createIncidentReport,
    getMyIncidentReports,
    getIncidentReportById,
};