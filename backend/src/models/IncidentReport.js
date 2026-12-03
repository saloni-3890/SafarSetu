const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const IncidentReport = sequelize.define(
    "IncidentReport",
    {
        id: {
            type: DataTypes.INTEGER,
            autoIncrement: true,
            primaryKey: true,
        },
        userId: {
            type: DataTypes.INTEGER,
            allowNull: false,
        },
        category: {
            type: DataTypes.STRING(100),
            allowNull: false,
        },
        incidentType: {
            type: DataTypes.STRING(150),
            allowNull: true,
        },
        severity: {
            type: DataTypes.STRING(20),
            allowNull: false,
            defaultValue: "Medium",
        },
        incidentDateTime: {
            type: DataTypes.DATE,
            allowNull: false,
        },
        locationDescription: {
            type: DataTypes.STRING(500),
            allowNull: false,
        },
        latitude: {
            type: DataTypes.DOUBLE,
            allowNull: true,
        },
        longitude: {
            type: DataTypes.DOUBLE,
            allowNull: true,
        },
        description: {
            type: DataTypes.TEXT,
            allowNull: false,
        },
        peopleInvolved: {
            type: DataTypes.TEXT,
            allowNull: true,
        },
        witnessDetails: {
            type: DataTypes.TEXT,
            allowNull: true,
        },
        immediateDanger: {
            type: DataTypes.BOOLEAN,
            defaultValue: false,
        },
        authorityInformed: {
            type: DataTypes.BOOLEAN,
            defaultValue: false,
        },
        authorityDetails: {
            type: DataTypes.TEXT,
            allowNull: true,
        },
        status: {
            type: DataTypes.STRING(30),
            allowNull: false,
            defaultValue: "SUBMITTED",
        },
    },
    {
        tableName: "incident_reports",
        timestamps: true,
    }
);

module.exports = IncidentReport;