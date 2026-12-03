const User = require("./User");
const EmergencyContact = require("./EmergencyContact");
const SosAlert = require("./SosAlert");
const SafeJourney = require("./SafeJourney");
const Story = require("./Story");
const SafetyReport = require("./SafetyReport");
const Evidence = require("./Evidence");
const TouristLocation = require("./TouristLocation");
const SafetyZone = require("./SafetyZone");
const DigitalID = require("./DigitalID");
const IncidentReport = require("./IncidentReport");
const TouristRiskAssessment = require("./TouristRiskAssessment");
const TouristRiskAlert = require("./TouristRiskAlert");

User.hasMany(EmergencyContact, {
    foreignKey: "userId",
    as: "emergencyContacts",
    onDelete: "CASCADE",
});

EmergencyContact.belongsTo(User, {
    foreignKey: "userId",
    as: "user",
});

User.hasMany(SosAlert, {
    foreignKey: "userId",
    as: "sosAlerts",
    onDelete: "CASCADE",
});

SosAlert.belongsTo(User, {
    foreignKey: "userId",
    as: "user",
});
User.hasMany(SafeJourney, {
  foreignKey: "userId",
  as: "safeJourneys",
  onDelete: "CASCADE",
});

SafeJourney.belongsTo(User, {
  foreignKey: "userId",
  as: "user",
});
User.hasMany(Story, {
    foreignKey: "userId",
    as: "stories",
    onDelete: "SET NULL",
});

Story.belongsTo(User, {
    foreignKey: "userId",
    as: "user",
});
User.hasMany(SafetyReport, {
  foreignKey: "userId",
  as: "safetyReports",
  onDelete: "CASCADE",
});

SafetyReport.belongsTo(User, {
  foreignKey: "userId",
  as: "user",
});
User.hasMany(Evidence, {
    foreignKey: "userId",
    as: "evidences",
    onDelete: "CASCADE",
});

Evidence.belongsTo(User, {
    foreignKey: "userId",
    as: "user",
});
User.hasMany(TouristLocation, {
    foreignKey: "userId",
    as: "touristLocations",
    onDelete: "CASCADE"
});
TouristLocation.belongsTo(User, {
    foreignKey: "userId",
    as: "user"
});
User.hasMany(TouristRiskAssessment, {
    foreignKey: "userId",
    as: "riskAssessments",
    onDelete: "CASCADE"
});

TouristRiskAssessment.belongsTo(User, {
    foreignKey: "userId",
    as: "user"
});

TouristLocation.hasOne(TouristRiskAssessment, {
    foreignKey: "locationId",
    as: "riskAssessment",
    onDelete: "CASCADE"
});

TouristRiskAssessment.belongsTo(TouristLocation, {
    foreignKey: "locationId",
    as: "location"
});
User.hasMany(TouristRiskAlert, {
    foreignKey: "userId",
    as: "riskAlerts",
    onDelete: "CASCADE"
});

TouristRiskAlert.belongsTo(User, {
    foreignKey: "userId",
    as: "user"
});

TouristRiskAssessment.hasOne(TouristRiskAlert, {
    foreignKey: "riskAssessmentId",
    as: "riskAlert",
    onDelete: "CASCADE"
});

TouristRiskAlert.belongsTo(TouristRiskAssessment, {
    foreignKey: "riskAssessmentId",
    as: "riskAssessment"
});
User.hasOne(DigitalID, {
    foreignKey: "userId",
    as: "digitalID",
    onDelete: "CASCADE"
});
DigitalID.belongsTo(User, {
    foreignKey: "userId",
    as: "user"
});

User.hasMany(IncidentReport, {
    foreignKey: "userId",
    as: "incidentReports"
});
IncidentReport.belongsTo(User, {
    foreignKey: "userId",
    as: "user"
});
module.exports = {
    User,
    EmergencyContact,
    SosAlert,
    SafeJourney,
    Story,
    SafetyReport,
    Evidence,
    IncidentReport,
    TouristLocation,
    SafetyZone,
    DigitalID,
    TouristRiskAssessment,
    TouristRiskAlert
};