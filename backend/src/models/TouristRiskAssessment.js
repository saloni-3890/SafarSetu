const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const TouristRiskAssessment = sequelize.define(
    "TouristRiskAssessment",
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

        locationId: {
            type: DataTypes.INTEGER,
            allowNull: false,
            unique: true
        },

        speedKmh: {
            type: DataTypes.DOUBLE,
            defaultValue: 0
        },

        distanceM: {
            type: DataTypes.DOUBLE,
            defaultValue: 0
        },

        timeGapS: {
            type: DataTypes.DOUBLE,
            defaultValue: 30
        },

        zoneRisk: {
            type: DataTypes.INTEGER,
            defaultValue: 0
        },

        riskScore: {
            type: DataTypes.INTEGER,
            allowNull: false
        },

        riskLevel: {
            type: DataTypes.ENUM(
                "NORMAL",
                "CAUTION",
                "HIGH_RISK",
                "CRITICAL"
            ),
            allowNull: false
        },

        anomalyDetected: {
            type: DataTypes.BOOLEAN,
            defaultValue: false
        },

        anomalyScore: {
            type: DataTypes.DOUBLE,
            allowNull: true
        },

        mlPrediction: {
            type: DataTypes.STRING,
            allowNull: true
        },
        mlConfidence: {
    type: DataTypes.DOUBLE,
    allowNull: true
},

        modelStatus: {
            type: DataTypes.STRING,
            allowNull: true
        },

        reasons: {
            type: DataTypes.JSONB,
            allowNull: true
        },

        assessedAt: {
            type: DataTypes.DATE,
            defaultValue: DataTypes.NOW
        }
    },
    {
        tableName: "tourist_risk_assessments",
        timestamps: true
    }
);

module.exports = TouristRiskAssessment;