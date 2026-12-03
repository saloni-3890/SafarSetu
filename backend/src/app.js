const express = require("express");
const sequelize = require("./config/database");
const aiRoutes = require("./routes/ai");
const safeJourneyRoutes = require("./routes/safeJourneyRoutes");
const safetyTimelineRoutes = require("./routes/safetyTimelineRoutes");
const User = require("./models/User");
const authRoutes = require("./routes/authRoutes");
const emergencyContactRoutes = require("./routes/emergencyContactRoutes");
require("./models/associations");
const sosRoutes = require("./routes/sosRoutes");
const app = express();
const storyRoutes = require("./routes/storyRoutes");
const safeZoneRoutes = require("./routes/safeZoneRoutes");
app.use(express.json());
const startJourneyMonitor = require("./services/journeyMonitor");
const safetyReportRoutes = require("./routes/safetyReportRoutes");
const rideRoutes = require("./routes/rideRoutes");
const evidenceRoutes = require("./routes/evidenceRoutes");
const guardianRoutes = require("./routes/guardianRoutes");
const GuardianEvent = require("./models/GuardianEvent");
const incidentReportRoutes = require("./routes/incidentReportRoutes");
const authorityRoutes = require("./routes/authorityRoutes");
const touristRoutes = require("./routes/touristRoutes");

const {
    TouristLocation,
    SafetyZone,
    DigitalID,
    TouristRiskAssessment,
    TouristRiskAlert
} = require("./models/associations");
const publicDigitalIDRoutes = require("./routes/publicDigitalIDRoutes");

app.use("/api/auth", authRoutes);
app.use("/api/emergency-contacts", emergencyContactRoutes);
app.use("/api/sos", sosRoutes);
app.use("/api/ai", aiRoutes);
app.use("/api/stories", storyRoutes);
app.use("/api/safe-journey", safeJourneyRoutes);
app.use("/api/safety-timeline", safetyTimelineRoutes);
app.use("/api/safety-reports", safetyReportRoutes);
app.use("/api/safe-zones", safeZoneRoutes);
app.use("/api/rides", rideRoutes);
app.use("/api/evidence", evidenceRoutes);
app.use("/api/guardian", guardianRoutes);
app.use("/api/incident-reports", incidentReportRoutes);
app.use("/api/authority", authorityRoutes);
app.use("/api/tourist", touristRoutes);
app.use("/api/digital-id", publicDigitalIDRoutes);

app.get("/api/health", (req, res) => {
    res.json({
        success: true,
        message: "SheShield API is running",
    });
});

const testDatabase = async () => {
    try {
        await sequelize.authenticate();

        console.log("✅ PostgreSQL database connected successfully.");

        await sequelize.models.Evidence.sync();
        await sequelize.models.GuardianSetting.sync();

console.log("✅ Guardian settings table synchronized.");
await GuardianEvent.sync();
console.log("✅ Guardian events table synchronized.");
await sequelize.models.IncidentReport.sync();
await TouristLocation.sync();
await SafetyZone.sync();
await DigitalID.sync();
await TouristRiskAssessment.sync();

console.log("✅ Tourist risk assessments table synchronized.");

await TouristRiskAlert.sync();

console.log("✅ Tourist risk tables synchronized.");
const [dbInfo] = await sequelize.query(`
    SELECT
        current_database() AS database,
        current_schema() AS schema,
        inet_server_addr() AS server,
        inet_server_port() AS port,
        to_regclass('public.digital_ids') AS digital_id_table
`);

console.log("DIGITAL ID DB CHECK:", dbInfo);
console.log("DIGITAL ID MODEL TABLE:", DigitalID.getTableName());
console.log("✅ Digital ID table synchronized.");
console.log("✅ Authority dashboard tables synchronized.");
        console.log("✅ Database tables synchronized.");
    } catch (error) {
        console.error("❌ Database setup failed:");
        console.error(error);

        process.exitCode = 1;
    }
};
testDatabase();

startJourneyMonitor();

module.exports = app;
