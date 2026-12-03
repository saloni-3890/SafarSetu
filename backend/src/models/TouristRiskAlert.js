const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const TouristRiskAlert = sequelize.define(
    "TouristRiskAlert",
    {
        id: {
            type: DataTypes.INTEGER,
            autoIncrement: true,
            primaryKey: true
        },
        userId: {
            type: DataTypes.INTEGER,
            allowNull: false
        },
        riskAssessmentId: {
            type: DataTypes.INTEGER,
            allowNull: false,
            unique: true
        },
        riskLevel: {
            type: DataTypes.ENUM("HIGH_RISK", "CRITICAL"),
            allowNull: false
        },
        riskScore: {
            type: DataTypes.INTEGER,
            allowNull: false
        },
        message: {
            type: DataTypes.TEXT,
            allowNull: false
        },
        status: {
            type: DataTypes.ENUM(
                "ACTIVE",
                "ACKNOWLEDGED",
                "RESOLVED"
            ),
            allowNull: false,
            defaultValue: "ACTIVE"
        },
        triggeredAt: {
            type: DataTypes.DATE,
            allowNull: false,
            defaultValue: DataTypes.NOW
        },
        acknowledgedAt: {
            type: DataTypes.DATE,
            allowNull: true
        },
        resolvedAt: {
            type: DataTypes.DATE,
            allowNull: true
        }
    },
    {
        tableName: "tourist_risk_alerts",
        timestamps: true
    }
);

module.exports = TouristRiskAlert;