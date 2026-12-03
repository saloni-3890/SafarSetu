
const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const GuardianSetting = sequelize.define(
    "GuardianSetting",
    {
        id: {
            type: DataTypes.INTEGER,
            autoIncrement: true,
            primaryKey: true,
        },
        userId: {
            type: DataTypes.INTEGER,
            allowNull: false,
            unique: true,
        },
        guardianEnabled: {
            type: DataTypes.BOOLEAN,
            allowNull: false,
            defaultValue: false,
        },
        voiceDetection: {
            type: DataTypes.BOOLEAN,
            allowNull: false,
            defaultValue: true,
        },
        panicDetection: {
            type: DataTypes.BOOLEAN,
            allowNull: false,
            defaultValue: true,
        },
        phoneSnatchDetection: {
            type: DataTypes.BOOLEAN,
            allowNull: false,
            defaultValue: true,
        },
    },
    {
        tableName: "guardian_settings",
        timestamps: true,
    }
);

module.exports = GuardianSetting;
