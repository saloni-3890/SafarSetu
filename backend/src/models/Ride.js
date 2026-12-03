
const { DataTypes } = require("sequelize");
const sequelize = require("../config/database");

const Ride = sequelize.define(
    "Ride",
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
        destination: {
            type: DataTypes.STRING(255),
            allowNull: false,
        },
        driverName: {
            type: DataTypes.STRING(100),
            allowNull: false,
        },
        vehicleNumber: {
            type: DataTypes.STRING(30),
            allowNull: false,
        },
        expectedArrival: {
            type: DataTypes.DATE,
            allowNull: true,
        },
        startTime: {
            type: DataTypes.DATE,
            allowNull: false,
            defaultValue: DataTypes.NOW,
        },
        endTime: {
            type: DataTypes.DATE,
            allowNull: true,
        },
        latitude: {
            type: DataTypes.DOUBLE,
            allowNull: true,
        },
        longitude: {
            type: DataTypes.DOUBLE,
            allowNull: true,
        },
        lastLocationAt: {
            type: DataTypes.DATE,
            allowNull: true,
        },
        status: {
            type: DataTypes.STRING(20),
            allowNull: false,
            defaultValue: "ACTIVE",
            validate: {
                isIn: [["ACTIVE", "COMPLETED", "CANCELLED"]],
            },
        },
    },
    {
        tableName: "rides",
        timestamps: true,
        indexes: [
            { fields: ["userId"] },
            { fields: ["status"] },
        ],
    }
);

module.exports = Ride;
