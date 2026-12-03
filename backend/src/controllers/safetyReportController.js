
const SafetyReport = require("../models/SafetyReport");

const createSafetyReport = async (req, res) => {
  try {
    const { latitude, longitude, description, category } = req.body;

    if (
      latitude === undefined ||
      longitude === undefined ||
      !Number.isFinite(Number(latitude)) ||
      !Number.isFinite(Number(longitude)) ||
      Number(latitude) < -90 ||
      Number(latitude) > 90 ||
      Number(longitude) < -180 ||
      Number(longitude) > 180
    ) {
      return res.status(400).json({
        success: false,
        message: "Valid location is required.",
      });
    }

    if (!description || !description.trim()) {
      return res.status(400).json({
        success: false,
        message: "Description is required.",
      });
    }

    const report = await SafetyReport.create({
      userId: req.user.id,
      latitude: Number(latitude),
      longitude: Number(longitude),
      description: description.trim(),
      category: category || "Unsafe Area",
    });

    return res.status(201).json({
      success: true,
      message: "Unsafe area reported successfully.",
      report,
    });
  } catch (error) {
    console.error("Create safety report error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to submit safety report.",
    });
  }
};

const getSafetyReports = async (req, res) => {
  try {
    const reports = await SafetyReport.findAll({
      order: [["createdAt", "DESC"]],
    });

    return res.status(200).json({
      success: true,
      reports,
    });
  } catch (error) {
    console.error("Get safety reports error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to fetch safety reports.",
    });
  }
};

module.exports = {
  createSafetyReport,
  getSafetyReports,
};
