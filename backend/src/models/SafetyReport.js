
const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const SafetyReport = sequelize.define(
    "SafetyReport",
    {
        id: {
            type: DataTypes.INTEGER,
            primaryKey: true,
            autoIncrement: true,
        },
        userId: {
            type: DataTypes.INTEGER,
            allowNull: false,
            field: "user_id",
        },
        latitude: {
            type: DataTypes.DECIMAL(10, 8),
            allowNull: false,
        },
        longitude: {
            type: DataTypes.DECIMAL(11, 8),
            allowNull: false,
        },
        description: {
            type: DataTypes.TEXT,
            allowNull: false,
        },
        category: {
            type: DataTypes.STRING(100),
            allowNull: false,
            defaultValue: "Unsafe Area",
        },
        status: {
            type: DataTypes.STRING(30),
            allowNull: false,
            defaultValue: "PENDING",
        },
    },
    {
        tableName: "safety_reports",
        timestamps: true,
        underscored: true,
    }
);

module.exports = SafetyReport;
