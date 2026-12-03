const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const GuardianEvent = sequelize.define(
    "GuardianEvent",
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
        eventType: {
            type: DataTypes.STRING(50),
            allowNull: false,
        },
        description: {
            type: DataTypes.STRING(500),
            allowNull: true,
        },
        status: {
            type: DataTypes.STRING(30),
            allowNull: false,
            defaultValue: "DETECTED",
        },
    },
    {
        tableName: "guardian_events",
        timestamps: true,
    }
);

module.exports = GuardianEvent;